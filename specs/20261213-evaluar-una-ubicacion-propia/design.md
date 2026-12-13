# Diseño · Herencia en worktrees, alcances y `Status`

Plan: `20261213-evaluar-una-ubicacion-propia` · Tarea T04 · Evidencia: [verification.md](verification.md) (T01 y T03) y las [comprobaciones de T04](#11-comprobaciones-hechas-en-t04).

## Resumen

- **La ubicación no cambia.** Escritor, configuración y registros siguen en `<git-common-dir>/aisy/observability/`. No hay migración.
- **Herencia.** Un gancho de Git `post-checkout` se ejecuta al crear un worktree y llama a una acción interna nueva, `Repair`. `Repair` escribe en el worktree nuevo los mismos ficheros de hooks que escribe `Enable`, y con eso los dos runtimes registran desde la primera sesión:
  - Claude Code lee `.claude/settings.local.json` del worktree.
  - Codex encuentra una carpeta `.codex/` y usa los hooks del checkout principal, con la aprobación que ya se dio allí (T03: P1, P2 y P6).
- **Dónde se registra el gancho.** Con Git 2.54 o posterior, en la configuración local del repositorio (`hook.aisy-observability`), sin tocar `.git/hooks` ni `core.hooksPath`. Con un Git anterior, como fichero `.git/hooks/post-checkout`, y solo si está libre.
- **Alcances.** `Enable`, `Disable` y `Remove` actúan en todo el clon. `Disable -Worktree` deja una marca en el directorio Git de ese worktree, que el escritor respeta. `Enable` borra todas las marcas.
- **`Status`** muestra rutas absolutas y el estado de la captura, del clon y del worktree actual, sin escribir nada.
- **Lo que no queda cubierto** sin un paso manual está en la sección siguiente. Cada caso trae sus opciones y una recomendación.

## Decisiones que necesitas tomar

Sin ninguna decisión, ya quedan cubiertos `git worktree add` desde la terminal y desde la skill `implement-feature`, en los dos runtimes: con Git 2.54 o posterior siempre, y con un Git anterior cuando no hay conflicto de ganchos. Los casos que no cumplen FR-005 o FR-006 limpiamente son estos.

### D1 · ¿Puede `Enable` escribir en la configuración local del repositorio?

Git 2.54 (abril de 2026) permite definir ganchos en la configuración con `hook.<nombre>.command` y `hook.<nombre>.event`. Se ejecutan antes que el gancho de `.git/hooks` o de `core.hooksPath`, sin sustituirlo. Es la única forma encontrada de convivir con ganchos ajenos y con `core.hooksPath` sin tocarlos. Se escribiría en `<git-common-dir>/config`, que es configuración del repositorio, no global ni de usuario. **Sin verificar en esta máquina** (tiene Git 2.52). Se basa en la documentación y el código fuente de Git 2.54.

| Opción | Coste |
|---|---|
| **a)** Con Git 2.54 o posterior, siempre en la configuración. El fichero en `.git/hooks` solo se usa con un Git anterior | Una sección `[hook "aisy-observability"]` en `.git/config`. T09 tiene que verificarlo primero en Git 2.54 o posterior |
| b) Nunca en la configuración, solo como fichero | Ocupa el único hueco `post-checkout` (por ejemplo, `git lfs install` se quejaría después) y los casos de D2 se quedan sin herencia también con un Git moderno |

**Recomendación: a).**

### D2 · Git anterior a 2.54 con `core.hooksPath` o con un `post-checkout` propio

Es frecuente: husky usa `core.hooksPath` y Git LFS instala su propio `post-checkout`. El fichero del toolkit no se ejecutaría (C6a) o habría que tocar el del usuario (C7).

| Opción | Coste |
|---|---|
| **a)** No instalar el gancho. `Enable` y `Status` avisan: "actualiza Git a 2.54 o posterior y ejecuta Enable". Hasta entonces, cada worktree nuevo necesita `Repair` | FR-006 no se cumple en esos repos hasta actualizar Git. Es un paso por máquina, no por worktree. No se toca nada ajeno |
| b) Envoltorio: renombrar el gancho del usuario en su misma carpeta (`post-checkout.aisy-user`), poner un envoltorio que lo ejecuta primero y devuelve su código, y deshacerlo con `Disable`/`Remove` (C7b, C7c) | Renombra un fichero ajeno, lo que choca con la letra de FR-009. Git LFS o pre-commit pueden quejarse o reescribirlo, y entonces la herencia se pierde en silencio. Un gancho que use `basename "$0"` deja de funcionar. Con `core.hooksPath` no sirve: habría que escribir en una carpeta del usuario, a veces trackeada o compartida por todos sus repos, y con una ruta relativa solo actúa desde el worktree que la contiene (C6b, C6d) |

**Recomendación: a).**

### D3 · `git worktree add --no-checkout`

Git no ejecuta `post-checkout` (C5). `reference-transaction` sí se dispara, pero en el worktree de origen y sin nada que identifique el nuevo (comprobación 1 de T04).

| Opción | Coste |
|---|---|
| **a)** Aceptarlo: el worktree se prepara en su primer `git checkout <rama>`, porque el gancho repara si falta la marca `checked` (C5), o con `Repair` | Una sesión abierta antes de ese checkout no registra |
| b) Reparación desde el escritor: cuando una sesión ya capturada emite un evento, el escritor busca worktrees sin preparar y lanza `Repair` | No garantiza la primera sesión. El escritor deja de ser solo un escritor y lanza procesos en segundo plano |

