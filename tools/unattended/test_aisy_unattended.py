"""Pruebas del ejecutor desatendido (FR-006 y FR-007). Solo biblioteca estándar.

Ejecutar desde la raíz del repositorio:

    python -m unittest discover -s tools/unattended -p "test_*.py"

En Windows también:

    py -3 -m unittest discover -s tools/unattended -p "test_*.py"

Requiere git en PATH. Nunca invoca claude ni codex: cada sesión se redirige a un
runtime falso ejecutado con sys.executable, de modo que main(), el lanzamiento
del proceso y el análisis de su salida son los reales.
"""

import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
from unittest import mock

import aisy_unattended as runner

RUNTIMES = ("claude", "codex")

# Recibe <directorio de control> y después los argumentos que el runner habría
# pasado al runtime real. La respuesta N es para la sesión N; la última se repite.
FAKE_RUNTIME = """\
import json
from pathlib import Path
import sys

control = Path(sys.argv[1])
argv = sys.argv[2:]
prompt = sys.stdin.buffer.read().decode("utf-8")
log_path = control / "launches.jsonl"
previous = len(log_path.read_text(encoding="utf-8").splitlines()) if log_path.exists() else 0
with log_path.open("a", encoding="utf-8") as log:
    log.write(json.dumps({"argv": argv, "prompt": prompt}) + "\\n")
replies = json.loads((control / "replies.json").read_text(encoding="utf-8"))
reply = replies[min(previous, len(replies) - 1)]
if reply["result_file"] is not None:
    Path(argv[argv.index("-o") + 1]).write_text(reply["result_file"], encoding="utf-8")
sys.stdout.buffer.write(reply["stdout"].encode("utf-8"))
sys.exit(reply["exit"])
"""

# Sesión que no termina: lanza un nieto que escribe sin parar en <control>/heartbeat.
# El nieto se detiene solo al cabo de un minuto por si la prueba falla.
HANGING_RUNTIME = """\
from pathlib import Path
import subprocess
import sys
import time

WRITER = '''
import sys, time
end = time.monotonic() + 60
while time.monotonic() < end:
    with open(sys.argv[1], "a") as heartbeat:
        heartbeat.write(".")
    time.sleep(0.05)
'''
heartbeat = str(Path(sys.argv[1]) / "heartbeat")
subprocess.Popen([sys.executable, "-c", WRITER, heartbeat], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(60)
"""

DONE_PLAN = """\
# Plan de prueba

## Lote 1 · Demo

- [x] T01 · Demo: Hacer la demo.
"""

REVIEWED_PLAN = """\
# Plan de prueba

Batch review: required

## Lote 1 · Demo

- [x] T01 · Demo: Hacer la demo.
"""

PASS_PROGRESS = """\
# Progreso

## Lotes

### Lote 1

Tareas: T01
Base: 0000000
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 1111111
Requisitos: 2222222
Resultado: PASS
"""


def result_object(status, reason="motivo"):
    return {"status": status, "reason": reason}


def claude_envelope(structured_output, **overrides):
    envelope = {
        "type": "result",
        "subtype": "success",
        "is_error": False,
        "result": json.dumps(structured_output),
        "structured_output": structured_output,
    }
    envelope.update(overrides)
    return envelope


def raw_reply(runtime, text, exit_code=0):
    """Respuesta con el texto final exacto en el canal que lee cada adaptador."""
    if runtime == "codex":
        return {"stdout": "", "result_file": text, "exit": exit_code}
    return {"stdout": text, "result_file": None, "exit": exit_code}


def reply_for(runtime, value, exit_code=0):
    """Respuesta bien transportada cuyo objeto final es `value`."""
    payload = value if runtime == "codex" else claude_envelope(value)
    return raw_reply(runtime, json.dumps(payload), exit_code)


