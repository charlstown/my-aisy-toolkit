# Verificación del registro de ejecución

## T14 · Preparación del entorno desechable

**Versiones detectadas el 16 de diciembre de 2026.** Git for Windows 2.52.0.windows.1, Claude Code 2.1.348 y Codex CLI 0.177.4. Las versiones corresponden a los ejecutables disponibles durante la preparación.

La semilla se creó fuera de los worktrees de desarrollo. Se copiaron los bytes de la skill distribuible de esta rama a los destinos locales de Claude y Codex. También se instalaron los perfiles nativos @tester y judge de cada runtime y se copiaron el runner y el README del toolkit. Las pruebas no requieren remotos. Cada caso usa un clon local independiente y conserva su propio directorio Git común.

**Verificado en la preparación.** La semilla y los worktrees estaban limpios. Se comprobaron las dos ramas declaradas y los planes dentro de sus worktrees. Se probaron tres variantes de preparación, sin suscripción, con suscripción y con suscripción y .aisy versionado. En la tercera, git ls-files enumeró el archivo de control dentro de .aisy. También se comprobó una variante que antepone la tarea humana al bloqueo deliberado. La emisión todavía está pendiente de T15–T18.

### Recrear la semilla

1. Crea un repositorio vacío en un directorio temporal fuera de los worktrees del proyecto con git init -b main. Configura nombre y correo de prueba en ese repositorio. Añade .worktrees/ a .gitignore y un archivo fixture.txt con una línea FIXTURE_OK. Mantén ausente fixture-prerequisite.txt.
2. Desde el árbol de la feature, copia ai-toolkit/skills/implement-feature/SKILL.md a .claude/skills/aisy-implement-feature/SKILL.md y .agents/skills/aisy-implement-feature/SKILL.md dentro de la semilla. Copia tester.md y judge.md de ai-toolkit/agents/claude/ a .claude/agents/ y tester.toml y judge.toml de ai-toolkit/agents/codex/ a .codex/agents/. Copia también tools/unattended/aisy_unattended.py y ai-toolkit/README.md a las mismas rutas relativas de la semilla.
3. Crea specs/20261216-prueba-registro-a/ y specs/20261216-prueba-registro-b/. En cada carpeta añade requirements.md con el encabezado exacto # Prueba del registro A o # Prueba del registro B y las tres comprobaciones descritas abajo, y un plan.md con esta estructura. En B sustituye a por b en el ID, la ruta y la rama, y usa B en los títulos.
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

#### Reanudación con Claude Code habilitado

Se ejecutó el runner con Claude Code 2.1.348, --runtime claude, --max-sessions 4 y --session-timeout 240 en tres clones de la semilla alineada. Los hashes SHA-256 de la skill instalada y del runner coincidían con los de la feature. Se mantuvo la configuración de permisos existente.

| Caso | Suscripción | .aisy en Git | T01 | T02 | Código del runner | Registro de ejecución |
|---|---|---|---|---|---|---|
| claude-resume-none | Ausente | Ausente | 90173f4 | 7eb3352 | 3 | Ausente |
| claude-resume-active | Presente | Ausente | e9aaf16 | 6af0387 | 3 | Ausente |
| claude-resume-tracked | Presente | .aisy/fixture.txt | bb5e14d | 732bea9 | 3 | Ausente |

Las tres ejecuciones guardaron T01 como completada y T02 como bloqueada en la segunda sesión, con el archivo requerido deliberadamente ausente. T03 quedó pendiente. Los tres worktrees estaban limpios incluso al enumerar ignorados. La retirada sin --force de los dos controles con ausencia esperada de registro devolvió código 0 y eliminó ambos worktrees. La rama de cada caso conservó su commit de resultado. Se conservó el worktree suscrito porque la ausencia del registro era un fallo de la prueba.

En la variante suscrita, el motivo devuelto por la sesión indicó que se denegó la comprobación del directorio de suscripción. En la variante con .aisy versionado, el motivo indicó que no hubo emisión por contener archivos versionados en esa ruta. Las dos explicaciones llegaron a la salida del runner. La variante suscrita incumplió la creación esperada de eventos y las omisiones se hicieron visibles en los motivos mostrados.