**Recomendación: a).** `implement-feature` no usa `--no-checkout`.

### D4 · Worktrees creados por las funciones propias de los agentes

- `claude --worktree` y `EnterWorktree`: Claude Code copia `settings.local.json`, así que **Claude registra** (C8, C9). **Codex no**: no hay `.codex/` y Git no ejecuta `post-checkout`.
- `codex --worktree` (P7 no probado): según el código de 0.175 usa `--detach --no-checkout` y luego `reset --hard`, y no copia ficheros ni ofrece un script de preparación (`worktree/src/settings.rs`). Ni Codex ni Claude registran.

| Opción | Coste |
|---|---|
| **a)** Aceptarlo y documentarlo. `Status` lo detecta y muestra la orden `Repair` | Un paso manual por worktree en esos casos |
| b) Gancho `reference-transaction`: la comprobación 1 muestra que se dispara con el `reset --hard` dentro del worktree nuevo | Se ejecuta en cada actualización de referencias del clon: 12 veces en un solo `git worktree add` y varias por commit. Es otro hueco de gancho que puede chocar |
| c) Que el equipo trackee un fichero dentro de `.codex/` (por ejemplo `.codex/.gitkeep`). Así todo worktree tiene `.codex/` y Codex hereda siempre, también con `codex --worktree` | Es decisión del equipo; el toolkit nunca lo hace. No ayuda a Claude Code |

**Recomendación: a), y mencionar c) en el README.**

### D5 · Ficheros de hooks trackeados

- Si `.claude/settings.local.json` está trackeado en la rama de un worktree, ese worktree no registra Claude Code: `Repair` lo salta y lo dice.
- Si `.codex/hooks.json` está trackeado en el checkout principal, Codex usa ese fichero en todos los worktrees (P1), así que no registra en ninguno.
- Trackear los hooks del toolkit no es posible: el comando lleva la ruta absoluta del escritor, distinta en cada máquina.

| Opción | Coste |
|---|---|
| **a)** Mantener el rechazo actual, con el motivo en `Enable` y `Status` | No hay captura en esos casos |
| b) Codex: escribir los hooks en `[hooks]` de `.codex/config.toml` si ese fichero no está trackeado | Codex avisa en cada sesión de que hay dos fuentes (README de observabilidad), y hay que editar TOML |

**Recomendación: a).** Si el repo trackea *otros* ficheros bajo `.codex/`, Codex hereda en todos los worktrees sin hacer nada.

### D6 · Sesiones abiertas en una subcarpeta (Claude Code en Windows)

En Windows, Claude Code solo lee los ajustes de la carpeta donde arranca la sesión (C10). Ya ocurre hoy, también en el checkout principal. En Codex debería funcionar según su código, pero no está probado.

| Opción | Coste |
|---|---|
| **a)** Aceptarlo y documentarlo. `Status` recuerda abrir las sesiones en la raíz del worktree | Esas sesiones no registran |
| b) Hook de usuario en `~/.claude/settings.json` (C11) | Escribe configuración de usuario, se ejecuta en todos los repos y duplica registros. Rompe la regla del toolkit |

**Recomendación: a).**

**Nota:** si Claude Code pide confianza en una sesión interactiva en un worktree nuevo, esa confianza hace falta para usar Claude Code en esa carpeta; no es un paso de la observabilidad. T14 comprueba si aparece.

## 1. Contexto verificado

- **Claude Code en Windows.** Un worktree nuevo no hereda `settings.local.json` (C1, C2). Un `post-checkout` que ejecuta `Enable` hace que registre (C3, C4). Los worktrees propios de Claude Code reciben una copia del fichero (C8, C9). `${CLAUDE_PROJECT_DIR}` es la carpeta donde arrancó la sesión y no cambia con `EnterWorktree` (documentación de hooks).
- **Codex 0.175.** Un worktree vinculado usa el `hooks.json` del checkout principal e ignora el suyo (P1), y conserva la aprobación (P2). Solo carga hooks si el worktree tiene una carpeta `.codex/` (P5, P6). El hook escribe en `<git-common-dir>/aisy/` con `workspace-write` (P3). El cwd es la carpeta de la sesión (P4).
- **Git.** `--git-path aisy/...` resuelve por worktree (T01). `post-checkout` corre en la raíz del worktree nuevo, sin `GIT_DIR` (C3). Su código de salida pasa a ser el de `git worktree add` (C7c).

## 2. Mecanismo por runtime

| Cómo nace el worktree | Claude Code | Codex CLI |
|---|---|---|
| `git worktree add` (terminal o skill) | El gancho ejecuta `Repair`, que escribe `.claude/settings.local.json` | El gancho ejecuta `Repair`, que escribe `.codex/hooks.json`. Codex usa los hooks del principal |
| `--no-checkout` | D3 | D3 |
| `claude --worktree`, `EnterWorktree` | Copia de Claude Code (C8, C9) | D4 |
| `codex --worktree` | D4 | D4 |

En Codex, `Repair` escribe en el worktree vinculado un `.codex/hooks.json` igual al del principal, en vez de dejar `.codex/` vacía, por dos motivos:

