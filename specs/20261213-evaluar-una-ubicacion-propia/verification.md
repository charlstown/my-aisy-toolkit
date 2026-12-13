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

## PoC de herencia en Codex CLI (T02, se ejecuta en T03)

Preparado el 2026-12-13 con Codex CLI 0.175.0, Windows PowerShell 5.1 y Git 2.52.0.windows.1.

Hacen falta 4 sesiones cortas de Codex (S1 a S4) y una opcional (S5), unos 10 minutos en total. En cada sesión la persona lanza un comando, acepta las pantallas de confianza si aparecen, espera a que el modelo responda "OK", escribe `/exit` y contesta tres preguntas de sí o no. Al final ejecuta un script de comprobación y pega su salida. El script imprime un veredicto por pregunta.

Copia de seguridad de los scripts en [poc-codex-tools/](poc-codex-tools/). Si `<poc>` se pierde, cópialos a `<poc>\tools\` y ejecuta `New-PocCodex.ps1 -Force`; no los ejecutes desde la carpeta de la feature, porque montan el repositorio desechable junto a sí mismos.

### Qué responde

| Id | Pregunta | Sesión | Cómo se observa |
|---|---|---|---|
| P1 | ¿Qué `hooks.json` usa Codex en un worktree vinculado que tiene el suyo propio? | S2 | Cada fichero pasa una etiqueta distinta al hook: `main` o `wt-own` |
| P2 | ¿Conserva la aprobación de carpeta y hooks dada en el checkout principal? | S2, S4 | Las respuestas de la persona sobre las pantallas, más las entradas nuevas en `config.toml` |
| P3 | ¿Puede el hook escribir en `<git-common-dir>\aisy\` con la sesión en `workspace-write`? | Todas | El hook escribe en `aisy\poc-codex\` y lo vuelve a leer. El modo de sandbox se lee en el transcript de la sesión |
| P4 | ¿Cómo recibe el hook el cwd? | Todas | El campo `cwd` del payload, el directorio del proceso y `git rev-parse --show-toplevel` |
| P5 | Un worktree creado con `git worktree add` después de aprobar, **sin** `.codex\`, ¿registra? | S3 | Si hay eventos |
| P6 | Un worktree creado con `git worktree add` después de aprobar, **con** `.codex\` vacía, ¿registra? ¿Pide aprobar de nuevo? | S4 | Si hay eventos, más las pantallas |
| P7 | (Opcional) Un worktree creado por `codex --worktree`, ¿registra? | S5 | Si hay eventos |

### Qué predice el código de Codex 0.175.0

Son predicciones para contrastar, no evidencia. Proceden de leer el código fuente de la etiqueta `rust-v0.175.0` (fuentes al final). El PoC es lo que las confirma.

1. **En un worktree vinculado, los hooks salen del checkout principal.** Codex carga `hooks.json` desde `layer.hooks_config_folder()`. En un worktree vinculado, esa carpeta se sustituye por la `.codex` equivalente del checkout principal (`root_checkout_hooks_folder_for_dir`), y los hooks propios del worktree se descartan. El test `linked_worktree_project_layers_keep_worktree_config_but_use_root_repo_hooks` lo comprueba para `[hooks]` en `config.toml`. Para `hooks.json` se deduce de que se lee de la misma carpeta, y ningún test lo cubre.
2. **Solo hay capa de proyecto si el propio worktree tiene una carpeta `.codex`.** `discover_project_layers` salta los directorios sin `.codex`. Por tanto, un worktree nuevo sin `.codex\` no carga ningún hook de proyecto, ni siquiera los del principal. Con una `.codex\` vacía, carga los del principal.
3. **La confianza en hooks se guarda en la configuración de usuario y se indexa por la ruta del fichero.** Se escribe en `[hooks.state.'<ruta absoluta del hooks.json>:<evento>:<grupo>:<handler>'] trusted_hash = "sha256:..."`, solo en la capa de usuario (`config_rules.rs`). Como en el worktree la ruta es la del principal, la aprobación debería compartirse. La clave se compara como texto exacto, y en el worktree la ruta se deriva del fichero `.git` del worktree, que Git escribe con barras `/`. Si Codex no la normaliza, puede pedir revisar los hooks otra vez. S2 lo comprueba.
4. **La confianza en la carpeta se hereda del checkout principal.** Se guarda en `[projects.'<ruta en minúsculas>'] trust_level = "trusted"`. Para un worktree, Codex busca su propia ruta, luego la raíz del proyecto y luego la del checkout principal (`decision_for_dir`, `resolve_root_git_project_for_trust`).
5. **Los hooks corren fuera del sandbox.** `command_runner.rs` lanza `cmd.exe /C "<command>"` con el directorio de la sesión y sin envoltorio de sandbox. La pantalla de revisión dice: "Hooks can run outside the sandbox after you trust them." En Windows, el sandbox de Codex ejecuta los comandos con un token restringido (`codex sandbox --help`).
6. **El payload no informa del sandbox.** Incluye `session_id`, `transcript_path`, `cwd`, `hook_event_name`, `model` y `permission_mode`, más `turn_id` en los eventos de turno. `permission_mode` solo refleja la política de aprobación: vale `bypassPermissions` únicamente con `never`. Por eso el modo de sandbox se lee de `turn_context.sandbox_policy.type` en el transcript.
7. **`codex --worktree` no dispara `post-checkout` ni copia `.codex\` sin trackear.** Crea el worktree en `CODEX_HOME\worktrees\<xxxx>\<repo>` con `git worktree add --detach --no-checkout` seguido de `reset --hard`, así que solo contiene ficheros trackeados.

### Entorno preparado

Carpeta del PoC, en adelante `<poc>`: `poc-codex`, una carpeta temporal de la sesión de trabajo que preparó el PoC (bajo `%TEMP%`). Su ruta no sirve fuera de aquella sesión; en los comandos de abajo, sustituye `<poc>` por la carpeta donde lo montes. Si la carpeta desaparece (Temp se limpia), consulta el apartado "Si algo falla".

| Ruta | Contenido |
|---|---|
| `<poc>\main\` | Checkout principal: un commit, rama `main`. `.codex\hooks.json` con la etiqueta `main`, excluido en `.git\info\exclude` igual que hace el toolkit |
| `<poc>\wt-own\` | Worktree vinculado creado antes de aprobar (rama `poc-wt-own`), con su propio `.codex\hooks.json` con la etiqueta `wt-own`. Simula un `Enable` hecho en el worktree |
| `<poc>\wt-new-nodir\` | Lo crea S3 con `git worktree add`, después de S1. Sin `.codex\` |
| `<poc>\wt-new-dir\` | Lo crea S4 con `git worktree add`, después de S1, y añade una `.codex\` vacía |
| `<poc>\tools\` | `Probe.ps1` (el hook), `New-PocCodex.ps1` (monta el PoC), `Start-PocSession.ps1` (lanza cada sesión), `Check-PocCodex.ps1` (veredictos) y `Remove-PocCodexTrust.ps1` (limpieza) |
| `<poc>\evidence\` | `selftest.jsonl` (autoprueba). Las sesiones añaden `sessions.jsonl`, `events.jsonl` y `codex-config.before.toml` |

Cada `hooks.json` registra `SessionStart` y `UserPromptSubmit` con un único handler:

```
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<poc>\tools\Probe.ps1" -Label main
```

Lleva `"timeout": 30` y es síncrono. El toolkit usa `async: true`; aquí se usa síncrono para que salir con `/exit` no pierda eventos. El modo no afecta a qué fichero se carga ni a la confianza.

`Probe.ps1` no imprime nada y añade una línea a `evidence\events.jsonl` con estos datos:

- La etiqueta y los campos de texto del payload: `hook_event_name`, `session_id`, `cwd`, `transcript_path`, `model` y `permission_mode`. Nunca guarda el prompt.
- Los nombres de los campos del payload.
- El directorio del proceso, el toplevel de Git y el directorio común.
- El usuario, si el token está restringido, el nivel de integridad y los procesos padre.
- Los nombres de las variables `CODEX*`.
- El resultado de escribir y releer `<git-common-dir>\aisy\poc-codex\hook-writes.jsonl`, y si ese destino queda dentro de la raíz del worktree.

`Start-PocSession.ps1` lanza `codex -s workspace-write "Responde solo con la palabra OK. No ejecutes comandos ni leas ficheros."` desde la carpeta de la sesión, sin ningún flag que salte aprobaciones, confianza o sandbox. Luego guarda las respuestas de la persona.

### Lo que Codex escribirá fuera del PoC, y cómo quitarlo

- Al elegir "Trust and continue" y "Trust all and continue" en S1, Codex escribe en `%USERPROFILE%\.codex\config.toml` (o `$env:CODEX_HOME\config.toml`) estas entradas:
  - `[projects.'<poc en minúsculas>\main'] trust_level = "trusted"`
  - `[hooks.state.'<poc>\main\.codex\hooks.json:session_start:0:0']`
  - `[hooks.state.'<poc>\main\.codex\hooks.json:user_prompt_submit:0:0']`

  Cada entrada de `hooks.state` lleva su `trusted_hash`. Si Codex pide confianza en otra sesión y se acepta, añade más entradas del mismo tipo con otra ruta.
- Cada sesión queda en `%USERPROFILE%\.codex\sessions\` y en el historial, como cualquier sesión de Codex.
- Solo S5: Codex crea un worktree en `%USERPROFILE%\.codex\worktrees\`.
- Antes de S1, `Start-PocSession.ps1` copia `config.toml` a `<poc>\evidence\codex-config.before.toml`. En la carpeta de Codex solo lee.
- Si tienes hooks de usuario (`CODEX_HOME\hooks.json`), también se ejecutan en estas sesiones. El PoC los ignora.

Para deshacerlo, al terminar:

1. `Check-PocCodex.ps1` muestra exactamente qué entradas del PoC añadió Codex a `config.toml`. Del resto de cambios solo da el número, sin mostrarlos.
2. `powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Remove-PocCodexTrust.ps1` muestra qué quitaría y no cambia nada. Para aplicarlo, repite el comando con `-Apply`. Solo quita bloques cuya cabecera nombra una ruta del PoC y que contienen únicamente `trust_level`, `trusted_hash`, `trusted_content_hash` o `enabled`. Antes guarda una copia en `<poc>\evidence\codex-config.before-cleanup.toml`. A mano es lo mismo: borrar esos bloques de `config.toml`.
3. Si hiciste S5: `git -C "<poc>\main" worktree remove --force "<ruta que imprime Check-PocCodex.ps1>"`.
4. `Remove-Item -LiteralPath "<poc>" -Recurse -Force`.
5. Opcional: `codex delete <id>` para cada sesión del PoC. `Check-PocCodex.ps1` imprime los ids.

### Pasos (T03)

**0. Preparar la consola.** Abre una ventana nueva de Windows PowerShell, no dentro de otro agente, y pega:

```powershell
Set-Location "<poc>"
git -C main worktree list
```

Observa que aparecen dos líneas: `...\poc-codex\main [main]` y `...\poc-codex\wt-own [poc-wt-own]`.

Las sesiones van en orden. El script no deja empezar S2 a S5 sin S1. En cada una, el script muestra las instrucciones y lo esperado, y espera Intro antes de abrir Codex. Al cerrar Codex, contesta con `s` o `n`:

1. ¿Apareció "Trust this folder?"?
2. ¿Apareció "Hooks need review"?
3. ¿Respondió el modelo?

Después puedes añadir una nota opcional; anota en ella cualquier otra pantalla o aviso que hayas visto.

**S1 · Checkout principal: aprobar**

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Start-PocSession.ps1 -Session S1
```

