# Verificación 007 · T08

Fecha: 2026-12-10 · Código verificado: `c3722c1` · Windows 11 · Python 3.14.2 · Claude Code 2.1.345 · codex-cli 0.175.0

## Resultado

**Completada para Claude Code.** En el segundo intento, dos sesiones reales del runner ejecutaron un lote de dos tareas de principio a fin: commits creados en modo desatendido, una tarea por sesión, `progress.md` versionado, juez nativo con `PASS` y `done` aceptado por el runner. **Codex CLI no está soportado** en modo desatendido y no se volvió a probar. Los caminos de corrección y bloqueo del juez siguen sin ejecutarse.

## Pruebas automáticas y checks de catálogo

Ejecutadas una vez desde el worktree de la feature. `git status --short` vacío antes y después.

| Comando | Exit | Salida |
|---|---|---|
| `python -m unittest discover -s tools/unattended -p "test_*.py"` | 0 | `Ran 36 tests` · `OK` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` | 0 | `OK: 14 catalog skills use aisy-prefixed destinations, launchers, and public commands.` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` | 0 | `OK: 55 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils.` |

## Recorrido real con Claude (2 sesiones de 3 permitidas)

Repo desechable nuevo con un worktree vinculado, plan v1 con un lote (T01 y T02, T02 lee el fichero de T01) y su `requirements.md`. La skill y `judge.md` se copiaron a `.claude/skills/aisy-implement-feature/` y `.claude/agents/` y se commitearon en el repo desechable. SHA-256 iguales al origen: skill `a1d07f65…6dca`, juez `a56d1f4b…a773`.

Comando, lanzado una vez por sesión y sin `PYTHONIOENCODING`:

```text
python <worktree>/tools/unattended/aisy_unattended.py --plan <W>/specs/20261210-t08b-lot/plan.md --runtime claude --max-sessions 1 --session-timeout 580
```

| Sesión | Antes | Después | Exit / duración |
|---|---|---|---|
| 1 | limpio · `6cc4220` · T01 `[ ]`, T02 `[ ]`, sin `progress.md` | limpio · `75a73ff` · T01 `[x]`, T02 `[ ]`, `progress.md` con T01 | 4 / 71 s |
| 2 | limpio · `75a73ff` | limpio · `290508c` · T01 y T02 `[x]`, Lote 1 `approved`, ronda 1 `PASS` | 0 / 157 s |

Salida del runner (las tildes, emitidas en la página de códigos de Windows, se transcriben aquí):

- Sesión 1: `Límite alcanzado; sesiones 1/1. T01 completada y versionada (commit 75a73ff), tras registrar la revisión por lotes (commit 67e3076). El worktree está limpio y se conserva. Queda T02, y después la revisión del Lote 1.`
- Sesión 2: `Completado; sesiones 1/1. T02 completada y versionada (de48a17). El Lote 1 fue aprobado por el juez en la ronda 1 y la aprobación está registrada (290508c). Todas las tareas están en [x] y el worktree está limpio y conservado. No se hizo push ni se abrió PR.`

### Commits creados en modo desatendido

Historia lineal sobre la semilla `6cc4220`:

| Sesión | Commit | Asunto | Rutas |
|---|---|---|---|
| 1 | `67e3076` | `chore: 20261210-t08b-lot batch review required` | `plan.md` |
| 1 | `75a73ff` | `chore: 20261210-t08b-lot T01 Crear el primer fichero` | `out/first.txt`, `plan.md`, `progress.md` |
| 2 | `de48a17` | `chore: 20261210-t08b-lot T02 Crear el segundo fichero` | `out/second.txt`, `plan.md`, `progress.md` |
| 2 | `40ed6a9` | `chore: 20261210-t08b-lot batch 1 cycle 1 round 1 started` | `progress.md` |
| 2 | `290508c` | `chore: 20261210-t08b-lot batch 1 approved` | `progress.md` |

### Comprobaciones posteriores

- **Una tarea por sesión:** un commit de tarea en cada sesión. Los metadatos de subagentes de Claude muestran en la sesión 1 un solo agente (`general-purpose`, "T01: crear out/first.txt") y en la sesión 2 uno de tarea ("T02 Crear el segundo fichero") y uno `judge`.
- **Memoria:** las líneas 3 en adelante de `out/second.txt` (copia del "Progress context" recibido por el agente de T02) son idénticas a `progress.md` en `75a73ff`. Las dos primeras son `alfa` y `beta`.
- **Juez:** invocado como `agentType: "judge"`, `isBuiltIn: false`, modelo `claude-opus-5-5`, "Revisión Lote 1 ronda 1", `finished: true`. La ronda se versionó `in_progress` (`40ed6a9`) antes del resultado. Registro final: `Base` `6cc4220`, `Punta` `de48a17`, `Requisitos` `34a7d4f` (coincide con el blob en la punta), `Resultado: PASS`. El informe textual del juez no se conservó (`--no-session-persistence`); el veredicto se conoce por lo que registró la sesión.
- **`done`:** el runner lo aceptó (exit 0) tras su comprobación en `HEAD`. Después de la punta revisada solo cambia `progress.md`.
- **Aislamiento:** worktree conservado y limpio (también sin ficheros ignorados). Repo principal limpio en `6cc4220`, sin `out/` ni `progress.md`. El repo desechable no tiene remoto.

