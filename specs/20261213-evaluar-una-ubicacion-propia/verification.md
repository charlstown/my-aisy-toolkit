# Verificación · Ubicación propia para la observabilidad local y herencia en worktrees

## PoC de herencia en Claude Code (T01)

Fecha: 2026-12-13. Todo se ejecutó en un repositorio desechable, que se borró al terminar junto con sus worktrees.

### Entorno y método

- Windows 11 Home 10.0.26300, Git 2.52.0.windows.1, Claude Code 2.1.346, Windows PowerShell 5.1.26100.10248.
- `<poc>` es el repositorio desechable: rama `main` con un commit. `<toolkit>` es la raíz de este worktree. No hay `core.hooksPath` ni `init.templateDir` globales.
- Captura activada con el instalador actual, desde `<poc>`:
  `powershell -NoProfile -ExecutionPolicy Bypass -File <toolkit>/ai-toolkit/observability/Set-Observability.ps1 -Action Enable -Runtime claude`
  Resultado: `claude: enabled (.claude/settings.local.json updated, hook command checked)`, exit 0.
- Cada sesión es real y no interactiva, siempre con los mismos argumentos:
  `claude -p --setting-sources project,local --no-session-persistence --tools "" --model haiku --session-id <uuid> --debug-file <log> "Reply with the single word ok"`
  - `--setting-sources project,local` deja fuera los hooks del usuario (`~/.claude/settings.json`), de modo que solo actúan los del proyecto.
  - Se considera que la sesión **hereda** si su `session_id` aparece en `<poc>/.git/aisy/observability/logs/*.jsonl`. Como los hooks son asíncronos, se espera hasta 30 s.
  - Qué ficheros de ajustes leyó cada sesión se toma de la línea `Watching for changes in setting files` del log de depuración.
- Hook de Git del PoC, en `<poc>/.git/hooks/post-checkout`, en "modo reparar": actúa en cualquier checkout de rama si el worktree no tiene ya los hooks del toolkit. Para el PoC se copió `Set-Observability.ps1` a `.git/aisy/observability/`. Versión sin las líneas de traza:

  ```sh
  #!/bin/sh
  [ "$3" = "1" ] || exit 0
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
  dir="$common/aisy/observability"
  [ -f "$dir/Observe.ps1" ] && [ -f "$dir/config.local.json" ] || exit 0
  grep -q '"enabled": *true' "$dir/config.local.json" || exit 0
  top=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
  [ -f "$top/.claude/settings.local.json" ] && grep -q 'aisy/observability/Observe.ps1' "$top/.claude/settings.local.json" && exit 0
  ( cd "$top" && powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/Set-Observability.ps1" -Action Enable -Runtime claude )
  exit 0
  ```

### Resultados por caso

