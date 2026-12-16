#!/usr/bin/env python3
"""Ejecuta aisy-implement-feature sin intervención, una sesión acotada cada vez.

Uso:
  python tools/unattended/aisy_unattended.py --plan <ruta a plan.md>
      --runtime claude|codex --max-sessions <N> [--session-timeout <segundos>]

El plan debe estar en specs/<carpeta>/plan.md de un worktree Git vinculado.

Códigos de salida:
  0    done aceptado
  1    error interno inesperado
  2    invocación inválida, sin sesiones ni cambios
  3    la sesión devolvió blocked
  4    se agotó el máximo de sesiones tras un continue
  5    fallo de sesión (incluido el timeout) o resultado inválido
  130  interrumpido con Ctrl+C; se termina la sesión en curso

Requisitos: Claude Code en PATH y autenticado, con las reglas allow
Bash(git add *) y Bash(git commit *) en su configuración; el runner no la
crea ni la edita. Codex no está soportado en modo desatendido.
"""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile

SCHEMA = {"type": "object", "properties": {"status": {"type": "string", "enum": ["continue", "done", "blocked"]}, "reason": {"type": "string"}}, "required": ["status", "reason"], "additionalProperties": False}
TASK = re.compile(r"^- \[( |x|blocked|-)\] (T\d{2}) · (?:@[a-z0-9][a-z0-9-]* · )?[^:\n]{1,80}: .{1,500}$")
BATCH = re.compile(r"^## \S+ (\d+) · .+$")


class Once(argparse.Action):
    def __call__(self, parser, namespace, values, option_string=None):
        if getattr(namespace, self.dest, None) is not None:
            parser.error(f"{option_string}: argumento repetido")
        setattr(namespace, self.dest, values)


def positive(value):
    if not re.fullmatch(r"[0-9]+", value) or int(value) < 1:
        raise argparse.ArgumentTypeError("debe ser un entero positivo")
    return int(value)


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, encoding="utf-8", check=True).stdout.strip()


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter, allow_abbrev=False)
    parser.add_argument("--plan", required=True, action=Once)
    parser.add_argument("--runtime", required=True, choices=("claude", "codex"), action=Once)
    parser.add_argument("--max-sessions", required=True, type=positive, action=Once)
    parser.add_argument("--session-timeout", type=positive, action=Once)
    args = parser.parse_args(argv)
    args.session_timeout = args.session_timeout or 3600
    plan = Path(args.plan).resolve()
    if not plan.is_file() or plan.name != "plan.md" or plan.parent.parent.name != "specs":
        parser.error("--plan: se requiere specs/<feature>/plan.md existente")
    root = plan.parent.parent.parent
    try:
        top = Path(git(root, "rev-parse", "--show-toplevel")).resolve()
        gitdir = Path(git(root, "rev-parse", "--absolute-git-dir")).resolve()
        common = Path(git(root, "rev-parse", "--path-format=absolute", "--git-common-dir")).resolve()
        if top != root or gitdir == common:
            raise ValueError
    except (OSError, ValueError, subprocess.CalledProcessError):
        parser.error("--plan: debe pertenecer a la raíz de un worktree Git vinculado")
    executable = shutil.which(args.runtime)
    if not executable or Path(executable).suffix.lower() in (".cmd", ".bat"):
        parser.error("--runtime: ejecutable ausente o lanzador .cmd/.bat incompatible")
    args.plan, args.root, args.executable = plan, root, executable
    return args


def json_object(text):
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError("clave JSON duplicada")
            result[key] = value
        return result
    return json.loads(text, object_pairs_hook=unique, parse_constant=lambda value: (_ for _ in ()).throw(ValueError("constante JSON inválida")))


def validate_result(value):
    if not isinstance(value, dict) or set(value) != {"status", "reason"}:
        raise ValueError("objeto final inválido")
    if value["status"] not in ("continue", "done", "blocked") or not isinstance(value["reason"], str):
        raise ValueError("estado o motivo inválido")
    if value["status"] == "blocked" and not value["reason"].strip():
        raise ValueError("bloqueo sin motivo")
    return value


def verified_done(root, plan):
    """Fail closed when the committed completion or batch records are ambiguous."""
    if git(root, "status", "--porcelain", "--untracked-files=all"):
        return False
    relative = plan.relative_to(root).as_posix()
    try:
        content = git(root, "show", f"HEAD:{relative}")
    except subprocess.CalledProcessError:
        return False
    batches, current, ids = {}, None, set()
    for line in content.splitlines():
        if line.startswith("## "):
            heading = BATCH.fullmatch(line)
            current = heading.group(1) if heading else None
            if current is not None:
                if current in batches:
                    return False
                batches[current] = []
        match = TASK.fullmatch(line)
        if match:
            state, task = match.groups()
            if current is None or task in ids or state not in ("x", "-"):
                return False
            ids.add(task)
            batches[current].append(task)
        elif re.match(r"^- \[[^]]+\] T\d{2}\b", line):
            return False
    if not ids:
        return False
    if not re.search(r"(?m)^Batch review: required\s*$", content):
        return True
    try:
        progress = git(root, "show", f"HEAD:{plan.parent.relative_to(root).as_posix()}/progress.md")
    except subprocess.CalledProcessError:
        return False
    sections = re.split(r"(?m)^### Lote (\d+)\s*$", progress)
    if len(sections) % 2 == 0:
        return False
    records = {}
    for i in range(1, len(sections), 2):
        if sections[i] in records:
            return False
        records[sections[i]] = sections[i + 1].split("\n## ", 1)[0]
    for number, tasks in batches.items():
        if not tasks:
            continue
        record = records.get(number, "")
        header = record.split("#### Ronda", 1)[0]
        task_lines = re.findall(r"(?m)^Tareas: (.+)$", header)
        states = re.findall(r"(?m)^Estado: (.+)$", header)
        rounds = re.findall(r"(?ms)^#### Ronda (\d+)\s*\n(.*?)(?=^#### |\Z)", record)
        if len(task_lines) != 1 or [x.strip() for x in task_lines[0].split(",")] != tasks or states != ["approved"] or not rounds:
            return False
        results = re.findall(r"(?m)^Resultado: (.+)$", rounds[-1][1])
        if results != ["PASS"]:
            return False
    return True


