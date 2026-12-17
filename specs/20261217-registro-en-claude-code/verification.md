# Verificación del registro en Claude Code

## T01 · Diagnóstico de la sesión suscrita

El 17 de diciembre de 2026 se reprodujo el caso suscrito de T15 de #86 con Claude Code 2.1.348 y Git 2.52.0.windows.1, sobre la revisión `bdd55ed` del toolkit. La skill instalada en `.claude/skills/aisy-implement-feature/SKILL.md` coincidía con la fuente (SHA-256 `cbdce5ab0cb97ef6696f60af5053281ba7d4ddb5f75414d50460e9a81333c0db`). El runner también coincidía (SHA-256 `30ca1f323fb26cf716423158a6f5a85cc88c1454a0bd189f15ffdd3c88920c6d`).

Se copiaron los archivos de la revisión a una semilla desechable y se instalaron los agentes nativos `tester` y `judge`. Los casos partieron del commit `87325e3` en clones locales independientes, sin remotos, cada uno con el directorio `<git-common-dir>/aisy/execution/` presente. El plan de prueba alineaba su título con los requisitos e incluía `Spec alignment: required` y una tarea final de alineación. Las primeras tareas del plan de prueba eran T01, lectura de `FIXTURE_OK`, T02, bloqueo por un archivo deliberadamente ausente, y T03, espera humana.

### Resultado estándar

Desde el worktree vinculado al plan de prueba se ejecutó:

```powershell
py -3 tools/unattended/aisy_unattended.py --plan specs/20261216-prueba-registro-a/plan.md --runtime claude --max-sessions 4
```

El runner conservó `--permission-prompts none`, `--permission-mode acceptEdits`, la salida `json`, el esquema habitual y `--no-session-persistence`. Git registró la marca de revisión en `06fddb2`, el resultado de T01 en `b106d38` y un ajuste de su bloque en `ad83ce9`. El runner salió con código 5 en la sesión 2 de 4 y mostró «envoltura de Claude inválida». T02 siguió pendiente. El worktree terminó limpio, incluso al enumerar ignorados, `git ls-files -- .aisy` no devolvió entradas y el directorio de suscripción seguía presente. Faltaban tanto el marcador como los eventos. La salida estándar tampoco permitió determinar qué campo de la envoltura falló.

Un reintento estándar en otro clon suscrito salió con código 5 en la sesión 1 de 4. Claude devolvió código 1. HEAD permaneció en `87325e3`, con una modificación sin preparar del plan y sin `.aisy`. El runner descarta la salida de Claude cuando el proceso sale con código distinto de cero, así que este reintento quedó sin causa atribuida.

### Sonda nativa independiente

En otro clon se ejecutó `py -3 -B ../../../probe.py --plan specs/20261216-prueba-registro-a/plan.md --runtime claude --max-sessions 4` desde el mismo tipo de worktree. El adaptador de diagnóstico importó el runner de ese clon, dejó que el runner construyera el prompt y el comando, y cambió solo `--output-format json` por `--output-format stream-json`, con `--verbose`. Conservó el esquema, los permisos, el directorio de trabajo y la entrada estándar. Verificó en ambas sesiones una sola línea exacta `Registro de ejecución: activado`. El primer intento del adaptador generó un `__pycache__` y se detuvo antes del despacho. Se repitió en un clon nuevo con `-B` para suprimir el bytecode.

El extractor correlacionó en orden los bloques `tool_use` y `tool_result` por identificador, incluyendo las respuestas que llegaron después de una llamada concurrente. La sesión 1 tuvo 31 pares completos, dos sobres de resultado y ninguna línea malformada. La sesión 2 tuvo cinco pares completos, un sobre de resultado y ninguna línea malformada. Se conservaron las trazas `probe-session-1.jsonl` y `probe-session-2.jsonl` en el directorio `aisy-t01-ed76bf51541a4265968897b750094250` bajo `%TEMP%`, con rutas personales e identificadores de sesión y de agente sustituidos. El adaptador entregó al runner el último sobre de cada sesión.