class RunnerTestCase(unittest.TestCase):
    """Repo Git temporal con un worktree vinculado y un runtime falso."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="aisy-runner-test-")
        self.addCleanup(temp.cleanup)
        self.temp = Path(temp.name).resolve()

        # Aísla git de la configuración y variables del usuario (hooks, firma,
        # excludes, GIT_DIR heredado al ejecutar desde un hook).
        environment = mock.patch.dict(os.environ)
        environment.start()
        self.addCleanup(environment.stop)
        for name in [name for name in os.environ if name.upper().startswith("GIT_")]:
            del os.environ[name]
        empty_config = self.temp / "empty.gitconfig"
        empty_config.write_bytes(b"")
        os.environ["GIT_CONFIG_GLOBAL"] = str(empty_config)
        os.environ["GIT_CONFIG_NOSYSTEM"] = "1"

        self.main_repo = self.temp / "repo"
        self.main_repo.mkdir()
        self.git(self.main_repo, "init", "--quiet")
        self.git(self.main_repo, "config", "user.name", "Runner Test")
        self.git(self.main_repo, "config", "user.email", "runner-test@example.invalid")
        self.git(self.main_repo, "config", "commit.gpgsign", "false")
        self.git(self.main_repo, "config", "core.autocrlf", "false")
        self.git(self.main_repo, "config", "core.hooksPath", str(self.temp / "no-hooks"))
        self.git(self.main_repo, "commit", "--quiet", "--allow-empty", "-m", "init")
        self.worktree = self.temp / "wt"
        self.git(self.main_repo, "worktree", "add", "--quiet", "-b", "feature", str(self.worktree))
        self.feature = self.worktree / "specs" / "demo"
        self.plan = self.feature / "plan.md"
        self.commit_files({"plan.md": DONE_PLAN})

        self.control = self.temp / "control"
        self.control.mkdir()
        self.fake_script = self.temp / "fake_runtime.py"
        self.fake_script.write_text(FAKE_RUNTIME, encoding="utf-8")

        # Una ruta que no existe: si la redirección fallara, no se ejecutaría
        # ningún runtime real.
        self.fake_executable = str(self.temp / "missing-runtime.exe")
        which = mock.patch.object(runner.shutil, "which", return_value=self.fake_executable)
        self.which = which.start()
        self.addCleanup(which.stop)

        real_run_process = runner.run_process

        def redirected(command, cwd, prompt, timeout):
            self.assertEqual(command[0], self.fake_executable)
            fake = [sys.executable, str(self.fake_script), str(self.control)]
            return real_run_process(fake + command[1:], cwd, prompt, timeout)

        process = mock.patch.object(runner, "run_process", side_effect=redirected)
        self.run_process = process.start()
        self.addCleanup(process.stop)

    def git(self, root, *args):
        completed = subprocess.run(
            ["git", "-C", str(root), *args], capture_output=True, text=True, encoding="utf-8", check=True
        )
        return completed.stdout.strip()

    def write_feature_files(self, files):
        self.feature.mkdir(parents=True, exist_ok=True)
        for name, content in files.items():
            (self.feature / name).write_bytes(content.encode("utf-8"))

    def commit_files(self, files):
        self.write_feature_files(files)
        self.git(self.worktree, "add", "--all")
        self.git(self.worktree, "commit", "--quiet", "--allow-empty", "-m", "fixture")

    def set_replies(self, *replies):
        (self.control / "replies.json").write_text(json.dumps(replies), encoding="utf-8")
        log = self.control / "launches.jsonl"
        if log.exists():
            log.unlink()

    def launches(self):
        log = self.control / "launches.jsonl"
        if not log.exists():
            return []
        return [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]

    def arguments(self, runtime="claude", max_sessions=3):
        return ["--plan", str(self.plan), "--runtime", runtime, "--max-sessions", str(max_sessions)]

    def run_main(self, argv):
        """Devuelve (código de salida, stdout, stderr), incluido el exit de argparse."""
        stdout, stderr = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            try:
                code = runner.main(argv)
            except SystemExit as exc:
                code = exc.code
        return code, stdout.getvalue(), stderr.getvalue()

    def assert_stops_after_one_session(self, runtime, reply):
        """La respuesta mala va seguida de `continue` válidos que no deben pedirse."""
        self.set_replies(reply, reply_for(runtime, result_object("continue")))
        code, _, stderr = self.run_main(self.arguments(runtime))
        self.assertEqual(code, 5, stderr)
        self.assertEqual(len(self.launches()), 1, stderr)


class InvalidInvocationTests(RunnerTestCase):
    def setUp(self):
        super().setUp()
        self.set_replies(reply_for("claude", result_object("continue")))

    def assert_rejected(self, argv, argument):
        code, _, stderr = self.run_main(argv)
        self.assertEqual(code, 2, stderr)
        # La línea de uso nombra todas las opciones; se comprueba la del error.
        self.assertIn(argument, stderr.strip().splitlines()[-1])
        self.run_process.assert_not_called()
        self.assertEqual(self.launches(), [])

    def without(self, option):
        argv = self.arguments()
        index = argv.index(option)
        return argv[:index] + argv[index + 2:]

    def replacing(self, option, value):
        argv = self.arguments()
        argv[argv.index(option) + 1] = value
        return argv

    def test_missing_required_option_is_named_and_nothing_launches(self):
        for option in ("--plan", "--runtime", "--max-sessions"):
            with self.subTest(option=option):
                self.assert_rejected(self.without(option), option)

    def test_repeated_option_is_rejected_even_with_the_same_value(self):
        base = self.arguments() + ["--session-timeout", "60"]
        for option in ("--plan", "--runtime", "--max-sessions", "--session-timeout"):
            with self.subTest(option=option):
                value = base[base.index(option) + 1]
                self.assert_rejected(base + [option, value], option)

    def test_max_sessions_must_be_a_positive_decimal_integer(self):
        for value in ("0", "-1", "1.5", "+1", " 2", "abc", ""):
            with self.subTest(value=value):
                self.assert_rejected(self.replacing("--max-sessions", value), "--max-sessions")

    def test_session_timeout_must_be_a_positive_integer(self):
        for value in ("0", "-5", "1.5", "abc"):
            with self.subTest(value=value):
                self.assert_rejected(self.arguments() + ["--session-timeout", value], "--session-timeout")

    def test_runtime_must_be_exactly_claude_or_codex(self):
        for value in ("gemini", "Claude", "codex.exe", ""):
            with self.subTest(value=value):
                self.assert_rejected(self.replacing("--runtime", value), "--runtime")

    def test_unknown_or_abbreviated_option_is_rejected(self):
        self.assert_rejected(self.arguments() + ["--model", "x"], "--model")
        self.assert_rejected(self.arguments() + ["--session", "5"], "--session")

    def test_plan_must_be_an_existing_plan_md_under_specs(self):
        other_name = self.feature / "other.md"
        other_name.write_text(DONE_PLAN, encoding="utf-8")
        outside_specs = self.worktree / "docs" / "demo" / "plan.md"
        outside_specs.parent.mkdir(parents=True)
        outside_specs.write_text(DONE_PLAN, encoding="utf-8")
        for path in (self.feature / "missing" / "plan.md", self.feature, other_name, outside_specs):
            with self.subTest(path=path):
                self.assert_rejected(self.replacing("--plan", str(path)), "--plan")

    def test_plan_in_main_checkout_or_outside_git_is_rejected(self):
        for root in (self.main_repo, self.temp / "not-a-repo"):
            with self.subTest(root=root.name):
                plan = root / "specs" / "demo" / "plan.md"
                plan.parent.mkdir(parents=True)
                plan.write_text(DONE_PLAN, encoding="utf-8")
                self.assert_rejected(self.replacing("--plan", str(plan)), "--plan")

    def test_missing_or_shell_wrapper_executable_is_rejected(self):
        for executable in (None, str(self.temp / "claude.cmd"), str(self.temp / "codex.BAT")):
            with self.subTest(executable=executable):
                self.which.return_value = executable
                self.assert_rejected(self.arguments(), "--runtime")


class SessionLimitTests(RunnerTestCase):
    def test_always_continue_launches_exactly_the_maximum_and_exits_4(self):
        for runtime in RUNTIMES:
            for maximum in (1, 3):
                with self.subTest(runtime=runtime, maximum=maximum):
                    self.set_replies(reply_for(runtime, result_object("continue", "")))
                    code, stdout, stderr = self.run_main(self.arguments(runtime, maximum))
                    self.assertEqual(code, 4, stderr)
                    self.assertEqual(len(self.launches()), maximum)
                    self.assertIn(f"{maximum}/{maximum}", stdout)

    def test_each_session_receives_the_plan_through_its_runtime_adapter(self):
        subscription = self.main_repo / ".git" / "aisy" / "execution"
        launch_runtime = self.run_process.side_effect
        activation = "Registro de ejecución: activado"

        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                def launch_then_update_subscription(*args):
                    output = launch_runtime(*args)
                    session = len(self.launches())
                    if session == 1:
                        subscription.mkdir(parents=True)
                    elif session == 2 and runtime == "claude":
                        subscription.rmdir()
                    return output

                self.run_process.side_effect = launch_then_update_subscription
                self.set_replies(reply_for(runtime, result_object("continue")))
                maximum = 3 if runtime == "claude" else 2
                try:
                    self.run_main(self.arguments(runtime, maximum))
                finally:
                    if subscription.is_dir():
                        subscription.rmdir()
                launches = self.launches()
                self.assertEqual(len(launches), maximum)
                self.assertNotIn(activation, launches[0]["prompt"].splitlines())
                self.assertEqual(launches[1]["prompt"].splitlines().count(activation), 1)
                if runtime == "claude":
                    self.assertNotIn(activation, launches[2]["prompt"].splitlines())
                for launch in launches:
                    self.assertIn(repr(str(self.plan)), launch["prompt"])
                    if runtime == "codex":
                        self.assertEqual(launch["argv"][0], "exec")
                        self.assertIn('approval_policy="never"', launch["argv"])
                    else:
                        self.assertEqual(launch["argv"][0], "-p")
                        index = launch["argv"].index("--permission-prompts")
                        self.assertEqual(launch["argv"][index + 1], "none")


class ValidFinalResultTests(RunnerTestCase):
    def test_done_with_committed_tasks_exits_0_and_stops(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                self.set_replies(reply_for(runtime, result_object("done", "terminado")))
                code, stdout, stderr = self.run_main(self.arguments(runtime))
                self.assertEqual(code, 0, stderr)
                self.assertEqual(len(self.launches()), 1)
                self.assertIn("terminado", stdout)

    def test_done_with_committed_batch_pass_exits_0(self):
        self.commit_files({"plan.md": REVIEWED_PLAN, "progress.md": PASS_PROGRESS})
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                self.set_replies(reply_for(runtime, result_object("done")))
                code, _, stderr = self.run_main(self.arguments(runtime))
                self.assertEqual(code, 0, stderr)
                self.assertEqual(len(self.launches()), 1)

    def test_done_on_the_last_allowed_session_wins_over_the_limit(self):
        proceed = reply_for("claude", result_object("continue"))
        self.set_replies(proceed, proceed, reply_for("claude", result_object("done")))
        code, _, stderr = self.run_main(self.arguments("claude", 3))
        self.assertEqual(code, 0, stderr)
        self.assertEqual(len(self.launches()), 3)

    def test_blocked_exits_3_reports_reason_and_stops(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                self.set_replies(
                    reply_for(runtime, result_object("blocked", "falta una decision humana")),
                    reply_for(runtime, result_object("continue")),
                )
                code, stdout, stderr = self.run_main(self.arguments(runtime))
                self.assertEqual(code, 3, stderr)
                self.assertEqual(len(self.launches()), 1)
                self.assertIn("falta una decision humana", stdout)

    def test_reason_outside_the_stdout_encoding_keeps_the_blocked_exit(self):
        # stdout redirigido en Windows: cp1252 estricto, sin representación para →.
        self.set_replies(reply_for("claude", result_object("blocked", "paso A → paso B")))
        raw, stderr = io.BytesIO(), io.StringIO()
        stdout = io.TextIOWrapper(raw, encoding="cp1252")
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            code = runner.main(self.arguments())
        stdout.flush()
        self.assertEqual(code, 3, stderr.getvalue())
        self.assertIn("paso A ? paso B", raw.getvalue().decode("cp1252"))


class ReportingTests(RunnerTestCase):
    def test_limit_reports_the_reason_of_the_last_continue(self):
        self.set_replies(
            reply_for("claude", result_object("continue", "queda T02")),
            reply_for("claude", result_object("continue", "queda T03")),
        )
        code, stdout, stderr = self.run_main(self.arguments("claude", 2))
        self.assertEqual(code, 4, stderr)
        self.assertIn("queda T03", stdout)
        self.assertNotIn("queda T02", stdout)

    def test_codex_warns_on_stderr_that_it_is_not_supported(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                self.set_replies(reply_for(runtime, result_object("done")))
                code, stdout, stderr = self.run_main(self.arguments(runtime))
                self.assertEqual(code, 0, stderr)
                self.assertNotIn("no está soportado", stdout)
                if runtime == "codex":
                    self.assertIn("no está soportado", stderr)
                    self.assertIn("commits", stderr)
                else:
                    self.assertEqual(stderr, "")


class InvalidFinalResultTests(RunnerTestCase):
    def test_object_that_breaks_the_contract_exits_5(self):
        invalid = {
            "extra key": {"status": "continue", "reason": "", "next": "T02"},
            "missing reason": {"status": "continue"},
            "missing status": {"reason": "x"},
            "unknown status": result_object("success"),
            "status with other case": result_object("Continue"),
            "reason is not a string": result_object("continue", None),
            "blocked with empty reason": result_object("blocked", ""),
            "blocked with blank reason": result_object("blocked", " \n\t"),
            "array around object": [result_object("continue")],
            "object serialized as string": json.dumps(result_object("continue")),
            "null": None,
        }
        for runtime in RUNTIMES:
            for name, value in invalid.items():
                with self.subTest(runtime=runtime, case=name):
                    self.assert_stops_after_one_session(runtime, reply_for(runtime, value))

    def test_codex_result_file_must_contain_only_one_json_object(self):
        valid = json.dumps(result_object("continue"))
        invalid = {
            "empty": "",
            "text before": "Resultado: " + valid,
            "text after": valid + "\nListo.",
            "code fence": "```json\n" + valid + "\n```",
            "two objects": valid + "\n" + valid,
            "duplicate key": '{"status":"blocked","status":"continue","reason":"x"}',
        }
        for name, text in invalid.items():
            with self.subTest(case=name):
                self.assert_stops_after_one_session("codex", raw_reply("codex", text))

    def test_codex_ignores_valid_json_on_stdout_when_result_file_is_missing(self):
        reply = {"stdout": json.dumps(result_object("continue")), "result_file": None, "exit": 0}
        self.assert_stops_after_one_session("codex", reply)

    def test_claude_stdout_must_be_only_one_envelope_without_duplicate_keys(self):
        value = result_object("continue")
        valid = json.dumps(claude_envelope(value))
        prefix = '{"type":"result","subtype":"success",'
        output = json.dumps(value)
        invalid = {
            "empty": "",
            "text before": "Aviso\n" + valid,
            "text after": valid + "\nListo.",
            "two envelopes": valid + "\n" + valid,
            "bare result object without envelope": output,
            "envelope inside array": "[" + valid + "]",
            "duplicate is_error": prefix + '"is_error":true,"is_error":false,"structured_output":' + output + "}",
            "duplicate key in structured_output": prefix
            + '"is_error":false,"structured_output":{"status":"blocked","status":"continue","reason":"x"}}',
        }
        for name, text in invalid.items():
            with self.subTest(case=name):
                self.assert_stops_after_one_session("claude", raw_reply("claude", text))

    def test_claude_envelope_must_report_success(self):
        value = result_object("continue")
        invalid = {
            "is_error true": claude_envelope(value, is_error=True),
            "is_error as string": claude_envelope(value, is_error="false"),
            "is_error as zero": claude_envelope(value, is_error=0),
            "error subtype": claude_envelope(value, subtype="error_max_turns"),
            "other type": claude_envelope(value, type="assistant"),
        }
        for key in ("type", "subtype", "is_error"):
            envelope = claude_envelope(value)
            del envelope[key]
            invalid[f"missing {key}"] = envelope
        for name, envelope in invalid.items():
            with self.subTest(case=name):
                self.assert_stops_after_one_session("claude", raw_reply("claude", json.dumps(envelope)))

    def test_claude_never_falls_back_to_result_text_without_structured_output(self):
        envelope = claude_envelope(result_object("continue"))
        del envelope["structured_output"]
        self.assertIn("continue", envelope["result"])
        self.assert_stops_after_one_session("claude", raw_reply("claude", json.dumps(envelope)))

    def test_nonzero_exit_discards_an_otherwise_valid_result(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                reply = reply_for(runtime, result_object("continue"), exit_code=1)
                self.assert_stops_after_one_session(runtime, reply)

    def test_invalid_result_after_a_continue_stops_at_that_session(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                proceed = reply_for(runtime, result_object("continue"))
                self.set_replies(proceed, raw_reply(runtime, "no es JSON"), proceed)
                code, _, stderr = self.run_main(self.arguments(runtime, 5))
                self.assertEqual(code, 5, stderr)
                self.assertEqual(len(self.launches()), 2)
                self.assertIn("2/5", stderr)


class ProcessTreeTests(RunnerTestCase):
    """Al cortar una sesión no queda ningún descendiente escribiendo."""

    def setUp(self):
        super().setUp()
        self.fake_script.write_text(HANGING_RUNTIME, encoding="utf-8")
        self.heartbeat = self.control / "heartbeat"

    def assert_writer_stopped(self):
        self.assertTrue(self.heartbeat.exists(), "la sesión falsa no llegó a escribir")
        size = self.heartbeat.stat().st_size
        time.sleep(1)
        self.assertEqual(self.heartbeat.stat().st_size, size)

    def test_interrupt_kills_the_session_tree_and_exits_130(self):
        real_communicate = subprocess.Popen.communicate

        def communicate(process, input=None, timeout=None):
            # Solo la sesión recibe prompt; git y la limpieza usan el real.
            if input is None:
                return real_communicate(process, input, timeout)
            deadline = time.monotonic() + 30
            while not self.heartbeat.exists() and time.monotonic() < deadline:
                time.sleep(0.05)
            raise KeyboardInterrupt

        with mock.patch.object(subprocess.Popen, "communicate", communicate):
            code, _, stderr = self.run_main(self.arguments())
        self.assertEqual(code, 130, stderr)
        self.assertIn("1/3", stderr)
        self.assert_writer_stopped()

    def test_timeout_kills_the_session_tree_and_exits_5(self):
        code, _, stderr = self.run_main(self.arguments() + ["--session-timeout", "5"])
        self.assertEqual(code, 5, stderr)
        self.assertIn("agotó su tiempo", stderr)
        self.assert_writer_stopped()


class UnverifiedDoneTests(RunnerTestCase):
    """`done` solo vale si HEAD acredita las tareas y el PASS de cada lote."""

    def assert_done_rejected(self):
        for runtime in RUNTIMES:
            with self.subTest(runtime=runtime):
                self.assert_stops_after_one_session(runtime, reply_for(runtime, result_object("done")))

    def test_pending_task(self):
        self.commit_files({"plan.md": DONE_PLAN.replace("- [x]", "- [ ]")})
        self.assert_done_rejected()

    def test_blocked_task(self):
        self.commit_files({"plan.md": DONE_PLAN.replace("- [x]", "- [blocked]")})
        self.assert_done_rejected()

    def test_completion_not_committed(self):
        self.commit_files({"plan.md": DONE_PLAN.replace("- [x]", "- [ ]")})
        self.write_feature_files({"plan.md": DONE_PLAN})
        self.assert_done_rejected()

    def test_required_review_without_progress_file(self):
        self.commit_files({"plan.md": REVIEWED_PLAN})
        self.assert_done_rejected()

    def test_pass_present_only_in_the_working_copy(self):
        self.commit_files({"plan.md": REVIEWED_PLAN})
        self.write_feature_files({"progress.md": PASS_PROGRESS})
        self.assert_done_rejected()

    def test_last_round_is_not_pass(self):
        for outcome in ("CHANGES_REQUESTED", "invalid", "in_progress"):
            with self.subTest(outcome=outcome):
                progress = PASS_PROGRESS.replace("Resultado: PASS", f"Resultado: {outcome}")
                self.commit_files({"plan.md": REVIEWED_PLAN, "progress.md": progress})
                self.assert_done_rejected()

    def test_earlier_pass_superseded_by_a_later_round(self):
        progress = PASS_PROGRESS + "\n#### Ronda 2\n\nResultado: CHANGES_REQUESTED\n"
        self.commit_files({"plan.md": REVIEWED_PLAN, "progress.md": progress})
        self.assert_done_rejected()

    def test_pass_round_without_approved_batch_state(self):
        progress = PASS_PROGRESS.replace("Estado: approved", "Estado: blocked")
        self.commit_files({"plan.md": REVIEWED_PLAN, "progress.md": progress})
        self.assert_done_rejected()

    def test_pass_that_covers_a_different_set_of_tasks(self):
        plan = REVIEWED_PLAN + "- [x] T02 · Extra: Hacer otra cosa.\n"
        self.commit_files({"plan.md": plan, "progress.md": PASS_PROGRESS})
        self.assert_done_rejected()

    def test_second_batch_without_its_own_pass(self):
        plan = REVIEWED_PLAN + "\n## Lote 2 · Extra\n\n- [x] T02 · Extra: Hacer otra cosa.\n"
        self.commit_files({"plan.md": plan, "progress.md": PASS_PROGRESS})
        self.assert_done_rejected()


if __name__ == "__main__":
    unittest.main()