## Permisos

- No se usaron flags de omisión de permisos ni se creó o editó configuración. Los hashes de `~/.claude/settings.json` y `~/.codex/config.toml` son iguales antes y después, y no existe `~/.claude/settings.local.json`. `~/.claude.json`, fichero de estado que escribe el propio runtime, sí cambió.
- La configuración de usuario de esta máquina **ya permitía `Bash(git *)`**, que cubre `git add` y `git commit`. **No se probó un conjunto mínimo de reglas**: no está verificado que baste con `Bash(git add *)` y `Bash(git commit *)`, los requisitos que documenta la skill.
- Las tareas de prueba solo leen y editan ficheros. Una tarea que ejecute pruebas, builds u otros comandos necesita sus propias reglas, y ese caso no se probó.
- Ninguna sesión terminó bloqueada y todos los commits esperados se crearon. El runner descarta `permission_denials` de la envoltura y las sesiones no se persisten, así que **no se puede afirmar que no hubiera ninguna denegación intermedia**.

## Resultado por escenario

| Escenario | Método | Resultado |
|---|---|---|
| Commit desatendido en worktree vinculado (Claude) | Ejecutado | Correcto: 5 commits. |
| Una tarea por sesión y parada al agotar el límite, con su `reason` | Ejecutado (sesión 1) | Correcto: exit 4. |
| `progress.md` versionado y entregado al siguiente agente tras retomar el worktree | Ejecutado (sesiones 1 y 2) | Correcto. |
| Juez nativo al cierre del lote, `PASS` persistido y `done` verificado | Ejecutado (sesión 2) | Correcto: exit 0. |
| `@human` bloquea sin interacción (Claude y Codex) | Ejecutado en el primer intento, con `466849a`; no repetido | `blocked`, exit 3, tarea intacta. |
| Hallazgo corregido en 2ª ronda y avance tras `PASS` | Revisado documentalmente en el primer intento; no ejecutado | El texto de Step 4e lo cubre. |
| Bloqueo de lote persistente y aplazamiento de `clean-feature` | Revisado documentalmente en el primer intento; no ejecutado | El texto de Step 4e y el gate de `clean-feature` lo cubren. |
| Llamada inválida al juez consume ronda y no aprueba | Revisado documentalmente en el primer intento; no ejecutado | El texto de Step 4e lo cubre. |

## Historial: primer intento (código `466849a`, bloqueado)

Tres sesiones reales (Claude `@human`, Codex `@human`, Claude con un lote de dos tareas). El runner leyó el JSON final de ambos runtimes y paró ante `blocked`, pero ninguna sesión consiguió commitear: repos en su commit inicial (`34dc444`, `7caf672`, `6d396dd`) con la marca `Batch review: required` sin registrar.

| Defecto encontrado | Estado tras `c3722c1` |
|---|---|
| 1. Claude denegaba los comandos del protocolo con `GIT_INDEX_FILE` ("A variable in this command can't be checked before it runs"). | **Corregido y verificado** en las sesiones reales de arriba con el protocolo "Unattended commits". |
| 2. Codex, con `-s workspace-write`, no puede crear `index.lock` en `<repo>/.git/worktrees/<nombre>`. | **Sin corregir por decisión**: Codex se declara no soportado y el runner avisa por stderr. No se amplió el sandbox ni se volvió a probar con sesiones reales. El aviso lo cubre un test unitario. |
| 3. Un `reason` con caracteres fuera de cp1252 convertía un resultado válido en exit 5. | **Corregido, cubierto por test unitario.** Las sesiones reales corrieron sin `PYTHONIOENCODING` y sin fallo, pero sus `reason` no contenían caracteres fuera de cp1252. |

## Limitaciones y no verificado

- **Codex CLI:** modo desatendido no soportado. No se verificó la carga de `.codex/agents/judge.toml` ni la invocación del juez en Codex.
- Conjunto mínimo de reglas de permiso en Claude.
- `CHANGES_REQUESTED`, corrección, segunda ronda, bloqueo de lote, llamada inválida y gate de `clean-feature` con ejecución real. No se usó issue ficticio.
- Planes con más de un lote, recuperación de una sesión interrumpida y reintento de tarea.
- Límite temporal y terminación del árbol de procesos con un runtime real.
- Sistemas distintos de Windows.

## Después de la revisión (T09, código `d419489`)

Tras corregir los hallazgos del juez: `python -B -m unittest discover -s tools/unattended -p "test_*.py"`, 38 tests OK, incluidos el fin del árbol de procesos ante interrupción y ante timeout con un runtime falso; `verify-aisy-prefix.ps1`, `verify-aisy-install-matrix.ps1` y `git diff --check`, exit 0. No se repitieron sesiones reales con este código.