def kill_tree(process):
    if os.name == "nt":
        subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    else:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    process.communicate()


def run_process(command, cwd, prompt, timeout):
    options = {"creationflags": subprocess.CREATE_NEW_PROCESS_GROUP} if os.name == "nt" else {"start_new_session": True}
    process = subprocess.Popen(command, cwd=cwd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, encoding="utf-8", **options)
    try:
        stdout, _ = process.communicate(prompt, timeout=timeout)
    except subprocess.TimeoutExpired:
        kill_tree(process)
        raise ValueError("la sesión agotó su tiempo")
    except BaseException:
        # La sesión está en otro grupo de procesos: Ctrl+C no le llega y
        # seguiría escribiendo en el worktree.
        kill_tree(process)
        raise
    if process.returncode != 0:
        raise ValueError(f"la sesión terminó con código {process.returncode}")
    return stdout


def session(args):
    prompt = (f"Ejecuta aisy-implement-feature de forma desatendida solo para el plan {str(args.plan)!r}. "
              "Procesa como máximo una tarea por sesión; conserva el worktree y sigue la recuperación, "
              "persistencia y revisión de lotes de la skill. No hagas preguntas interactivas: si necesitas "
              "intervención humana, devuelve blocked con motivo. No elimines el worktree. "
              "Tu respuesta final debe ser exclusivamente un objeto JSON con las claves status y reason: "
              "status es continue si queda trabajo ejecutable, done solo si el plan y sus revisiones "
              "están completos y versionados, o blocked si requiere intervención. reason es una cadena "
              "y no puede estar vacía para blocked.")
    try:
        common_dir = Path(git(args.root, "rev-parse", "--path-format=absolute", "--git-common-dir"))
        if common_dir.is_absolute() and (common_dir / "aisy" / "execution").is_dir():
            prompt += "\nRegistro de ejecución: activado"
    except (OSError, ValueError, subprocess.CalledProcessError):
        pass

    with tempfile.TemporaryDirectory(prefix="aisy-unattended-") as temp:
        schema = json.dumps(SCHEMA, separators=(",", ":"))
        if args.runtime == "codex":
            schema_path = Path(temp) / "schema.json"
            result_path = Path(temp) / "result.json"
            schema_path.write_text(schema, encoding="utf-8")
            command = [args.executable, "exec", "-c", 'approval_policy="never"', "--ephemeral", "-s", "workspace-write", "-C", str(args.root), "--output-schema", str(schema_path), "-o", str(result_path), "-"]
            run_process(command, args.root, prompt, args.session_timeout)
            value = json_object(result_path.read_text(encoding="utf-8"))
        else:
            command = [args.executable, "-p", "--permission-prompts", "none", "--permission-mode", "acceptEdits", "--output-format", "json", "--json-schema", schema, "--no-session-persistence"]
            envelope = json_object(run_process(command, args.root, prompt, args.session_timeout))
            if not isinstance(envelope, dict) or envelope.get("type") != "result" or envelope.get("subtype") != "success" or envelope.get("is_error") is not False or "structured_output" not in envelope:
                raise ValueError("envoltura de Claude inválida")
            value = envelope["structured_output"]
        return validate_result(value)


def main(argv=None):
    # Un `reason` fuera de la página de códigos (stdout redirigido en Windows) no
    # debe convertir un resultado válido en un fallo.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    args = parse_args(argv)
    if args.runtime == "codex":
        print("Aviso: el modo desatendido con Codex no está soportado. El sandbox workspace-write no puede "
              "escribir el gitdir del worktree y la sesión no podrá hacer commits.", file=sys.stderr)
    count = 0
    reason = ""
    try:
        while count < args.max_sessions:
            count += 1
            try:
                result = session(args)
                if result["status"] == "done":
                    if not verified_done(args.root, args.plan):
                        raise ValueError("done sin avance y PASS verificables en HEAD")
                    print(f"Completado; sesiones {count}/{args.max_sessions}. {result['reason']}")
                    return 0
                if result["status"] == "blocked":
                    print(f"Bloqueado; sesiones {count}/{args.max_sessions}. {result['reason']}")
                    return 3
                reason = result["reason"].strip()
            except (OSError, ValueError, subprocess.SubprocessError) as exc:
                print(f"Sesión fallida o resultado inválido; sesiones {count}/{args.max_sessions}: {exc}", file=sys.stderr)
                return 5
        print(f"Límite alcanzado; sesiones {count}/{args.max_sessions}." + (f" {reason}" if reason else ""))
        return 4
    except KeyboardInterrupt:
        print(f"Interrumpido; sesiones {count}/{args.max_sessions}. Se conserva el worktree.", file=sys.stderr)
        return 130
    except Exception as exc:
        print(f"Error interno; sesiones {count}/{args.max_sessions}: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