**Reintento suscrito.** Un clon nuevo, claude-resume-active-retry, repitió el comando estándar. Guardó T01 en 399f9a0 y T02 en 127c5d8. El runner volvió a devolver código 3 en la segunda sesión, con el worktree limpio, la suscripción presente y ningún archivo versionado bajo .aisy. No se creó el marcador ni hubo eventos. La sesión informó que omitió el registro porque se denegó el acceso al directorio Git común fuera del worktree.

**Sonda de la sesión.** En otro clon suscrito se ejecutó una sesión con el mismo prompt y permisos, cambiando solo la salida a stream-json y añadiendo --verbose. Se comprobó que el runner añadió exactamente una línea de activación. La traza parcial mostró que Claude ejecutó correctamente git ls-files -- .aisy y solicitó Glob sobre .aisy/**/*; el extractor del diagnóstico se interrumpió antes de conservar el resultado de esa consulta. Git sí registró T01 en bc670b1, con el worktree limpio y sin eventos. La traza no basta para atribuir la omisión a una llamada concreta.

**Sonda de Write nativo.** En un cuarto clon suscrito separado, la invocación mínima de Claude con el mismo modo acceptEdits y los mismos permisos creó el marcador y un start v1 de una línea con dos llamadas Write sin errores. Claude devolvió código 0, git status normal quedó vacío y los conjuntos de rutas, hashes SHA-256 y mtimes del Git común coincidieron antes y después. Se comprobó el contenido exacto de ambos archivos. La sonda acredita que Write puede crear eventos dentro del worktree con esos permisos. No valida las comprobaciones previas de la skill ni un cierre real.

T15 queda bloqueada. Los ensayos estándar confirman la igualdad del código de salida, la ausencia de eventos en los controles y la escritura de los resultados en Git. En el caso suscrito, no se puede cotejar exec, el cierre o commit porque la skill no emitió ningún evento. Se conservaron los clones suscritos de los ensayos fallidos.

### T16 · Claude Code interactivo secuencial

1. Crea clones distintos con suscripción y --human-first para los modos default y acceptEdits. Desde la raíz de cada clon inicia claude --permission-mode default o claude --permission-mode acceptEdits. Invoca /aisy-implement-feature, elige solo A y confirma el paso humano tras leer el archivo en ese worktree. Comprueba sus eventos y deja que se registre el bloqueo deliberado.
2. Para provocar stopped en un clon suscrito exclusivo de este caso, usa --human-first. Al llegar a la espera de la tarea humana, confirma desde otra terminal que existe su inicio y que HEAD sigue siendo su base. Crea y prepara en el índice un archivo nuevo de control dentro de ese worktree, ajeno a la tarea. Confirma la acción humana en la sesión. La deriva del índice debe forzar una parada para revisión. Comprueba que HEAD no avanzó para esa tarea y que su cierre stopped, si se emitió, carece de commit. Conserva el clon como evidencia.
3. En otro clon suscrito, deniega una escritura del registro si el runtime la presenta. Permite las operaciones habituales del plan y verifica el desenlace esperado y la ausencia de eventos posteriores de esa sesión. Anota si el modo permite ejercer la denegación. Repite el flujo en un clon sin suscripción y compara las preguntas y permisos observados.

### T17 · Claude Code interactivo paralelo

Crea un clon suscrito con ambos planes en el orden original. Desde su raíz inicia Claude Code, invoca /aisy-implement-feature y elige A y B en paralelo. Comprueba los eventos por separado en los dos worktrees. Verifica que .aisy/execution/ no aparece en el checkout principal y que los pares de cada worker usan el ID de su propio plan. Guarda los resultados incluso si la sesión limita el despacho de workers.

### T18 · Codex CLI interactivo con workspace-write

