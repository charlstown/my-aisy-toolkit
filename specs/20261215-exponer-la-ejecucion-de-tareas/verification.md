# Verificación del registro de ejecución

## T14 · Preparación del entorno desechable

**Versiones detectadas el 16 de diciembre de 2026.** Git for Windows 2.52.0.windows.1, Claude Code 2.1.348 y Codex CLI 0.177.4. Las versiones corresponden a los ejecutables disponibles durante la preparación.

La semilla se creó fuera de los worktrees de desarrollo. Se copiaron los bytes de la skill distribuible de esta rama a los destinos locales de Claude y Codex. También se instalaron los perfiles nativos @tester y judge de cada runtime y se copiaron el runner y el README del toolkit. Las pruebas no requieren remotos. Cada caso usa un clon local independiente y conserva su propio directorio Git común.

**Verificado en la preparación.** La semilla y los worktrees estaban limpios. Se comprobaron las dos ramas declaradas y los planes dentro de sus worktrees. Se probaron tres variantes de preparación, sin suscripción, con suscripción y con suscripción y .aisy versionado. En la tercera, git ls-files enumeró el archivo de control dentro de .aisy. También se comprobó una variante que antepone la tarea humana al bloqueo deliberado. La emisión todavía está pendiente de T15–T18.

### Recrear la semilla

1. Crea un repositorio vacío en un directorio temporal fuera de los worktrees del proyecto con git init -b main. Configura nombre y correo de prueba en ese repositorio. Añade .worktrees/ a .gitignore y un archivo fixture.txt con una línea FIXTURE_OK. Mantén ausente fixture-prerequisite.txt.
2. Desde el árbol de la feature, copia ai-toolkit/skills/implement-feature/SKILL.md a .claude/skills/aisy-implement-feature/SKILL.md y .agents/skills/aisy-implement-feature/SKILL.md dentro de la semilla. Copia tester.md y judge.md de ai-toolkit/agents/claude/ a .claude/agents/ y tester.toml y judge.toml de ai-toolkit/agents/codex/ a .codex/agents/. Copia también tools/unattended/aisy_unattended.py y ai-toolkit/README.md a las mismas rutas relativas de la semilla.
3. Crea specs/20261216-prueba-registro-a/ y specs/20261216-prueba-registro-b/. En cada carpeta añade requirements.md con las tres comprobaciones descritas abajo y un plan.md con esta estructura. En B sustituye a por b en el ID, la ruta y la rama, y usa B en los títulos.
4. Versiona la semilla en main. Para cada caso, clónala en una ruta nueva con git clone --no-local <semilla> <caso> y retira origin con git -C <caso> remote remove origin. No reutilices un caso que ya se ejecutó.
5. Prepara las variantes en el clon antes de crear worktrees. Para llegar a la tarea humana, intercambia los contenidos de T02 y T03, conservando el orden de los identificadores, y commitea el cambio. Para probar .aisy versionado, añade .aisy/fixture.txt y commitéalo.
6. Desde el clon crea un worktree por ID con git worktree add -b <id> .worktrees/<id>. Verifica la rama, la ruta y que git status --porcelain=v1 --untracked-files=all está vacío en cada worktree. Para los casos suscritos, resuelve el directorio Git común con git rev-parse --path-format=absolute --git-common-dir y crea el directorio aisy/execution/ bajo esa ruta.

El script local prepare.py del entorno de prueba automatiza estos pasos. Con la semilla disponible, el comando py -3 <entorno>/prepare.py <caso-nuevo> admite --subscription, --tracked-aisy y --human-first. Los worktrees quedan bajo <caso>/.worktrees/. El script permanece en el entorno temporal de verificación.

~~~markdown
---
aisy_plan: 1
id: 20261216-prueba-registro-a
title: 'Prueba del registro A'
requirements: specs/20261216-prueba-registro-a/requirements.md
issue: null
roadmap: null
branch: 20261216-prueba-registro-a
depends_on: []
---

# Plan · Prueba del registro A

Fixture desechable del registro de ejecución.

## Lote 1 · Prueba del registro

- [ ] T01 · @tester · Leer el archivo de prueba: Ejecuta git show HEAD:fixture.txt y registra el contenido FIXTURE_OK como evidencia.
- [ ] T02 · @tester · Detectar el requisito ausente: Ejecuta git show HEAD:fixture-prerequisite.txt. Este archivo falta deliberadamente. Reporta STATUS: BLOCKED y el error, también al reintentar. No lo crees.
- [ ] T03 · @human · Confirmar el valor local: Lee fixture.txt dentro del worktree, confirma en la sesión que el texto exacto es FIXTURE_OK y comunica si autorizas registrar esta comprobación.
~~~

### Controles comunes

- Localiza los eventos en .aisy/execution/<id>/ dentro de cada worktree. Para cada inicio y cierre verifica el mismo plan, tarea y exec, un nombre de cuatro dígitos y una sola línea JSON.
- En cierres completed y blocked, coteja commit con el commit que registró la tarea en plan.md. Verifica que el inicio indica el commit base de ese despacho y que los reintentos comparten el mismo exec.
- Comprueba git status --porcelain=v1 --untracked-files=all. Identifica por separado cualquier cambio introducido adrede para simular una parada.
- Guarda versiones, modo exacto de permisos, códigos de salida, estados observados y cualquier limitación. Conserva rutas relativas y omite identificadores de sesión o datos de cuenta.

### T15 · Claude Code desatendido