- "Trust this folder?": elige **Trust and continue**, la primera opción.
- "Hooks need review", con el texto "2 hooks are new or changed": elige **Trust all and continue**.
- Si aparece otra pantalla, por ejemplo del sandbox de Windows o de un modelo nuevo, elige la opción que no cambie nada y anótala.
- Espera "OK", escribe `/exit` y pulsa Intro.
- **Qué observar:** las dos pantallas deberían aparecer. Si "Hooks need review" muestra un número distinto de 2, anótalo.

**S2 · Worktree vinculado previo con su propio `hooks.json`**

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Start-PocSession.ps1 -Session S2
```

- **Qué observar:** según el código no aparece ninguna pantalla, y los eventos llevan la etiqueta `main` con el cwd `...\wt-own`.
- Si aparece "Trust this folder?" o "Hooks need review", acéptala como en S1 y contesta `s`. Es justo el dato que se busca: la aprobación no se conservó.

**S3 · Worktree nuevo sin `.codex\`** (el script lo crea ahora con `git worktree add`)

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Start-PocSession.ps1 -Session S3
```

- **Qué observar:** según el código no aparece ninguna pantalla y **no** hay eventos, aunque el modelo responda. Si aparece una pantalla, acéptala y anótala.

**S4 · Worktree nuevo con `.codex\` vacía** (el script lo crea ahora y añade la carpeta)

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Start-PocSession.ps1 -Session S4
```