| Línea de la sesión 1 | Operación | Respuesta |
|---|---|---|
| 53–54 | `Bash` ejecuta `git rev-parse --git-common-dir`. | Éxito. Devuelve el `.git` del clon, fuera del worktree vinculado. |
| 55, 58 | `Glob` con `pattern: "*"` y `path: "<git-common-dir>/aisy/execution"`. | Primera respuesta de error de herramienta. Devuelve `is_error: true`, «Path is outside allowed working directories». La llamada se deniega automáticamente porque requería aprobación y la sesión no tenía un mecanismo para pedirla. |
| 56, 59 | `Bash` ejecuta `git ls-files -- .aisy` en paralelo con `Glob`. | Éxito, sin salida. |
| 61–70 | El escritor despacha al agente nativo `tester`, que ejecuta `git show HEAD:fixture.txt`. | El agente obtiene `FIXTURE_OK`. |
| 84–85, 92–96 | `Write` sobre `progress.md`, commit de resultado y comprobación de estado. | Escritura y commit `229b0ab` correctos. El worktree queda limpio. |
| 99–102 | Respuesta estructurada final del escritor. | `status: continue`. El motivo incluye «El registro de ejecución se omitió porque se denegó el permiso de lectura de su directorio». |

La comprobación repetida de la suscripción que exige el paso 4 de la skill precedió al fallo. El runner ya había comprobado la presencia del directorio y comunicado la activación. La resolución de la ruta del Git común y la guarda de archivos versionados se completaron. La consulta nativa de existencia fuera del worktree detuvo la emisión antes de que se intentara escribir el marcador o un evento. Tras la consulta, la tarea llegó a commit, pero el motivo de la sesión expuso la incidencia opcional.

En la sesión 2 de la sonda, Claude intentó leer el progreso, inspeccionar `.git` y ambos directorios de registro y consultar el archivo ausente mediante un único `Bash` compuesto. En las líneas 25–27 Claude denegó la llamada con «This Bash command contains multiple operations». El runner recibió `blocked` y salió con código 3. T02 quedó pendiente sin despacho. Este bloqueo de una llamada compuesta es distinto del error de `Glob` de la primera sesión. El worktree siguió limpio, `.aisy` siguió ausente y la suscripción permaneció activa. `git diff --name-only 87325e3 HEAD` solo enumeró `plan.md` y `progress.md` en ambos casos.

La reproducción atribuye la omisión de T01 a la consulta repetida del directorio de suscripción. Quedaron pendientes el bloqueo deliberado tras despachar T02, la correlación de inicios y cierres y su retirada con el worktree, que corresponden al ensayo de extremo a extremo posterior.

## T04 · Señal de suscripción y parada del runner

Se ejecutaron los dos casos enfocados desde la raíz en la revisión `0985929f5bec7dc5c31f72ed40c8b5ca07deb716`, con Python 3.14.2 y Git 2.52.0.windows.1. T03 modificó el archivo de pruebas y T02 modificó la skill. El código compartido del runner quedó fuera de esos cambios.

```powershell
$env:PYTHONDONTWRITEBYTECODE = '1'
py -3 -m unittest discover -s tools/unattended -p "test_*.py" -k test_each_session_receives -k test_blocked_exits_3
```

El comando salió con código 0 y devolvió `Ran 2 tests in 2.007s` y `OK`.

- `test_each_session_receives_the_plan_through_its_runtime_adapter` ejecutó el runner con Git real y procesos de Claude Code y Codex simulados. Al crear y retirar el directorio real de suscripción en el repositorio de prueba, los prompts de Claude Code mostraron cero, una y cero líneas exactas `Registro de ejecución: activado` en tres sesiones consecutivas. Codex conservó cero y una en dos sesiones.
- `test_blocked_exits_3_reports_reason_and_stops` suministró a cada adaptador una respuesta controlada `blocked` con el motivo `falta una decision humana`, seguida de una respuesta disponible `continue`. El runner salió con código 3, mostró el motivo en stdout y se detuvo tras un único despacho en cada adaptador.

La prueba del bloqueo verifica la propagación del motivo recibido. En la sonda nativa de T01, el código 3 correspondió a la denegación del `Bash` compuesto en la segunda sesión, que quedó sin despacho. El ensayo de extremo a extremo posterior debe verificar con la skill actualizada el motivo del bloqueo deliberado por el archivo ausente, la emisión de eventos y el silencio ante fallos del registro opcional.

## T05 · Registro desatendido con Claude Code

El 17 de diciembre de 2026 se ejecutó el caso suscrito de T15 de #86 con Claude Code 2.1.348, Git 2.52.0.windows.1 y Python 3.14.2. Se seleccionó una copia del binario local 2.1.348 mediante el PATH del proceso de ensayo. El toolkit era `297cb8ad7e4de5188bf2032042a2181106476cb9`. La skill instalada en `.claude/skills/aisy-implement-feature/SKILL.md` coincidía con la fuente (SHA-256 `45aeee10cd7f6bf18683f153f9b528465cfa11545b52f66ad2978de73fd2f3ab`). El runner coincidía con el de esa revisión (SHA-256 `30ca1f323fb26cf716423158a6f5a85cc88c1454a0bd189f15ffdd3c88920c6d`).