| Caso | Comando | Resultado | ¿Hereda? |
|---|---|---|---|
| C0 · Control en el checkout principal | `claude -p …` en `<poc>` | Registra `SessionStart` y `UserPromptSubmit` | Sí (control) |
| C1 · `git worktree add` sin hook de Git, worktree hermano | `git worktree add -q -b wt-sib ../wt-sibling` y `claude -p …` en él | El worktree nace sin `.claude/`. Claude Code solo lee `wt-sibling\.claude\settings.json` y `settings.local.json`. Ningún registro en 30 s | **No** |
| C2 · Lo mismo, con el worktree anidado en `.worktrees/` (la disposición del toolkit) | `git worktree add -q -b wt-nest .worktrees/nested` y `claude -p …` | Solo lee `.worktrees\nested\.claude\…`. Ningún registro | **No** |
| C3 · Hook `post-checkout`, worktree hermano | `git worktree add -q -b wt-pc ../wt-pc`: exit 0, 1878 ms | El hook recibe `[0000…0] [df3fcc2…] [1]`. Su directorio es el worktree nuevo, sin `GIT_DIR` ni `GIT_WORK_TREE`. `Enable` sale con 0 y crea `.claude/settings.local.json`, ignorado (`!! .claude/`). La sesión registra `SessionStart` y `UserPromptSubmit` | **Sí** |
| C4 · Hook `post-checkout`, forma de la skill `implement-feature` | `git -C <poc> worktree add -b wt-skill "<poc>/.worktrees/skill" HEAD`: exit 0, 2002 ms | Igual que C3, y la sesión registra | **Sí** |
| C5 · `--no-checkout` | `git worktree add -q --no-checkout -b wt-nc ../wt-nc` | El hook no se ejecuta y no hay `.claude/`, así que no se captura (por C1 y C2). `git reset --hard` tampoco dispara el hook. Un `git checkout wt-nc` posterior sí, pero con `[df3fcc2…] [df3fcc2…] [1]`, no con la ref nula, y con `GIT_DIR=<poc>/.git/worktrees/wt-nc`. El modo reparar instala entonces los hooks; un hook que solo reaccione a la ref nula no lo haría | **No** al crear. Sí tras un checkout de rama posterior, solo en modo reparar |
| C6a · `core.hooksPath` local relativo (`.githooks`), hook solo en `.git/hooks` | `git config core.hooksPath .githooks` y `git worktree add -q -b wt-hp ../wt-hp` | El hook no se ejecuta y no hay `.claude/` | **No** |
| C6b · Lo mismo, con el hook copiado sin trackear en `<poc>/.githooks/` | `git worktree add -q -b wt-hp2 ../wt-hp2` desde `<poc>` | Se ejecuta e instala. La ruta relativa se resuelve contra el worktree que lanza `git worktree add`, pero el hook corre en el nuevo | Sí, escribiendo en el directorio de hooks del usuario |
| C6c · `core.hooksPath` absoluto a `<poc>/.githooks` | `git worktree add -q -b wt-hp3 ../wt-hp3` | Se ejecuta e instala | Sí, con el mismo reparo que C6b |
| C6d · Como C6b, pero lanzado desde un worktree vinculado sin `.githooks` | `git -C ../wt-pc worktree add -q -b wt-hp4 ../wt-hp4` | El hook no se ejecuta | **No** |
| C7a · `post-checkout` ajeno que termina en `exit 0`, con el bloque del toolkit añadido al final | `git worktree add -q -b wt-fa ../wt-fa` | El hook del usuario se ejecuta y el bloque añadido nunca | **No** |
| C7b · Envoltorio: el hook del usuario pasa a `.git/aisy/observability/post-checkout.user` y el del toolkit a `post-checkout.aisy`. `.git/hooks/post-checkout` ejecuta primero el del usuario, después el del toolkit, y devuelve el código del usuario | `git worktree add -q -b wt-fb ../wt-fb` | Se ejecutan los dos, en ese orden. Exit 0 y hooks instalados | Sí, moviendo el fichero del usuario |
| C7c · Lo mismo, con un hook del usuario que sale con 3 | `git worktree add -q -b wt-fc ../wt-fc` | `git worktree add` sale con **3**, pero el worktree queda creado, listado y con sus ficheros. Los hooks se instalan y el código del usuario se conserva | Sí |
| C8 · Worktree propio de Claude Code (`--worktree`) | `claude -p … -w poc-cc`, lanzado en `<poc>` | Git no ejecuta `post-checkout` (traza vacía). Claude Code crea `.claude/worktrees/poc-cc` (rama `worktree-poc-cc`, queda bloqueado por ser `-p`). El log muestra `Copied settings.local.json to worktree`: una copia idéntica, byte a byte y con la misma fecha, del `settings.local.json` del checkout donde arranca. No hay `.worktreeinclude`. La sesión lee el fichero de su worktree y registra | **Sí**, por la copia que hace Claude Code, no por Git |
| C9 · `EnterWorktree` dentro de una sesión | `claude -p --tools EnterWorktree --permission-prompts none … "Call the EnterWorktree tool exactly once with name poc-ew…"` en `<poc>` | Crea `.claude/worktrees/poc-ew` y copia `settings.local.json` igual que C8, sin `post-checkout`. Registra `PostToolUse` con `tool: EnterWorktree` después de entrar | **Sí** |
| C10 · Lateral: sesión en un subdirectorio del checkout principal | `claude -p …` en `<poc>/src` | Lee `<poc>\src\.claude\settings*.json` y no registra nada. El log lo explica: `localSettings: not canonicalizing the consent store to <poc> — this platform has no uid semantics to verify directory ownership with, so the store stays at the session cwd (canonicalization is POSIX-only)` | **No**. Es una limitación de hoy, no solo de los worktrees |
| C11 · Alternativa: hook de usuario, simulado con `--settings` (solo para esa sesión), que llama a un despachador | `claude -p … --settings <fichero>` en `wt-hp` (sin `.claude/`) | El despachador, un `.ps1` con `${CLAUDE_PROJECT_DIR}` como argumento, sube hasta `.git` y lee `gitdir:` y `commondir` sin lanzar Git. Encuentra `<common-dir>/aisy/observability/Observe.ps1` y lo ejecuta en el mismo proceso. Registra `SessionStart` y `UserPromptSubmit` | **Sí** |