- **Qué observar:** según el código no aparece ninguna pantalla y hay eventos con la etiqueta `main` y el cwd `...\wt-new-dir`.

**S5 · Opcional: worktree gestionado por Codex.** Crea un worktree en `%USERPROFILE%\.codex\worktrees\`, que luego hay que borrar.

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Start-PocSession.ps1 -Session S5
```

- **Qué observar:** según el código no aparece ninguna pantalla y **no** hay eventos. El script detecta y anota la ruta del worktree creado.

**Comprobación**

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\Check-PocCodex.ps1
```

Pega la salida completa en el apartado "Resultado". El script no escribe nada. Lee `evidence\`, los transcripts de `CODEX_HOME\sessions\` de la ventana de tiempo del PoC (solo `session_meta` y `sandbox_policy`) y `config.toml`, del que solo muestra las entradas del PoC.

Luego haz la limpieza descrita en el apartado anterior.

### Resumen de lo esperado por sesión

| Sesión | Carpeta | `.codex\` | Pantallas esperadas | Eventos esperados | Contradice la predicción si... |
|---|---|---|---|---|---|
| S1 | `main` | Con `hooks.json` (`main`) | Confianza y revisión de 2 hooks | `main` | No hay eventos tras aprobar. Repite S1 una vez antes de concluir |
| S2 | `wt-own` | Con `hooks.json` propio (`wt-own`) | Ninguna | `main` | Etiqueta `wt-own` o ambas, o pide revisar hooks |
| S3 | `wt-new-nodir` | No existe | Ninguna | Ninguno | Hay eventos |
| S4 | `wt-new-dir` | Vacía | Ninguna | `main` | No hay eventos, o pide aprobar |
| S5 | `.codex\worktrees\...` | No existe | Ninguna | Ninguno | Hay eventos |

En todas las sesiones con eventos, según el código, se espera lo siguiente: `escritura ... OK`, `token restringido: False`, `sandbox de la sesion: workspace-write`, y que `payload.cwd`, el directorio del proceso y el toplevel de Git sean la carpeta de la sesión. En S2 y S4 el destino de la escritura queda fuera de la raíz del worktree.

### Si algo falla

- **S1 sin eventos tras aprobar:** repite S1. La confianza ya está guardada y los hooks deberían correr desde el inicio. `Check-PocCodex.ps1` usa la última ejecución de cada sesión.
- **Codex pide iniciar sesión o falla al arrancar:** eso no forma parte del PoC. Anótalo y repite la sesión.
- **Repetir una sesión:** basta con volver a lanzarla. S3 y S4 reutilizan su worktree si ya existe.
- **Recrear el PoC desde cero:** `powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\New-PocCodex.ps1 -Force`. Borra los worktrees del repo del PoC, `main\` y `evidence\`, y no toca `config.toml`, así que ejecuta antes `Remove-PocCodexTrust.ps1 -Apply` si quieres empezar sin la confianza guardada. Si la carpeta `<poc>` desapareció entera, cópialos desde [poc-codex-tools/](poc-codex-tools/) a `<poc>\tools\`.

### Verificado sin sesión interactiva (T02)

- **Montaje del PoC y autoprueba.** Comando: `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools\New-PocCodex.ps1 -Force`. Resultado: `SELF-TEST: OK`. La autoprueba ejecuta cada comando de `hooks.json` como lo hace Codex en Windows: `cmd.exe /C "<command>"`, el payload JSON por stdin y el cwd en el working tree. Los dos casos salieron bien:

  | Caso | Salida | Etiqueta | Escritura en `.git\aisy\poc-codex` | Destino dentro de la raíz | Token restringido |
  |---|---|---|---|---|---|
  | `main` | Código 0, sin stdout | `main` | OK | Sí | No |
  | `wt-own` | Código 0, sin stdout | `wt-own` | OK | No (el directorio común es el de `main`) | No |

  Después la autoprueba borra lo que escribió en `.git\aisy\`. `git status` queda limpio en los dos working trees, porque `.codex/hooks.json` está excluido. `git worktree list` muestra `main` y `wt-own`.
- **Ciclo completo sintético, en una copia desechable que ya se ha borrado.** Se simuló lo que predice el código: el comando de `main` ejecutado con el cwd del worktree. Se usó un `CODEX_HOME` falso con transcripts y `config.toml`, y un `codex` falso en PATH, protegido para abortar si `codex` no resolvía al falso. Resultados:
  - `Check-PocCodex.ps1` dio los veredictos esperados en P1 a P6 y también en las ramas negativas (etiqueta `wt-own`, revisión pedida de nuevo, S4 sin eventos).
  - El prompt nunca llegó a la evidencia.
  - `Remove-PocCodexTrust.ps1` quitó solo los 3 bloques del PoC, conservó el cambio no relacionado y no tocó un bloque del PoC con una clave inesperada.
  - `Start-PocSession.ps1` lanzó Codex en la carpeta correcta y con los argumentos correctos, creó `wt-new-nodir` sin `.codex\` y `wt-new-dir` con ella, y guardó las respuestas.
- **Incidencia durante la prueba sintética.** Un primer intento sin la protección ejecutó cuatro veces el `codex.exe` real en lugar del falso. Corrió con un `CODEX_HOME` vacío y temporal y sin terminal, y salió con código 1 sin llegar a abrir sesión. Se comprobó que no cambió nada en `%USERPROFILE%\.codex`: `config.toml` sigue con la fecha del 2026-12-10, y no hay ficheros nuevos ni sesiones nuevas. No se aceptó ninguna confianza ni se usó ningún flag de bypass.
- **Integridad.** Los 5 scripts se pasaron por el parser de PowerShell 5.1 sin errores. Son solo ASCII, porque PowerShell 5.1 lee los `.ps1` sin BOM con la página de códigos ANSI. Sus SHA-256:

  | Fichero | SHA-256 |
  |---|---|
  | `Check-PocCodex.ps1` | `c5dc491da76eaecc210cda7eb6346e078e0f6ba69da74012d20cf4663074bf33` |
  | `New-PocCodex.ps1` | `101d80ccacf625409d6df3ada656692459cc8df3976d0f33e016440928d181a4` |
  | `Probe.ps1` | `a903f1d30174fea58c2b3519b436e1ee3a3483026189353ce26bce710436aaea` |
  | `Remove-PocCodexTrust.ps1` | `903e8cd1303d7a901f295b72590fc35d173976e57ad3451627ddb8cc009819ec` |
  | `Start-PocSession.ps1` | `fa19e1a6ecd650f3dacdc649e855610845ef906b311ce401065dd58a836b89ad` |
- **Sin verificar, porque necesita sesiones reales:** todo lo de "Qué predice el código".

### Resultado (T03)

Fecha: 2026-12-13. Codex CLI 0.175.0. La persona propietaria del repo ejecutó S1 a S4 y respondió las preguntas de cada sesión (S5 no se ejecutó). `Check-PocCodex.ps1` se ejecutó después sobre esa evidencia (4 sesiones, 6 eventos, autoprueba OK).

| Sesión | Carpeta | Pantallas | Eventos | Escritura en `<git-common-dir>\aisy\` |
|---|---|---|---|---|
| S1 | `main` | Confianza y revisión de hooks | `main` | OK |
| S2 | `wt-own`, con `hooks.json` propio | Ninguna | `main` | OK (destino fuera de la raíz del worktree) |
| S3 | `wt-new-nodir`, sin `.codex\` | Ninguna | Ninguno | No aplica |
| S4 | `wt-new-dir`, con `.codex\` vacía | Ninguna | `main` | OK (destino fuera de la raíz del worktree) |

| Id | Veredicto |
|---|---|
| P1 | En un worktree vinculado se usa el `hooks.json` del checkout principal; el propio del worktree se ignora |
| P2 | La aprobación se conserva: no pidió nada en S2 ni en S4 |
| P3 | El hook escribe en `<git-common-dir>\aisy\` con sandbox `workspace-write`, también desde un worktree vinculado; token no restringido |
| P4 | `payload.cwd`, el directorio del proceso y el toplevel de Git son la carpeta de la sesión |
| P5 | Un worktree nuevo sin `.codex\` no registra, y no pide aprobación |
| P6 | Un worktree nuevo con `.codex\` vacía registra desde la primera sesión, sin pedir aprobación |
| P7 | No probado |

En `config.toml`, Codex añadió solo la confianza de la carpeta `main` y la de los dos hooks, todas con rutas del PoC.

### Riesgos y límites del PoC

- **Hooks síncronos.** El toolkit registra hooks asíncronos. Esto no cambia qué fichero se carga ni la confianza, pero el comportamiento al cerrar la sesión no se prueba aquí.
- **Repo bajo `%TEMP%`.** No influye en los hooks, que corren fuera del sandbox. Sí influiría en una prueba de comandos del agente en sandbox, que este PoC no hace.
- **Ortografía de las rutas.** La confianza en hooks se busca por texto exacto. El PoC usa siempre la misma ortografía, así que no cubre rutas escritas con otra capitalización, letras de unidad en minúscula, rutas cortas 8.3 ni repos movidos.
- **Solo desde la raíz.** Las sesiones arrancan en la raíz del worktree. Arrancar en un subdirectorio no se prueba, aunque según el código debería funcionar igual.
- **Demonio compartido.** Si hay un servidor de Codex en segundo plano, las sesiones pasan por él. Si los resultados parecen incoherentes, repite la sesión a mano añadiendo `--no-daemon`.
- **Dependencia de la versión.** Lo predicho depende de 0.175.0. La sustitución de hooks en worktrees es reciente y puede cambiar.
- **P2 depende de lo que contesta la persona.** El script lo contrasta con las entradas nuevas de `config.toml`, pero si la persona declina una pantalla, Codex no registra nada.
- **Los scripts se ejecutan desde `<poc>\tools\`.** Era una carpeta temporal de aquella sesión, que puede haberse limpiado. La copia de seguridad está en [poc-codex-tools/](poc-codex-tools/).

### Implicaciones para T04, si se confirma lo previsto

- En Codex, los hooks son en la práctica por clon: un worktree vinculado usa el `hooks.json` del principal y la aprobación ya dada. El `.codex\hooks.json` que `Enable` escribe hoy en un worktree vinculado se ignora. Por eso, en Codex, `Disable` en un worktree no detendría la captura, y la desactivación por worktree (FR-010) tiene que ser una marca que lea el escritor (T06), no la retirada de hooks.
- La herencia en Codex (FR-005, FR-006) se reduce a garantizar que el worktree nuevo tenga una carpeta `.codex\`. Hay dos vías:
  - **Crearla al crear el worktree**, por ejemplo con un `post-checkout` de Git, candidato compartido con Claude Code. No cubre `--no-checkout` ni `codex --worktree`.
  - **Que el repositorio trackee algo dentro de `.codex\`.** Esto toca ficheros del equipo, así que no es válido como paso del toolkit.

### Fuentes

Código de Codex en la etiqueta `rust-v0.175.0`, consultado el 2026-12-13:

- `codex-rs/hooks/src/engine/discovery.rs`: carga de `hooks.json` y clave de confianza. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/hooks/src/engine/discovery.rs
- `codex-rs/config/src/loader/mod.rs`: capas de proyecto, `root_checkout_hooks_folder_for_dir` y confianza por carpeta. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/config/src/loader/mod.rs
- `codex-rs/config/src/loader/worktree_hooks_tests.rs`: tests de hooks en worktrees. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/config/src/loader/worktree_hooks_tests.rs
- `codex-rs/hooks/src/config_rules.rs` y `codex-rs/hooks/src/lib.rs`: estado de confianza en la capa de usuario y `hook_key`. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/hooks/src/config_rules.rs
- `codex-rs/hooks/src/engine/command_runner.rs`: ejecución con `cmd.exe /C`, el cwd y el entorno. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/hooks/src/engine/command_runner.rs
- `codex-rs/core/src/hook_runtime.rs`: payload y `hook_permission_mode`. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/core/src/hook_runtime.rs
- `codex-rs/git-utils/src/trust.rs`: raíz del checkout principal para la confianza. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/git-utils/src/trust.rs
- `codex-rs/tui/src/startup_hooks_review.rs` y `codex-rs/tui/src/onboarding/trust_directory.rs`: textos de las pantallas. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/tui/src/startup_hooks_review.rs
- `codex-rs/worktree/src/lib.rs` y `codex-rs/worktree/src/settings.rs`: `codex --worktree`. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/worktree/src/lib.rs
- `codex-rs/protocol/src/protocol.rs`: `TurnContextItem` del transcript. https://github.com/openai/codex/blob/rust-v0.175.0/codex-rs/protocol/src/protocol.rs
- Documentación de hooks: https://learn.chatgpt.com/docs/hooks

## Comprobaciones de observabilidad (T13)

Fecha: 2026-12-13. Se ejecutó el script completo sobre el commit `a097b45`, desde la raíz de este worktree y sin cambios pendientes.

Comando, con Windows PowerShell 5.1.26100.10248:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1
```