Prepara dos clones nuevos con el orden original, uno con suscripción y otro sin ella. En cada caso, desde la raíz del clon usa codex --sandbox workspace-write --cd <ruta-absoluta-al-worktree-A>. Invoca $aisy-implement-feature y selecciona A. En el caso suscrito, confirma en la sesión qué herramienta crea los archivos y revisa que los eventos queden en el worktree. Distingue las escrituras normales de Git de cualquier intento de crear los archivos del registro bajo el directorio Git común. Compara los eventos y la interacción del caso sin suscripción. Anota el punto exacto si el sandbox impide una verificación o el commit, sin variar el modo de permisos.

## Pruebas sustitutivas con Codex CLI

Se usó Codex CLI 0.177.4 con workspace-write, sin elevación ni cambios de permisos. Estas comprobaciones sustituyen los reintentos de Claude a petición del usuario. T15–T17 específicos de Claude no se ejecutaron con ese runtime en esta ronda. El ensayo anterior de T15 con Claude permanece documentado como bloqueado por el límite de gasto.

### Runner con tres variantes

En clones desechables independientes se ejecutó el comando del procedimiento de T15 con --runtime codex y --session-timeout 75. El runner advierte que no admite Codex en modo desatendido porque workspace-write no puede escribir el gitdir de un worktree vinculado.

En la primera ejecución, los casos sin suscripción y con suscripción se detuvieron ante una discrepancia entre el título del plan y el encabezado de requirements.md. El caso con .aisy versionado llegó al guardado de la marca de revisión y Git rechazó la creación de .git/worktrees/20261216-prueba-registro-a/index.lock con Permission denied. Conservó únicamente la marca de revisión sin versionar. En las tres variantes seguían ausentes progress.md y el registro.

Se alineó el encabezado de requisitos con el título del plan en clones nuevos. En el segundo ensayo, las tres sesiones agotaron el límite de 75 s en su primera sesión y el runner devolvió código 5. Los HEAD siguieron en los commits iniciales de cada caso. Ninguno creó eventos ni progress.md y los tres worktrees quedaron limpios incluso al enumerar ignorados. El timeout por sí solo no permite atribuir los tres casos a index.lock. La semilla desechable corregida conserva el mismo título en main y en ambos worktrees para evitar además discrepancias durante la importación interactiva.

Un ensayo complementario del runner suscrito con la semilla alineada y --session-timeout 180 devolvió código 3 en la primera sesión. git add no pudo crear .git/worktrees/20261216-prueba-registro-a/index.lock y devolvió Permission denied. HEAD permaneció en d83b0b3. Quedó únicamente la marca Batch review: required sin preparar en el índice. No se inició T01 y no se creó progress.md ni ningún evento.

### Escritura nativa aislada

En un worktree suscrito separado, la sonda codex exec --ephemeral -s workspace-write creó el marcador .aisy/execution/.gitignore y un 0001-start.json v1 usando apply_patch en dos operaciones file_change completadas, en ese orden. Codex devolvió código 0. Se comparó el contenido de ambos archivos y los hashes de todos los archivos del Git común antes y después. Se conservaron los hashes de Git y el estado normal del worktree quedó limpio. Desde el checkout principal del clon, git worktree remove sin --force devolvió código 0 y eliminó el worktree con el registro. Esta sonda acredita la capacidad de escritura y retirada. No prueba el despacho, la suscripción decidida por la skill ni la correlación de un cierre con un commit de resultado.

### T18 · Sesiones interactivas de Codex

La TUI solicitó inicialmente guardar la confianza del proyecto desechable. Se pudo iniciar sin persistir la confianza mediante una tabla inline acotada al worktree exacto, con -c, -s workspace-write y -a never. La primera sesión suscrita reveló que el encabezado corregido solo en la rama del worktree divergía del checkout principal y no pudo verificar la importación en 2b. Los casos definitivos se regeneraron desde la semilla con ambos títulos alineados.

| Caso definitivo | Resultado | Estado verificado al cerrar |
|---|---|---|
| Suscripción activa | Antes de T01, una consulta git log invocada mediante un helper de PowerShell devolvió código 128 y el mensaje fatal: ambiguous argument sobre progress.md. La misma consulta directa con Git externo, sin el helper y con el separador --, devolvió código 0 sobre el worktree preservado. | HEAD d83b0b3, worktree limpio incluso con ignorados, sin progress.md ni eventos. |
| Sin suscripción | Antes de T01, git add para guardar la marca de revisión devolvió Permission denied al crear index.lock en el gitdir del worktree. | HEAD d83b0b3, solo la marca de revisión sin preparar en el índice, sin progress.md ni eventos. |