- `git clean -fd` borra una carpeta vacía pero conserva el fichero, que está excluido (comprobación 4).
- Una versión de Codex que lea los hooks de cada worktree seguiría registrando, tras aprobarlos.

## 3. Estado y ficheros

`<common>` es `git rev-parse --path-format=absolute --git-common-dir`. `<estado>` es `git rev-parse --path-format=absolute --git-path aisy/observability-worktree`: en el principal vale `<common>/aisy/observability-worktree`, y en un vinculado `<common>/worktrees/<id>/aisy/observability-worktree`.

| Ruta | Alcance | Escribe | Lee |
|---|---|---|---|
| `<common>/aisy/observability/Observe.ps1` | Clon | `Enable` | Hooks |
| `<common>/aisy/observability/Set-Observability.ps1` (**nuevo**, copia del instalador) | Clon | `Enable` | Gancho de Git (`Repair`) |
| `<common>/aisy/observability/post-checkout` (**nuevo**, script `sh`) | Clon | `Enable` | Git |
| `<common>/aisy/observability/config.local.json` (**nueva clave** `runtimes`) | Clon | `Enable`, `Disable`, `Remove` | Escritor, `Repair`, `Status` |
| `<common>/aisy/observability/logs/` | Clon | Escritor | Personas y herramientas |
| `<estado>/off.claude`, `<estado>/off.codex` (**nuevo**, vacíos) | Worktree | `Disable -Worktree`; las borra `Enable` | Escritor |
| `<estado>/checked` (**nuevo**, vacío) | Worktree | `Enable`, `Repair` | Gancho de Git |
| `.claude/settings.local.json` | Working tree | `Enable`, `Repair`, `Disable` | Claude Code |
| `.codex/hooks.json` del principal | Efectivo para todo el clon | Igual | Codex |
| `.codex/hooks.json` de un vinculado | Mantiene `.codex/`; Codex 0.175 lo ignora | Igual | Nadie |
| `[hook "aisy-observability"]` en `<common>/config`, o bien `<common>/hooks/post-checkout` | Clon | `Enable`; los retiran `Disable` y `Remove` | Git |
| `<common>/info/exclude` | Clon | `Enable`, `Repair` (sin cambios) | Git |

- **`runtimes`** es una lista con `claude`, `codex` o ambos. Si no es una lista, no se captura. Si falta, como en las instalaciones anteriores:
  - **El escritor** la lee como si contuviera los dos, así que una instalación actualizada sigue registrando lo mismo que antes. Esta regla es solo de lectura y solo del escritor.
  - **`Enable`, `Disable` y `Remove`** la inicializan antes de hacer la unión o la resta (`Initialize-Runtimes`). Entra cada runtime que tenga al menos un hook del toolkit (`Test-OurHandler`) en el `.claude/settings.local.json` o el `.codex/hooks.json` de algún worktree. Un fichero que no se puede analizar cuenta si su texto nombra el script y `-Runtime <r>` (`Test-ReferencesScript`). Así, un `Enable -Runtime claude` no enciende Codex si nunca se activó, y tampoco apaga un Codex que ya registraba.
  - **`Disable -Worktree`** calcula la misma lista para decidir, pero no la guarda. `Repair` y `Status` no la calculan.
- **Captura efectiva** de un runtime en una sesión: `enabled` vale exactamente `true`, el runtime está en `runtimes`, el runtime carga los hooks y no existe `off.<runtime>` en el `<estado>` del worktree donde arrancó la sesión.
- **Escritor instalado.** Las marcas y `runtimes` solo valen si `<common>/aisy/observability/Observe.ps1` es idéntico a la copia que está junto al script que se ejecuta: el escritor de una instalación anterior las ignora. Con un escritor desactualizado no se puede dar la captura por apagada (regla en §4).
- **Las marcas y `checked`** desaparecen con `git worktree remove` y con `git worktree prune` (comprobación 9).

## 4. Contrato de `Set-Observability.ps1`

**Parámetros**

| Parámetro | Valores | Notas |
|---|---|---|
| `-Action` | `Enable`, `Disable`, `Remove`, `Status`, `Repair` | |
| `-Runtime` | `claude`, `codex`, `both` | Obligatorio en `Enable`, `Disable` y `Remove`. En `Status` es opcional, con `both` por defecto. `Repair` lo ignora |
| `-Worktree` | Switch | Solo con `Disable`. Con otra acción: error, nada escrito y salida 1 |

**Enumeración de worktrees** (`Get-Worktrees`): parsea `git worktree list --porcelain`.

- Por cada worktree devuelve ruta, si es el principal, `bare`, `prunable`, `locked` y su `<estado>`, que obtiene con `git -C <wt> rev-parse --git-path`.
- El principal es la primera entrada, salvo que sea `bare`.
- Se saltan las entradas `bare` y `prunable`. Un worktree `locked` se procesa si su carpeta existe.

**Ficheros por runtime** (`Get-RuntimeTargets`):

- **Claude:** `.claude/settings.local.json` de cada worktree.
- **Codex:** `.codex/hooks.json` del principal es el fichero efectivo. Si está bloqueado (`Get-BlockReason` evaluado en el principal) o el repo es `bare`, Codex se salta en todo el clon, con el motivo.
- **Codex en los vinculados:** se escribe la misma copia. Si allí está bloqueado pero `.codex/` existe, no cuenta como fallo.
- **`Get-BlockReason`** recibe el worktree y ejecuta `git -C <wt> ls-files`.