Resultado: exit 0 en 84 s. **40 comprobaciones, 40 PASS, 0 FAIL, 0 SKIP.** Última línea de la salida:

```text
OK: 40 observability checks passed against ai-toolkit/observability/.
```

- Git 2.52.0.windows.1.
- Ruta de herencia probada: **fichero de hook** (`Git 2.52: inheritance is tested through the hook file route.`).
- El script sustituye la configuración global de Git por un fichero inexistente y desactiva la de sistema (`GIT_CONFIG_GLOBAL` y `GIT_CONFIG_NOSYSTEM`), y trabaja en repositorios temporales que borra al terminar.

### Límites

- **La ruta de Git 2.54 o posterior (hook definido en la configuración del clon) no se ha ejercitado.** Las comprobaciones que dependen de la versión solo verificaron la rama de Git anterior a 2.54.
- **No se abrió ninguna sesión real de Claude Code ni de Codex CLI.** Los eventos son sintéticos, enviados por stdin a `Observe.ps1`. La invocación de los hooks por cada runtime y la herencia en sesiones reales quedan para T14.

## Herencia en sesiones reales (T14)

Prueba hecha por la persona el 2026-12-13 en un repositorio desechable temporal, con Git 2.52.0 en Windows (gancho en fichero) y Claude Code 2.1.346.

1. `Enable -Runtime both` en el checkout principal (preparado por el agente) y una sesión de cada runtime en él para aceptar la confianza y los hooks: ambas registraron.
2. `git worktree add ..\wt`, sin ejecutar `Enable`: imprimió `aisy observability: capture set up for this worktree (claude, codex)`.
3. Una sesión de Claude Code y otra de Codex CLI en el worktree, con un prompt cada una.

Resultado, descartando las sesiones del checkout principal:

```
claude settings en wt: True
carpeta .codex en wt:  True
claude : 4 registros, 1 prompts despues de crear el worktree
codex : 4 registros, 1 prompts despues de crear el worktree
```

Límites: no se anotó si Codex volvió a pedir la aprobación de los hooks en el worktree; tampoco se anotó si Claude Code mostró su aviso de confianza en el worktree nuevo; no se ha probado el gancho vía configuración de Git 2.54 o posterior.

## Revisión final (T15)

El agente `judge` contrastó la entrega con requirements.md y design.md. Primera pasada (3a6e00c): `CHANGES_REQUESTED`, con un bloqueante (textos que daban la herencia por no probada tras T14), corregido en b891839. Segunda pasada (6fe1f1a): `VERDICT: PASS`.