### ¿Hereda un worktree sin fichero de hooks los del checkout principal?

- **`git worktree add` y la CLI en Windows: no** (C1 y C2). La documentación de Claude Code dice que en un worktree se usa el `settings.local.json` de la raíz del checkout principal, pero lo excluye explícitamente en Windows ([settings](https://code.claude.com/docs/en/settings), sección "Where Claude Code keeps the local file in a git repository"). El log de C10 confirma que esa canonicalización solo existe en POSIX. En macOS y Linux sí habría herencia gratuita según la documentación; no se ha verificado y queda fuera del soporte actual.
- **Worktrees propios de Claude Code (`--worktree` y `EnterWorktree`): sí** (C8 y C9). No es una lectura compartida sino una copia del fichero en el momento de crear el worktree. Los cambios posteriores del principal no llegan a la copia, y la copia arrastra todo el fichero, permisos incluidos.
- **App de escritorio:** según la documentación de [worktrees](https://code.claude.com/docs/en/worktrees) ("What worktrees share with the main checkout"), sus sesiones en worktrees leen ajustes y hooks de la raíz del checkout principal. No verificado.

**Relación con la desactivación por worktree:**

- **Exclusión quitando hooks del fichero.** Claude Code copia el `settings.local.json` del checkout donde arranca la sesión. Si la exclusión de un worktree se implementa quitando sus hooks de ese fichero, los worktrees de Claude Code creados desde él nacen también excluidos. Así no se cumple FR-010: la exclusión dejaría de ser solo de ese worktree.
- **Exclusión con una marca por worktree.** Hay que implementarla como una marca fuera de `settings.local.json`, que el escritor comprueba. Ubicación de la marca:
  - `git rev-parse --path-format=absolute --git-path aisy/observability-off` da `<poc>/.git/aisy/observability-off` en el principal, `<poc>/.git/worktrees/wt-pc/aisy/observability-off` en un vinculado y `<poc>/.git/worktrees/poc-cc/aisy/observability-off` en uno de Claude Code.
  - La copia de Claude Code no se lleva la marca, y `git worktree remove` la borra junto con el directorio administrativo del worktree.
  - En el principal, la marca cae en `.git/aisy/`, junto a `observability/`, así que su nombre no debe chocar con lo que ya hay ahí.
- **Hook en modo reparar.** Volvería a instalar los hooks en un worktree al que se le quitaron, así que también tiene que respetar la marca.
- **macOS y Linux.** Si algún día se soportan, la lectura compartida haría que el fichero fuera uno solo para todos los worktrees. Tampoco ahí funcionaría excluir editándolo: de nuevo, marca.

### Coste del hook de Git

Medido en esta máquina, en un worktree que ya tiene los hooks, con 10 cambios de rama por variante:

| Variante | Media por `git switch` |
|---|---|
| Sin `post-checkout` | 92 ms |
| Solo filtro de ref nula: `[ "$1" = 0000… ] \|\| exit 0` | 130 ms |
| Modo reparar con una lectura (`cat`) del fichero de hooks | 191 ms |
| Hook del PoC completo (traza, dos `git rev-parse`, dos `grep`) | 546 ms |

Al crear un worktree, la instalación con `Enable` añade unos 2 s a `git worktree add`, porque `Test-HookCommand` lanza PowerShell dos veces.

### Conclusiones para el diseño (T04)

1. **Mecanismo para `git worktree add`.** Un hook `post-checkout` de Git hace que el worktree capture desde la primera sesión sin pasos manuales, tanto con `git worktree add` directo como con la forma de la skill (C3 y C4). Los worktrees de Claude Code (`--worktree` y `EnterWorktree`) no lo necesitan: Claude Code ya copia `settings.local.json` (C8 y C9), y Git no ejecuta el hook al crearlos.
2. **Casos que el hook no cubre por sí solo:**
   - `--no-checkout` (C5): solo se cubre si hay después un checkout de rama y el hook usa modo reparar.
   - `core.hooksPath` (C6): habría que escribir en el directorio de hooks del usuario y, si la ruta es relativa, depende de desde qué worktree se lance.
   - Un `post-checkout` ajeno (C7): añadir al final no es fiable. Encadenar con un envoltorio funciona, pero mueve el fichero del usuario, lo que choca con FR-009.

   Son los casos para la decisión de T05.
3. **Hook de nivel usuario (C11).** Es el único mecanismo probado que cubre todos los casos, incluidos el subdirectorio (C10), `--no-checkout` y `core.hooksPath`. A cambio:
   - Escribe en `~/.claude/settings.json`, configuración que afecta a todos los repositorios.
   - Se ejecuta en todas las sesiones de la máquina.
   - Duplica los registros donde también haya hooks de proyecto.

   Es una decisión de alcance para T04 y T05, no un detalle de implementación.
4. **El paso del toolkit debe salir siempre con 0.** El código de salida de `post-checkout` pasa a ser el de `git worktree add` (C7c), y `implement-feature` detiene el plan si `git worktree add` falla.
5. **El hook no debe depender de `GIT_DIR`.** Con `git worktree add` no viene definido (C3), y con `git -C <wt> checkout` apunta al directorio administrativo del worktree (C5). Basta con que se ejecute en la raíz del worktree.
6. **Comprobar la marca sin Git es viable.** El escritor puede comprobarla en cada evento sin lanzar Git: C11 resolvió el directorio común leyendo `.git` y `commondir`.
7. **Filtro barato en checkouts normales.** El hook debe filtrar antes de lanzar nada caro: el filtro de ref nula cuesta unos 40 ms por checkout, y el modo reparar con una sola lectura unos 100 ms.

### Sin verificar

- **Sesiones interactivas y confianza del espacio de trabajo.** `claude -p` se salta el diálogo de confianza, según `claude --help`. En una sesión interactiva en un worktree nuevo, Claude Code puede pedir confianza, y hasta aceptarla no se ejecuta nada, hooks incluidos. Paso manual (cubierto por T14):
  1. Con la captura activada, `git worktree add ../wt-x` y luego `cd ../wt-x` y `claude`.
  2. Anotar si aparece el diálogo de confianza y aceptarlo.
  3. Enviar un prompt.
  4. Comprobar que aparece un registro nuevo en `$(git rev-parse --path-format=absolute --git-common-dir)/aisy/observability/logs/`.
  5. Repetir con un worktree anidado en `.worktrees/`.
- **Eventos al final de las sesiones `-p`.** Claude Code pasa el hook asíncrono de `Stop` a segundo plano, pero no llegó a registrarse en ninguna sesión `-p`. No afecta a las conclusiones, porque `SessionStart` llega antes.
- **Worktrees de subagentes (`isolation: worktree`).** No probados. Inferencia: los hooks son los de la sesión padre, y la creación de worktrees de Claude Code copió `settings.local.json` en los dos caminos observados.
- **Otros entornos.** No se han probado la app de escritorio, la extensión de VS Code, husky o lefthook más allá de `core.hooksPath`, ni macOS o Linux.
- **Hooks de Git definidos en configuración.** Git 2.52 no los tiene (`git hook -h` solo ofrece `run`), así que no se probaron.
- **Política de ejecución.** El hook del PoC lanzó `Set-Observability.ps1` con `-ExecutionPolicy Bypass`; los hooks del toolkit usan `RemoteSigned`. Queda para el diseño.

### Efectos fuera del repositorio desechable

Claude Code creó `%USERPROFILE%\.claude\projects\<ruta del PoC>\memory` (vacía) y entradas en `%USERPROFILE%\.claude.json` para las rutas del PoC. No se han borrado porque son configuración del usuario; pueden eliminarse con `claude purge <ruta>`. `--no-session-persistence` evitó guardar transcripciones. No se escribió configuración global de Git ni de Claude Code.