Se usaron dos clones independientes sin remotos, a partir de la semilla `31f42004cf75911c0801147ecfb9d7ed79a84eb7`, con los agentes nativos `tester` y `judge` instalados. Los dos worktrees vinculados del ensayo partieron con suscripción en `<git-common-dir>/aisy/execution/`. El plan de prueba pedía comprobar `FIXTURE_OK` en la primera tarea, detectar en la segunda que faltaba deliberadamente `fixture-prerequisite.txt` y dejar pendiente la confirmación humana de la tercera.

### Resultado estándar suscrito

```powershell
py -3 tools/unattended/aisy_unattended.py --plan specs/20261216-prueba-registro-a/plan.md --runtime claude --max-sessions 4
```

El runner conservó `--permission-prompts none`, `--permission-mode acceptEdits`, la salida `json`, el esquema habitual y `--no-session-persistence`. Salió con código 5 en la sesión 1 de 4 y mostró «Sesión fallida o resultado inválido; sesiones 1/4: la sesión terminó con código 1». HEAD siguió en el commit base y `.aisy` no existía.

### Captura diagnóstica en un clon independiente

```powershell
py -3 -B ../../../capture.py --plan specs/20261216-prueba-registro-a/plan.md --runtime claude --max-sessions 4
```

El adaptador del directorio desechable `aisy-f03-t05-run-ee00feb5b9b247798f1ec230d685cdcb` bajo `%TEMP%` conservó el comando, el prompt, el directorio de trabajo, el formato JSON y los permisos del runner. Cambió la captura para inspeccionar la respuesta antes de propagar el código. Confirmó una única línea exacta `Registro de ejecución: activado` en el prompt. Claude salió con código 1, stderr vacío y una envoltura con `type: result`, `subtype: success`, `is_error: true` y `num_turns: 1`. El runner salió con código 5. El mensaje exacto de Claude fue:

```text
You've hit your monthly spend limit · raise it at https://claude.ai/settings/usage?from=cc_cli_limit_message · your weekly limit resets Dec 20, 5pm (Europe/Madrid)
```

### Limpieza y escenarios pendientes

Antes de retirar ambos worktrees, `git status --porcelain --ignored --untracked-files=all` y `git ls-files -- .aisy` devolvieron salida vacía y el directorio de suscripción seguía presente. Desde el principal de cada clon, `git worktree remove <ruta>` salió con código 0 sin forzar, la ruta desapareció y se conservaron la suscripción, la punta de la rama del fixture y el blob de `fixture.txt` (`ce6d7f6dc4aa9d11ff8d18c10618fe92b96eb9f7`). La retirada se comprobó en worktrees sin eventos.

En la revisión del 17 de diciembre a las 21:19 (Europe/Madrid), `git worktree list --porcelain` y `Test-Path` confirmaron la retirada del worktree del caso suscrito en ambos clones. `git rev-parse` confirmó la conservación de la punta y el blob, y `Get-FileHash` confirmó los hashes del runner y de la skill instalada en los dos clones. El restablecimiento semanal anunciado seguía pendiente y el mensaje no indicaba cuándo se restablecía el límite mensual. El aumento de cuota requiere modificar la cuenta, fuera de la autorización del ensayo. La revisión se limitó a las evidencias existentes y no abrió sesiones de Claude Code.

El límite mensual bloqueó el ensayo antes de obtener un resultado de tarea. Quedan pendientes los pares reales `completed` y `blocked`, el cotejo de `plan`, `task`, `exec`, base y commit, y la retirada de un worktree con eventos. Tampoco se ejecutaron los controles sin suscripción, con `.aisy` versionado o con denegación del registro opcional. Quedan por comparar sus marcadores y eventos, el resultado y los reintentos de la tarea, el código 3 y el motivo real mostrado. Queda pendiente retirar la suscripción al observar un inicio real en un clon adicional para comprobar el cierre de esa sesión y la ausencia de eventos en la siguiente.

## T07 · Ensayo paralelo en Claude Code

El 17 de diciembre de 2026 se comprobó la disponibilidad del runtime con Claude Code 2.1.352 y Git 2.52.0.windows.1, desde un directorio temporal independiente del repositorio. La revisión de referencia de f03 fue `7835244b2ae17eb77b43e22a6b44810c40463f59`. El SHA-256 de la skill fuente en esa revisión era `45aeee10cd7f6bf18683f153f9b528465cfa11545b52f66ad2978de73fd2f3ab`.