**El comando de cada hook no cambia** (`New-Handler`): si cambiara, Codex volvería a pedir que se revisen hooks ya aprobados.

**Escritor desactualizado.** `Disable -Worktree`, y `Disable` y `Remove` cuando conservan el escritor, sustituyen el instalado por la copia que está junto al script si difieren, con copia de seguridad para el rollback. Sin configuración o sin escritor instalado no se registra nada y no se toca. Si no hay copia junto al script o no se puede escribir, no dicen que la captura está apagada: piden ejecutar `Enable` y salen con 1. `Status`, sin escribir, cuando hay configuración y el escritor falta, difiere o no se puede comparar, da ese motivo en cada runtime (`the installed writer is missing: run Enable`, `... is outdated: run Enable`) en lugar de excluido, apagado o capturando, y muestra el clon como `unknown` en lugar de `off`.

### `Enable -Runtime R`: todo el clon

1. Las precondiciones de hoy.
2. Enumerar los worktrees y calcular los destinos y bloqueos.
3. Añadir las líneas de `info/exclude`, como hoy.
4. Instalar `Observe.ps1`, la copia de sí mismo y el script `post-checkout`.
5. En la configuración, `enabled` pasa a `true`. Si `runtimes` falta, se inicializa (§3). Después recibe cada runtime de R que tenga al menos un destino del paso 2 donde sus hooks quedan escritos o ya estaban: para Claude, el fichero de algún worktree; para Codex, el del principal. Un runtime de R saltado en todo el clon no entra; si ya estaba en `runtimes`, se queda. Las demás claves se conservan. La configuración se escribe antes de los hooks porque `Test-HookCommand` pasa por la puerta del escritor; si un paso posterior falla, se restaura.
6. Borrar `off.<r>`, para cada r de R, en todos los `<estado>`. Se recorren `<common>/aisy/observability-worktree/` y `<common>/worktrees/*/aisy/observability-worktree/`.
7. Ejecutar `Test-HookCommand` una vez por runtime, en el worktree actual.
8. Fusionar los hooks en cada destino y escribir `checked` en cada worktree procesado.
9. Instalar el gancho de Git (§6). Si no se puede, imprimir `WARNING: new worktrees will not inherit capture -- <motivo>. <cómo resolverlo>`. El código de salida no cambia por esto.
10. Salida: una línea por runtime con recuentos (`claude: enabled in 3 worktrees (2 updated, 1 unchanged)`), una línea por worktree saltado y la ruta de datos.

Un fallo restaura todo lo que se cambió, también `<common>/config` (copia de seguridad antes de `git config`), el fichero del gancho y las marcas borradas.

### `Disable -Runtime R`: todo el clon

1. Si `runtimes` falta, inicializarla (§3); después, quitar R. Sin configuración no hay nada que actualizar. El escritor deja de registrar al momento, también donde quede un hook que no se pudo quitar.
2. Quitar los hooks de R de todos los ficheros de todos los worktrees: Claude en cada uno; Codex en el principal y en los vinculados.
3. Si un fichero está bloqueado, se lista y la salida es 1, con la línea `capture is off anyway: config no longer lists <r>`.
4. Si `runtimes` queda vacía, retirar el gancho de Git.
5. Marcas, `checked`, script, configuración y registros se conservan. El aviso de Codex sobre hooks desplazados se aplica al fichero del principal.

### `Disable -Worktree -Runtime R`: solo el worktree actual

- Si r no está activo en el clon (no hay configuración, o r no está en `runtimes`, inicializada en memoria si falta, §3): `r: capture is already off in the whole clone; nothing written`.
- Si lo está, valga lo que valga `enabled`: crear `<estado>/off.<r>` y decirlo. Con la captura en pausa (`enabled` no es `true`), se añade `capture is paused in the clone; this worktree stays excluded when it resumes`. No toca ningún fichero de hooks ni otro worktree. Salida 0.
- La exclusión afecta a las sesiones que **arrancan** en ese worktree.

### `Remove -Runtime R`

- Hace lo mismo que `Disable -Runtime R`, incluida la inicialización de `runtimes` si falta (§3).
- Si `runtimes` queda vacía y ningún fichero de ningún worktree sigue apuntando al script (`Get-WorktreesUsingScript`), borra `Observe.ps1`, la copia del instalador, `post-checkout`, `config.local.json` y todos los `<estado>`.
- Conserva los registros y las líneas de `info/exclude`. Si no puede borrar, dice por qué.

### `Status`: solo lectura

No escribe nada: ni copias de seguridad, ni exclusiones, ni carpetas. Sale con 0 dentro de un working tree de Git y con 1 fuera. Muestra, en inglés:

- La ruta absoluta de los datos, de `config.local.json` y de `logs/`.
- La regla para herramientas: `git rev-parse --path-format=absolute --git-common-dir` + `/aisy/observability/`.
- Que `.git` está oculto en el Explorador: pegar la ruta en la barra de direcciones.
- **Clon:** `enabled`, `paused` (`enabled: false`) u `off`, más `runtimes`. Si falta `runtimes`: `not recorded (run Enable)`.
- **Este worktree:** su raíz y su `<estado>`.
- **Por runtime:** `capturing in sessions started at <raíz>`, o `not capturing here -- <motivo>`. Con la captura en pausa, la línea empieza por `paused in the clone` y dice qué pasará al reanudar: `will capture here when "enabled" is true` o el motivo, de los puntos 2 a 6. Los motivos, en este orden:
  1. Apagado en el clon: no hay configuración o el runtime no está en `runtimes`.
  2. Excluido con `Disable -Worktree`.
  3. Fichero bloqueado.
  4. Faltan hooks.
  5. Los hooks apuntan a otra ruta: el repo se movió, hay que ejecutar `Enable`.
  6. Codex: faltan hooks en el principal, o falta `.codex/` aquí.

  Si faltan hooks, muestra la orden exacta de `Repair`.
- **Herencia:** `Git config hook (Git 2.54+)`, `Git hook <ruta>`, `not installed -- <motivo>` o `changed by someone else -- <ruta>`.

### `Repair`: interna; la llama el gancho y se puede lanzar a mano

- **Qué es.** No es una activación por worktree: no enciende un runtime que no esté en `runtimes`, no borra exclusiones y no toca otros worktrees ni el gancho de Git.
- **Con la captura en pausa** (`enabled` no es `true`), prepara el worktree igual. Los hooks quedan inertes por la puerta del escritor y registran en cuanto `enabled` vuelve a `true`, sin `Repair` manual.
- **Si no hay nada que preparar.** Sin configuración o con `runtimes` vacía o ausente, solo escribe `checked`. Con `runtimes` ausente, imprime además `run Enable`.
- **Qué hace.** Para cada runtime de `runtimes`, fusiona los hooks en el fichero de este worktree, salvo que esté bloqueado. Asegura las líneas de `info/exclude`. No ejecuta `Test-HookCommand`. Escribe `checked`, también si algo falla, para que un fallo no se repita en cada checkout.
- **Salida.** Una línea si escribió algo (`aisy observability: capture set up for this worktree (claude, codex)`), una por cada runtime saltado y nada en otro caso.
- **Ante un error,** restaura los ficheros e imprime una línea. Siempre sale con 0 (C7c).
- **Orden manual:** `powershell -NoProfile -ExecutionPolicy RemoteSigned -File "<common>/aisy/observability/Set-Observability.ps1" -Action Repair`.

## 5. Escritor (`Observe.ps1`, T06)

Orden de las comprobaciones, antes de leer stdin:

1. Runtime válido.
2. Configuración con `enabled` exactamente `true`.
3. Si existe `runtimes`, tiene que ser una lista que contenga el runtime.
4. El worktree no está excluido (`Test-WorktreeExcluded`).

Cómo se resuelve el worktree (`Get-SessionGitDirectory`), sin lanzar Git:

- **Punto de partida:** `-Project` si se pasa (Claude Code: `${CLAUDE_PROJECT_DIR}`) o, si no, el directorio actual del proceso (Codex, P4).
- **Búsqueda:** sube como máximo 64 niveles hasta el primer `.git`.
  - Si es una carpeta, esa es el directorio Git.
  - Si es un fichero, se lee su línea `gitdir: <ruta>`. Una ruta relativa se resuelve contra la carpeta que contiene `.git`, porque `worktree.useRelativePaths` la escribe así (comprobación 6).
- **Resultado:** sin `.git` no hay exclusión. Si existe `<directorio Git>/aisy/observability-worktree/off.<runtime>`, sale sin registrar.
- **Errores:** cualquier error sale sin registrar, con el `catch` actual. Es conservador: respeta una posible exclusión.

No añade argumentos ni salida.

## 6. Gancho de Git (T09)

**Elección de la ruta** (`Install-InheritanceHook`, `Uninstall-InheritanceHook` y `Get-InheritanceState`, este último de solo lectura para `Status`):

1. **`git version` 2.54 o posterior: configuración local.**
   - `git config --local hook.aisy-observability.command` vale `test ! -f "<common>/aisy/observability/post-checkout" || sh "<common>/aisy/observability/post-checkout"`.
   - `hook.aisy-observability.event` vale `post-checkout`.
   - Git añade `"$@"` al último comando; si el script falta, la salida es 0 y no 127 (comprobación 8).
   - Se rechaza si la ruta contiene `"`, `$` o `` ` ``.
   - Si hay un `<common>/hooks/post-checkout` intacto del toolkit, se borra para que no se ejecute dos veces.
2. **Git anterior, sin `core.hooksPath` en ningún ámbito**, y con `<common>/hooks/post-checkout` libre o con la versión intacta del toolkit: se escribe ese fichero. Si existe `post-checkout.exe`, el hueco está ocupado (Git para Windows lo ejecuta cuando no hay `post-checkout`): no se escribe nada y se retira el fichero intacto del toolkit, si estaba.
3. **Cualquier otro caso:** no se instala (D2).

Retirar el gancho borra la sección `hook.aisy-observability` y el fichero solo si es idéntico, byte a byte, a una plantilla publicada. Si lleva la marca del toolkit pero alguien lo cambió, se deja como está y se avisa.

**Script `post-checkout`.** Es el mismo para las dos rutas. Lo genera una plantilla dentro de `Set-Observability.ps1`, en ASCII y con LF, así que se siguen descargando dos ficheros. Su primera línea de comentario es `# aisy-observability post-checkout v1`. No lleva rutas absolutas.