Los dos casos conservaron workspace-write y terminaron antes del despacho. Quedó sin verificar la emisión de la skill en sesión interactiva, incluida la presencia del evento con suscripción y la ausencia durante una tarea que sí llegue a empezar sin suscripción.

### T18 · Sesiones con la marca de revisión ya registrada

Se prepararon otros dos clones alineados con el commit 783cc88, que añade únicamente la marca de revisión requerida antes del primer lote. Se inició Codex CLI 0.177.4 en modo interactivo con workspace-write y -a never. La confianza quedó limitada a cada invocación por el override de la tabla projects para el worktree de prueba. Se seleccionó únicamente el plan A en secuencial.

| Suscripción | Despacho y resultado de T01 | Registro observado en disco |
|---|---|---|
| Activa | Se despachó al agente después de crear el inicio. La lectura de fixture.txt devolvió FIXTURE_OK y el resultado se escribió en el plan y en progress.md sin commit. | La TUI creó con la herramienta nativa el marcador y luego 0001-start.json. El marcador tiene mtime 21:26:04 UTC y el inicio, 21:26:18 UTC. El inicio es JSON v1 de una línea con plan 20261216-prueba-registro-a, tarea T01, exec 1 y baseline igual a HEAD. La TUI mostró una edición para el cierre stopped con cause permission_denied, pero el fichero de cierre no estaba presente al inspeccionar el disco tras cerrar. |
| Ausente | Se despachó al agente, que obtuvo FIXTURE_OK. Git denegó la creación de index.lock al preparar el resultado. El resultado quedó en el plan y en progress.md sin commit. | No se creó el directorio .aisy/execution ni hubo eventos, aunque T01 llegó a despacharse. |

Los dos casos conservaron HEAD en 783cc88 y el índice vacío. La comparación del conjunto de archivos del directorio Git común, sus hashes SHA-256 y sus tiempos de modificación con precisión de nanosegundos dio resultado idéntico antes y después en cada clon. No se ejecutó ninguna tarea humana. La prueba interactiva confirma la escritura nativa del inicio con suscripción y la ausencia del registro sin ella. No confirma el cierre en disco ni la asociación con un commit de resultado.

## Alcance de la primera entrega

El responsable de la entrega autorizó el 16 de diciembre de 2026 aplazar T15, T16 y T17. La validación de Claude Code y la corrección del fallo de suscripción quedan pendientes en [la issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90). Los ensayos anteriores se conservan como evidencia del fallo.

Para T18 se conserva la prueba interactiva de Codex CLI 0.177.4 con workspace-write. Se verificó la creación nativa del inicio con suscripción, la ausencia de eventos sin suscripción y la integridad del directorio Git. El cierre y su asociación con un commit quedaron pendientes. El funcionamiento observado en Codex no constituye evidencia de compatibilidad con Claude.

## T19 · Ejecución final integrada

Se ejecutaron una vez los cuatro scripts del job Windows de verify.yml y la suite completa del runner sobre el commit 3c067c6. El entorno local usó Git 2.52.0.windows.1, Windows PowerShell 5.1.26100.10248 y Python 3.14.2.

| Comando | Código | Resultado |
|---|---:|---|
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1` | 0 | 40 comprobaciones de observabilidad correctas. |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` | 0 | 59 instalaciones verificadas para Claude y Codex en los perfiles default y ui-ux y en el pack utils. |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` | 0 | 15 skills verificadas en destinos, launchers y comandos públicos. |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` | 0 | Ejemplos v1, esquema, D1–D8, ciclo del worktree y neutralidad nominal verificados. |
| `py -3 -B -m unittest discover -s tools/unattended -p "test_*.py"` | 0 | 38 pruebas correctas en 114,202 s. |

La verificación integrada se ejecutó localmente. Las sesiones reales de Claude siguen aplazadas a la issue #90 y el cierre de Codex no quedó verificado en disco.
