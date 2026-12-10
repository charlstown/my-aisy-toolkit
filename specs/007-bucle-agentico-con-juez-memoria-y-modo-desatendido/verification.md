# Verificación 007 · T08

Fecha: 2026-12-10 · Código verificado: `466849a` · Windows 11 · Python 3.14 · Claude Code 2.1.345 · codex-cli 0.175.0

## Resultado

**Bloqueada.** El runner arranca ambos runtimes, lee su JSON final y detiene la ejecución ante `blocked`. En las tres sesiones reales no se pudo crear el primer commit en el worktree vinculado, así que no se observó ninguna tarea ejecutada, `progress.md`, el juez ni un `done`. SC-003 y los recorridos manuales de juez y memoria siguen sin verificar.

## Pruebas automáticas y checks de catálogo

Ejecutadas una vez desde el worktree de la feature. `git status --short` vacío antes y después.

| Comando | Exit | Salida |
|---|---|---|
| `python -m unittest discover -s tools/unattended -p "test_*.py"` | 0 | `Ran 33 tests` · `OK` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` | 0 | `OK: 14 catalog skills use aisy-prefixed destinations, launchers, and public commands.` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` | 0 | `OK: 55 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils.` |

## Sesiones reales (3 de 4 permitidas)

Cada caso usa un repo desechable nuevo con un worktree vinculado, un plan v1 y su `requirements.md`. La skill y el juez se copiaron del worktree a las rutas de `setup-ai.md` (`.claude/skills/aisy-implement-feature/`, `.claude/agents/judge.md`; `.agents/skills/aisy-implement-feature/`, `.codex/agents/judge.toml`) y se commitearon en el repo desechable. El SHA-256 de las tres copias de la skill coincide con el origen. No se encontró ninguna skill global `aisy-implement-feature`, y las sesiones aplicaron la adopción `Batch review: required` propia de la versión nueva.

Comando: `python tools/unattended/aisy_unattended.py --plan <W>/specs/<id>/plan.md --runtime <r> --max-sessions <N> --session-timeout 600`, con `PYTHONIOENCODING=utf-8`.

Sin flags de omisión de permisos ni cambios de configuración. Los hashes de los ficheros de configuración de usuario de Claude y Codex eran iguales antes de la primera sesión y después de la última. Las sesiones heredan la configuración de usuario de esta máquina.

| Caso | N | Exit / sesiones / duración | Antes | Después |
|---|---|---|---|---|
| A. Claude, tarea `@human` | 1 | 3 / 1 / 30 s | limpio · `34dc444` | ` M plan.md` · `34dc444` (sin commit) |
| B. Codex, tarea `@human` | 1 | 3 / 1 / 31 s | limpio · `7caf672` | ` M plan.md` · `7caf672` (sin commit) |
| C. Claude, 1 lote con T01 y T02 | 2 | 3 / 1 / 37 s | limpio · `6d396dd` | `M  plan.md` preparado · `6d396dd` (sin commit) |

En los tres casos el único diff es la línea `Batch review: required` (más una línea en blanco) en el preámbulo. Las tareas siguen en `[ ]`, no existe `progress.md` ni `out/`, y el repo principal quedó limpio en su commit inicial. Los worktrees se conservaron.

### Motivos devueltos en el JSON final (extractos de la salida del runner)

- **A:** `Permiso denegado: se rechazó automáticamente el comando Bash que debía preparar, validar y crear el commit "chore: 20261210-t08-human batch review required" (motivo: "A variable in this command can't be checked before it runs")`. Incluyó además los pasos pendientes de T01 `@human`.
- **B:** `La tarea T01 requiere que una persona abra el panel web ficticio, elija el color del distintivo y confirme cuál eligió. Además, Git denegó el permiso para crear index.lock al intentar registrar la adopción de la revisión por lotes`.
- **C:** `Se denegó un permiso necesario: GIT_INDEX_FILE=<ruta temporal> git -C <worktree> read-tree b13ccf9... Es el primer paso del protocolo «Commit a validated tree»`.

## Resultado por escenario