1. Si `$3` no vale 1, sale con 0.
2. Lee `.git` en el cwd (la raíz del worktree) solo con builtins del shell (`[ -f ]`, `read`), sin lanzar procesos. El resultado es `gitdir`.
3. Si existe `<gitdir>/aisy/observability-worktree/checked`, sale con 0. Esta vía rápida añade unos 16 ms por checkout (comprobación 3).
4. Calcula `common` con `git rev-parse --path-format=absolute --git-common-dir`. Si no existe `<common>/aisy/observability/Set-Observability.ps1`, sale con 0.
5. Ejecuta `powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<script>" -Action Repair`.
6. Sale siempre con 0. Con la ruta de configuración, Git combina los códigos con OR, así que el código de un gancho ajeno se conserva.

## 7. Casos límite (FR-004 y FR-009)

| Caso | Comportamiento |
|---|---|
| Carpeta sin Git | No se escribe nada y se avisa: sin Git no hay observabilidad ni worktrees para paralelizar tareas. Es un aviso de la observabilidad; el modo sin Git de `implement-feature` queda fuera de esta feature |
| `core.hooksPath` | Con Git 2.54 o posterior no importa (D1). Con un Git anterior, sin herencia y con aviso (D2). Nunca se escribe en esa carpeta |
| `post-checkout` ajeno | Con Git 2.54 o posterior se ejecuta igual, después del del toolkit. Con un Git anterior, D2. Nunca se mueve ni se edita |
| `post-checkout.exe` ajeno | Git para Windows lo ejecuta como `post-checkout` si no hay fichero sin extensión. Con un Git anterior a 2.54 cuenta como gancho ajeno (D2) |
| Gancho del toolkit reemplazado por otra herramienta | `Status` muestra `changed by someone else`. `Enable` lo trata como ajeno |
| Hooks JSON ajenos | Se conservan como hoy (`Add-OurHooks`, `Remove-OurHooks`) |
| Fichero de hooks trackeado, no analizable o enlace | Se salta y se informa en ese worktree (D5). Para Codex, si es el del principal, en todo el clon |
| Repo movido | Los hooks llevan la ruta absoluta del escritor y dejan de registrar. El gancho de Git no se rompe: sin ruta absoluta en el fichero, y con la guarda `test ! -f` en la configuración. `Status` detecta la ruta vieja. La solución es `git worktree repair` (si hay vinculados) y después `Enable`. Codex pedirá confiar de nuevo, porque guarda la confianza por ruta |
| Retirar un worktree vinculado | Los registros siguen en `<common>` (FR-003). Su `<estado>` desaparece con él. `git worktree remove` sin `--force` no se bloquea por los ficheros excluidos (comprobación 9) |
| Borrar el checkout principal | Se borra `.git`, y con él los registros. Git no permite `worktree remove` del principal. Se documenta |
| Repo `bare` con worktrees | Codex se salta con su motivo, porque su comportamiento no está verificado. Claude funciona por worktree |
| Worktree `prunable` | Se salta. Sus marcas se limpian igual, porque `Enable` recorre `<common>/worktrees/*` |
| `git clean -fd` / `-fdx` | `-fd` conserva los ficheros de hooks. `-fdx` los borra; `checked` sigue existiendo, y `Status` indica que faltan hooks |
| Dos `git worktree add` a la vez | Dos `Repair` en worktrees distintos. Solo comparten `info/exclude`, que se escribe únicamente si faltan líneas |

## 8. Decisiones técnicas (tomadas en T04)

| Decisión | Alternativas descartadas | Por qué |
|---|---|---|
| Exclusión por worktree con una marca en `<estado>` | Quitar los hooks del fichero del worktree | Claude Code copia el fichero a sus worktrees (C8, C9), y Codex ignora el fichero de un vinculado (P1) |
| Herencia con `post-checkout` + `Repair` | Hook de usuario (C11); `WorktreeCreate` de Claude Code; reparación desde el escritor; `reference-transaction` | Escribe configuración de usuario. `WorktreeCreate` solo actúa en los worktrees de Claude Code, que ya copian el fichero, y además sustituye cómo los crea. La reparación desde el escritor no garantiza la primera sesión. `reference-transaction` se ejecuta en cada actualización de referencias y con `--no-checkout` no identifica el worktree (comprobación 1) |
| Gancho en la configuración con Git 2.54 o posterior; fichero si está libre | Solo fichero; envoltorio; escribir en `core.hooksPath` | D1, D2 |
| Filtro con `checked` y builtins | Solo la ref nula; reparar con `cat`, `grep` o `git` | La ref nula no cubre un checkout posterior a `--no-checkout`. El hook completo del PoC costaba 546 ms; este, unos 16 ms |
| `.codex/hooks.json` también en los vinculados | `.codex/` vacía | Sobrevive a `git clean -fd` (comprobación 4) y está preparado para un Codex que lea los hooks de cada worktree |
| `runtimes` en `config.local.json` | Deducir el estado de los ficheros de hooks | El principal puede estar bloqueado para Claude Code y los vinculados no. El escritor necesita un interruptor fiable cuando `Disable` no pudo editar un fichero |
| `Repair` dentro de una copia instalada de `Set-Observability.ps1` | Un script aparte | Duplicaría la fusión de JSON que conserva los hooks ajenos |
| El escritor lee `.git` | Lanzar `git` en cada evento | Coste por evento. C11 ya lo resolvió sin Git |
| Exclusión según la carpeta donde arranca la sesión | Según el cwd de cada evento | En Claude Code el cwd cambia con `cd` y con `EnterWorktree`. `${CLAUDE_PROJECT_DIR}` es estable |