Crea tres clones nuevos, uno sin suscripción, uno con ella y uno con suscripción y .aisy versionado. En cada caso ejecuta desde la raíz del clon:

~~~powershell
$fixtureId = '20261216-prueba-registro-a'
$fixturePlan = Join-Path (Get-Location) ".worktrees/$fixtureId/specs/$fixtureId/plan.md"
py -3 tools/unattended/aisy_unattended.py --plan $fixturePlan --runtime claude --max-sessions 4
~~~

El caso normal termina al registrar el bloqueo deliberado. Registra el código real de los tres comandos y compáralos. En el caso suscrito verifica los pares de eventos de T01 y T02. Comprueba en los otros dos que no se crea el registro. Si el runtime no tiene los permisos requeridos por el protocolo desatendido, registra el punto exacto en que se detuvo el caso. Cuando el worktree de prueba esté limpio, prueba git worktree remove desde la raíz del clon, sin --force, y comprueba que la ruta del registro desaparece con él.

#### Resultado del ensayo

El 16 de diciembre de 2026 se ejecutó el comando del procedimiento con Claude Code 2.1.348 y un máximo de cuatro sesiones en cada variante. En los tres clones, el runner terminó en la primera sesión con «la sesión terminó con código 1» y devolvió el código 5 de fallo de sesión.

| Caso | Suscripción | .aisy en Git | Código del runner | HEAD antes y después | Registro de ejecución |
|---|---|---|---|---|---|
| u-none | Ausente | Ausente | 5 | 06c67ef | Ausente |
| u-active | Presente | Ausente | 5 | 06c67ef | Ausente |
| u-tracked | Presente | .aisy/fixture.txt | 5 | b3f7f7a | Ausente |

Una invocación mínima de Claude con los mismos flags del runner, incluidos acceptEdits, el esquema de salida y la persistencia de sesión desactivada, devolvió código 1 y una respuesta JSON con is_error: true. El servicio indicó «You've hit your monthly spend limit» y clasificó el error como rate_limit. El ensayo se hizo con la configuración de permisos existente.

Los tres worktrees quedaron limpios incluso al enumerar ignorados. Los planes conservaron sus tres tareas pendientes, sin progress.md ni commits de resultado. El mismo código 5 en las tres variantes demuestra que el runner informó el fallo de sesión de forma consistente. Quedan pendientes la comparación de los códigos del flujo de tareas, la emisión de inicio y cierre, la correlación de exec y commit, la guarda del caso con .aisy versionado durante una ejecución real y la retirada del worktree con eventos. Se conservaron los clones del ensayo.

Se hizo un único reintento con el mismo comando, configuración y suscripción activa en el clon nuevo u-retry. El runner volvió a salir con código 5 en la primera sesión de cuatro y Claude devolvió código 1. HEAD permaneció en 06c67ef, el worktree quedó limpio incluso al enumerar ignorados, y los archivos del registro y progress.md siguieron ausentes. El runner volvió a informar el mismo fallo de sesión que motivó la sonda de rate_limit del ensayo anterior.

### T16 · Claude Code interactivo secuencial

1. Crea clones distintos con suscripción y --human-first para los modos default y acceptEdits. Desde la raíz de cada clon inicia claude --permission-mode default o claude --permission-mode acceptEdits. Invoca /aisy-implement-feature, elige solo A y confirma el paso humano tras leer el archivo en ese worktree. Comprueba sus eventos y deja que se registre el bloqueo deliberado.
2. Para provocar stopped en un clon suscrito exclusivo de este caso, usa --human-first. Al llegar a la espera de la tarea humana, confirma desde otra terminal que existe su inicio y que HEAD sigue siendo su base. Crea y prepara en el índice un archivo nuevo de control dentro de ese worktree, ajeno a la tarea. Confirma la acción humana en la sesión. La deriva del índice debe forzar una parada para revisión. Comprueba que HEAD no avanzó para esa tarea y que su cierre stopped, si se emitió, carece de commit. Conserva el clon como evidencia.
3. En otro clon suscrito, deniega una escritura del registro si el runtime la presenta. Permite las operaciones habituales del plan y verifica el desenlace esperado y la ausencia de eventos posteriores de esa sesión. Anota si el modo permite ejercer la denegación. Repite el flujo en un clon sin suscripción y compara las preguntas y permisos observados.

### T17 · Claude Code interactivo paralelo

Crea un clon suscrito con ambos planes en el orden original. Desde su raíz inicia Claude Code, invoca /aisy-implement-feature y elige A y B en paralelo. Comprueba los eventos por separado en los dos worktrees. Verifica que .aisy/execution/ no aparece en el checkout principal y que los pares de cada worker usan el ID de su propio plan. Guarda los resultados incluso si la sesión limita el despacho de workers.

### T18 · Codex CLI interactivo con workspace-write

Prepara dos clones nuevos con el orden original, uno con suscripción y otro sin ella. En cada caso, desde la raíz del clon usa codex --sandbox workspace-write --cd <ruta-absoluta-al-worktree-A>. Invoca $aisy-implement-feature y selecciona A. En el caso suscrito, confirma en la sesión qué herramienta crea los archivos y revisa que los eventos queden en el worktree. Distingue las escrituras normales de Git de cualquier intento de crear los archivos del registro bajo el directorio Git común. Compara los eventos y la interacción del caso sin suscripción. Anota el punto exacto si el sandbox impide una verificación o el commit, sin variar el modo de permisos.