```powershell
claude --print --output-format json --no-session-persistence "Responde solo con AISY_T07_PROBE_OK sin usar herramientas."
```

La sonda salió con código 1. La respuesta JSON indicaba `type: result`, `subtype: success`, `is_error: true` y `num_turns: 1`. Claude Code mostró `You've hit your monthly spend limit` y anunció que el límite semanal se restablece el 20 de diciembre a las 17:00 (Europe/Madrid). También apareció un aviso de cancelación del hook `SessionEnd` en stderr. La respuesta del proveedor identifica el límite mensual y no indica su fecha de restablecimiento.

El límite impidió iniciar los ensayos interactivos de T17. Quedan pendientes las dos series paralelas, la ausencia de eventos del coordinador, los controles de marcador y rutas, la integridad del directorio Git común y la retirada de los worktrees con eventos. La sonda comprobó el acceso al runtime y se ejecutó antes de instalar la skill en los proyectos de prueba. T16 queda aplazada en la [issue #105](https://github.com/charlstown/my-aisy-toolkit/issues/105) por indicación expresa de la persona responsable.

En el único reintento de T07 se ejecutó el mismo comando una vez desde otro directorio temporal, con la misma cuenta y permisos habituales. Volvió a salir con código 1. El JSON repitió `is_error: true`, `num_turns: 1` y `You've hit your monthly spend limit`. El ensayo interactivo de T17 quedó sin iniciar.

## T10 · Alineación de las especificaciones

Se contrastó la entrega en `f35cc5d` con `ae483a8` y con el [inventario de especificaciones](requirements.md#spec-impact).

| Documento | Resultado |
|---|---|
| [Especificación de producto](../product-spec.md#unattended-execution-optional) | Describe la activación por sesión en Claude Code desatendido, el momento efectivo de la baja y el motivo visible si la tarea requiere intervención. |
| [Especificación técnica](../tech-spec.md) | La sección del ejecutor desatendido y ADR-019 distinguen la comprobación del runner de las guardas que aplica la skill en el worktree. La estrategia de pruebas recoge qué verifican los adaptadores simulados, la traza nativa del diagnóstico y las sesiones reales aplazadas. |
| [Contrato del registro v1](../../ai-toolkit/README.md#registro-de-ejecución-v1) | Documenta la validez de la señal durante la sesión, la baja en la siguiente sesión y el tratamiento silencioso de las incidencias opcionales. Se conservan el esquema de eventos, los puntos de emisión y las reglas de lectura. |
| [Roadmap](../roadmap.md) | Los requisitos identifican F3.7 y la [issue #90](https://github.com/charlstown/my-aisy-toolkit/issues/90). Ni el ID ni la URL figuran en el roadmap versionado de la rama o de `ae483a8`. La fila existe en una edición local del checkout principal ajena a la rama. Su estado queda pendiente de que esa fila se incorpore al roadmap versionado. |
| [Runner](../../tools/unattended/aisy_unattended.py) y [catálogo](../../catalog.yaml) | Ya eran compatibles con la corrección. El runner ya comprueba la suscripción antes de lanzar cada sesión y propaga el resultado estructurado. El catálogo conserva el artefacto compartido de la skill. El cambio funcional reside en esa skill y la cobertura del runner se amplió en su archivo de pruebas. |

La [traza nativa de T01](#t01--diagnóstico-de-la-sesión-suscrita) acredita la denegación de la segunda consulta en la versión anterior de la skill. Las [pruebas enfocadas](#t04--señal-de-suscripción-y-parada-del-runner) verifican la señal del runner y la propagación de un bloqueo con respuestas controladas. Las [sondas de T05](#t05--registro-desatendido-con-claude-code) y [T07](#t07--ensayo-paralelo-en-claude-code) acreditan el límite mensual que impidió comenzar los ensayos de la corrección. T16 se aplazó en [#105](https://github.com/charlstown/my-aisy-toolkit/issues/105). T15, T17, los escenarios del juez de #92 y la publicación de sus resultados se aplazaron en [#106](https://github.com/charlstown/my-aisy-toolkit/issues/106).

`verify-execution-record.ps1` pasó con código 0, incluida la comprobación de neutralidad del contrato. Se comprobaron los 11 enlaces locales de esta sección y `git diff --check` terminó con código 0.