## 9. Trazabilidad

| FR | Respuesta |
|---|---|
| FR-001 | La ubicación no cambia. §3 dice qué es por clon y qué por worktree |
| FR-003 | Los registros están en `<common>` y se consultan desde cualquier worktree. Retirar un vinculado solo borra su `<estado>` (§7) |
| FR-004 | Exclusión por `info/exclude` (común a todos los worktrees). Las colisiones, el repo movido y el borrado del principal están en §6 y §7 |
| FR-005 | `post-checkout` + `Repair` (§2, §6). Límites en D2, D3 y D4 |
| FR-006 | Claude Code por `settings.local.json`; Codex por `.codex/` y los hooks del principal (P1, P2, P6). Límites en D2 a D6. La prueba real de punta a punta es T14 |
| FR-007 | `Enable`, `Disable` y `Remove` de todo el clon, más la puerta `runtimes` en el escritor (§4, §5) |
| FR-008 | T11 y T12 (§10) |
| FR-009 | Los JSON ajenos se conservan como hoy. Los ganchos de Git ajenos no se tocan en ningún caso (§6, D2). Ninguna acción borra registros |
| FR-010 | `Disable -Worktree` deja una marca que el escritor comprueba. `Enable` la borra. Con el clon apagado no se registra en ningún worktree |
| FR-011 | `Status` (§4) |
| FR-012 | La regla y la nota sobre el Explorador en `Status` y en la documentación (T11) |

## 10. Plan de implementación

T06 y T07 pueden empezar a la vez, porque los nombres de §3 quedan fijados aquí. T08 depende de T07, y T09 de T07 y T08.

| Paso | Rol | Qué hacer | Depende de |
|---|---|---|---|
| T06.1 | code-developer | Puerta `runtimes` en `Observe.ps1` | — |
| T06.2 | code-developer | `Get-SessionGitDirectory` y `Test-WorktreeExcluded` (§5) | — |
| T07.1 | code-developer | Parámetros (`-Worktree`, `-Runtime` opcional) y validación | — |
| T07.2 | code-developer | `Get-Worktrees`, `<estado>` por worktree, helpers de `runtimes` sobre `Read-Json`/`Format-Json` e `Initialize-Runtimes` (§3) | T07.1 |
| T07.3 | code-developer | `Get-RuntimeTargets`, con `Get-BlockReason` por worktree y la regla de Codex del principal | T07.2 |
| T07.4 | code-developer | `Enable` de todo el clon: borrado de marcas, `checked`, copia del instalador y rollback | T07.3 |
| T07.5 | code-developer | `Disable`/`Remove` de todo el clon y `Disable -Worktree` | T07.3 |
| T08.1 | code-developer | `Status` de solo lectura (§4), con `Get-InheritanceState` de solo lectura | T07.3 |
| T09.0 | code-developer | **Primero:** verificar en Git 2.54 o posterior (el runner Windows de CI o una máquina con esa versión) que `hook.<n>.event=post-checkout` se ejecuta con `git worktree add`, con el cwd del worktree nuevo y sus argumentos, también con `core.hooksPath` y con un `post-checkout` ajeno que sale con 3. Si falla, aplicar D1 b) | — |
| T09.1 | code-developer | Plantilla del script `post-checkout`, e instalarlo en `<common>/aisy/observability/` | T07.4 |
| T09.2 | code-developer | `Install-`/`Uninstall-InheritanceHook`, conectadas a `Enable`, `Disable` y `Remove`, con rollback de `<common>/config` | T09.0, T09.1 |
| T09.3 | code-developer | Acción `Repair`, y medir cuánto añade a `git worktree add` (objetivo: 1,5 s o menos) | T09.1 |
| T10 | test-developer | Casos: puerta y marca en el escritor (`.git` absoluto y relativo); `Enable` desde un vinculado; instalación anterior sin `runtimes` y solo con hooks de Codex, donde `Enable -Runtime claude` deja `[codex, claude]` y `Disable -Runtime claude` deja `[codex]`; un runtime saltado en todo el clon no entra en `runtimes`; `Disable` con un fichero bloqueado; `-Worktree` y su limpieza; con `"enabled": false`, un worktree creado con `git worktree add` recibe hooks y `checked`, no registra, y registra al volver a `true` sin `Repair`; con `"enabled": false`, `Disable -Worktree` crea la marca y, al reanudar, ese worktree no registra y otro sí; `Status` en pausa muestra `paused in the clone` y lo que pasará al reanudar; `Status` sin cambios en ningún fichero; herencia con `git worktree add`; `--no-checkout` seguido de checkout; un gancho ajeno y `core.hooksPath` intactos; rollback de `<common>/config`; reescribir `linked worktrees share one script...`. La ruta de Git depende de la versión: el test dice cuál probó (en local 2.52, fichero; en CI, la que haya) | T06–T09 |
| T11 | code-developer | README de observabilidad (alcances, ficheros, `Status`, `Repair`, límites D2 a D6, la opción c) de D4, la regla de localización y el Explorador, consultas con `--path-format=absolute`); `setup-observability.md` (opciones "solo este worktree" y "estado", paso 4 sin "otro worktree necesita su activación", hashes); README raíz | T10 |
| T12 | architect | ADR-010 y specs: hooks por clon, `<estado>` por worktree, gancho de Git, `runtimes` | T11 |