| Escenario | Método | Resultado |
|---|---|---|
| `@human` bloquea sin interacción (Claude) | Ejecutado (A) | Correcto: `blocked`, exit 3, T01 intacta. El commit de adopción falló por permisos. |
| `@human` bloquea sin interacción (Codex) | Ejecutado (B) | Correcto: `blocked`, exit 3, T01 intacta. El commit de adopción falló por sandbox. |
| Lectura del JSON final real | Ejecutado (A, B, C) | Correcto en ambos runtimes. |
| Parada tras `blocked` con margen restante | Ejecutado (C) | Correcto: 1/2, no se lanzó la segunda sesión. |
| `--permission-mode acceptEdits` permite editar en el worktree | Ejecutado (A, C) | Edita `plan.md`; no basta para el protocolo de commit. |
| Una tarea por sesión, `progress.md` versionado, contexto de la tarea anterior, juez al cierre, `done` verificado | Intentado (C) | **No verificado**: bloqueo antes de despachar T01. |
| Hallazgo corregido en 2ª ronda y avance tras PASS | Revisión documental, no ejecutado | El texto lo cubre: Step 4e (juez, paso 4; correcciones) mantiene `Base`, revisa el intervalo completo en la ronda 2 y solo `PASS` avanza. En modo desatendido cada corrección cuenta como la tarea de la sesión. |
| Bloqueo de lote persistente y aplazamiento de `clean-feature` | Revisión documental, no ejecutado | El texto lo cubre: tras dos rondas se registra `Estado: blocked` con motivo y las tareas se conservan en un hallazgo de lote. El gate de `clean-feature` (Step 2.3d y puntos 1-4) exige `approved` y `PASS`; si no, deja `pending` y conserva carpeta, issue y roadmap. |
| Llamada inválida consume ronda y no aprueba | Revisión documental, no ejecutado | El texto lo cubre: Step 4e registra `invalid`, cuenta rondas por inicios persistidos (incluido un `in_progress` interrumpido) y solo marca `approved` con `PASS`. |

## Defectos encontrados

1. **Claude no puede commitear con el protocolo de la skill (bloqueante).** `ai-toolkit/skills/implement-feature/SKILL.md`, "Commit a validated tree" (Step 2b), exige `GIT_INDEX_FILE`; el runner (`tools/unattended/aisy_unattended.py:180`) lanza con `acceptEdits` y `--permission-prompts none`, y la sesión deniega esos comandos (2 de 2 sesiones Claude), aun con `Bash(git *)` permitido en la configuración de usuario. Corrección propuesta, a decidir por el responsable: ofrecer el protocolo como un comando literal único que pueda cubrir una regla de permiso concreta y documentarla como requisito previo, o redefinir el commit desatendido sin variables de entorno. Cualquier ampliación de permisos requiere decisión explícita.
2. **Codex no puede escribir el gitdir del worktree vinculado (bloqueante).** Con `-s workspace-write` (`aisy_unattended.py:176`) falla la creación de `index.lock`, que está en `<repo>/.git/worktrees/<nombre>`. Como el runner exige un worktree vinculado, en este entorno ninguna sesión Codex puede persistir resultados. Candidato no probado: `--add-dir <git-common-dir>` (la opción existe en `codex exec --help`). Amplía la escritura a `.git`, incluidos hooks y configuración, por lo que requiere decisión explícita y verificación.
3. **El runner convierte un resultado válido en fallo si `reason` tiene caracteres fuera de la página de códigos.** Con stdout redirigido en Windows (cp1252), el `print` de `aisy_unattended.py:199` o `:202` lanza `UnicodeEncodeError`, subclase de `ValueError`, capturada en `:204`. Reproducido sin sesiones reales sustituyendo `parse_args` y `session` y devolviendo `blocked` con `reason` que contiene `→`: exit **5** y `'charmap' codec can't encode character '→'`; con `PYTHONIOENCODING=utf-8`, exit 3. Corrección propuesta: al inicio de `main`, `reconfigure(errors="replace")` en stdout y stderr, y una prueba con salida cp1252.

## No verificado

- Ejecución de cualquier tarea no `@human` desde el runner, con Claude o Codex, y por tanto el límite de una tarea por sesión.
- Creación y versionado de `progress.md`, y contexto recibido por el segundo agente tras retomar el worktree.
- Invocación del juez nativo en cualquiera de los dos runtimes, incluida la carga de `.codex/agents/judge.toml`.
- Rondas, corrección, bloqueo de lote, llamada inválida y gate de `clean-feature` (solo revisión documental). No se usó issue ficticio.
- `continue`, `done` y su comprobación en `HEAD` con sesiones reales (solo tests con procesos falsos).
- Recuperación en una sesión posterior del cambio de adopción sin commit.
- Límite temporal y terminación del árbol de procesos con un runtime real.
- Sistemas distintos de Windows.