## 11. Comprobaciones hechas en T04

Hechas en un repo desechable bajo la carpeta temporal de la sesión, borrado al terminar, con Git 2.52.0.windows.1. No se escribió configuración global y no se lanzaron agentes.

1. **`reference-transaction` durante `git worktree add`.**
   - Con checkout se dispara 12 veces.
   - Con `--no-checkout` se dispara 4 veces, siempre con el cwd en el worktree de origen, sin `GIT_DIR`, y en stdin solo la rama y `HEAD`.
   - Con la secuencia de Codex (`--detach --no-checkout` + `git --work-tree=. reset --hard` en la carpeta nueva), el `reset` se dispara con el cwd en el worktree nuevo y `GIT_DIR` apuntando a su directorio administrativo.
2. **`post-checkout` en `git worktree add`.** `$0` es la ruta absoluta del gancho en `<common>/hooks/`, el cwd es el worktree nuevo y `GIT_DIR` no está definida.
3. **Coste.** 20 × 2 `git switch` en un vinculado, desde Git Bash: 32 ms por cambio sin gancho, y 48 ms con el filtro de builtins y `checked` presente.
4. **`.codex/` vacía.** No aparece en `git status`, pero `git clean -fd` la borraría. Con `.codex/hooks.json` excluido, `-fd` la conserva y `-fdx` la borra.
5. **`--git-path aisy/observability-worktree`.** Resuelve por worktree, como en T01.
6. **`worktree.useRelativePaths=true`.** El fichero `.git` contiene `gitdir: ../repo/.git/worktrees/wt-rel`.
7. **`core.hooksPath`.** `git rev-parse --git-path hooks/post-checkout` lo respeta. Una ruta relativa se resuelve en el worktree donde se ejecuta. `git config --show-scope` indica el ámbito.
8. **Comando de shell con argumentos**, mediante un alias `!`, que pasa por la misma preparación de comandos de Git. Con `test ! -f "<f>" || sh "<f>"`, el script recibe los argumentos. Si el script falta, la salida es 0; sin la guarda, 127.
9. **Retirar worktrees.** `git worktree remove`, sin `--force`, funciona con `.claude/settings.local.json` y `.codex/hooks.json` excluidos, y borra el directorio administrativo junto con `<estado>`. Si se borra la carpeta a mano, el worktree aparece como `prunable` y `git worktree prune` borra su directorio administrativo.

## 12. Riesgos y pendientes

1. **La ruta de configuración de Git 2.54 no está verificada aquí.** Viene de la documentación y del código fuente. Se valida primero en T09.0.
2. **Codex de punta a punta**, con el `.codex/hooks.json` que escribe `Repair` en un worktree nuevo, se deduce de P1, P2 y P6. Se prueba en T14.
3. **Dependencia de la versión de Codex.** Que use los hooks del principal en los vinculados es reciente (0.175). Con un Codex que lea los de cada worktree, habría que aprobar los hooks en cada worktree.
4. **Confianza de Claude Code** en sesiones interactivas en un worktree nuevo: sin verificar (T14).
5. **Duración de `Repair`** dentro de `git worktree add`: sin medir. T01 midió unos 2 s con `Enable` completo.
6. **Varias instalaciones de Git.** Una herramienta que use un Git anterior a 2.54 ignora el gancho de la configuración, sin avisar.
7. **Pruebas.** Una ejecución local con Git 2.52 solo prueba la ruta del fichero, y la ruta de configuración depende de la versión de Git del runner de CI.
8. **Concurrencia.** `Enable` en paralelo con `Repair` no está protegido, igual que hoy con dos `Enable`.
9. **Plataforma.** Solo Windows. En macOS y Linux, Claude Code compartiría `settings.local.json` entre worktrees; no está verificado y queda fuera de alcance.

## Fuentes

- Git 2.54, `git-hook` (`hook.<name>.command`, `.event`, `.enabled`; orden y gancho tradicional al final): https://git-scm.com/docs/git-hook/2.54.0
- Highlights from Git 2.54: https://github.blog/open-source/git/highlights-from-git-2-54/
- Código fuente de Git v2.54.0: `hook.c` (lista de ganchos, códigos combinados con OR) y `builtin/worktree.c` (`post-checkout` con `opt.dir` en el worktree nuevo, omitido con `--no-checkout`): https://github.com/git/git/tree/v2.54.0
- Codex 0.175, `codex-rs/worktree/src/settings.rs` y `lib.rs` (sin copia de ficheros ni script de preparación): https://github.com/openai/codex/tree/rust-v0.175.0/codex-rs/worktree/src
- Claude Code, hooks (`WorktreeCreate`, `${CLAUDE_PROJECT_DIR}`, directorio de los hooks): https://code.claude.com/docs/en/hooks
