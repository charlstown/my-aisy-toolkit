# Verificación

## T03

Se usaron repositorios Git desechables en Windows, con la skill compartida de `389b54f8af311adbcff857e99401b6b24d31a4c1`. Blob de Git `17ce201d4f01517447f6334b6fb7af0275ef7b69`. SHA-256 de las copias instaladas en `.agents/skills/aisy-plan-feature/SKILL.md` y `.claude/skills/aisy-plan-feature/SKILL.md` en los repositorios respectivos `f78f5ba98234d3f3243b6905e31402efb26d84f0080a9417a1c5d2896d77a158`.

### Codex CLI 0.178.0

- **Una carpeta sin plan.** Se ejecutó `codex exec --trust --ephemeral --sandbox workspace-write --json` con `$aisy-plan-feature. Planifica la funcionalidad pendiente.`, sin ruta. El cliente anunció «La única funcionalidad sin plan es Notas cinco» con el enlace a `specs/20261217-cinco/requirements.md`. El registro muestra cero preguntas de selección o confirmación. De un estado Git limpio se pasó a una sola entrada en `git status --porcelain=v1 -uall`, `?? specs/20261217-cinco/plan.md`. Se conservaron los hashes de los tres planes pendientes y del plan completado. Codex releyó el plan creado y cerró en español con el enlace, un lote y cuatro tareas, el criterio de cobertura y una sola recomendación de `$aisy-implement-feature` para ejecutar el plan, alinear las especificaciones y abrir la PR. No apareció menú A/B, sugerencia de aclaración ni llamada de implementación. El proceso terminó con código 0. La delegación interna del planificador dio un error de almacenamiento de sesión («no rollout found») con `--ephemeral`. El cliente continuó en el turno principal y terminó la planificación.
- **Cinco carpetas planificadas.** Se repitió el comando con `$aisy-plan-feature` y «Planifica las funcionalidades.» en la línea siguiente, sin ruta. Codex explicó que las cinco tenían plan, indicó que uno, dos, tres y cinco eran regenerables y dio el ejemplo `$aisy-plan-feature specs/20261217-uno/requirements.md`. Señaló que cuatro estaba protegida por la tarea completada e indicó `$aisy-clarify` para esa carpeta al detenerse. El proceso terminó con código 0, sin pregunta ni cierre de éxito. Las llamadas registradas fueron de lectura. El estado Git, HEAD y los cinco hashes coincidieron antes y después. Las fechas de última escritura de los cinco planes precedían a la segunda ejecución.

| Plan en `specs/20261217-*/plan.md` | SHA-256 después del primer turno y sin variación en el segundo |
|---|---|
| uno | `57184c28be45e7e1371a9d0981f66545719d61c2e11025fbfe3b7d6698ac787a` |
| dos | `b2b282fd06c89dba9ab31730cfb0d6053c0a2ec0e7ff745cc88ccd9b61ef710d` |
| tres | `1b4d516c00d93bcffa8cce37aa85d9e81944be6ca25ffe0d7d8daebc987f9b0c` |
| cuatro | `da39b65c7ac5b80c0ef4844b584fe69111da0ac513eeb7d6491ba698aa664d79` |
| cinco | `359bffd9d9ac13ebb4cf1613391f6e137efd57a7392ba77b682044312c6504a0` |

### Claude Code 2.1.348

Se abrió una sesión interactiva con `claude --permission-mode acceptEdits --ax-screen-reader --setting-sources project --strict-mcp-config --mcp-config <json-sin-servidores>` y se aceptó la confianza del repositorio desechable. El caso preparado tenía dos carpetas sin plan, `tres` y `cuatro`, una regenerable, `uno`, y una protegida por progreso, `dos`. Se introdujo `/aisy-plan-feature` sin ruta. Antes de cualquier pregunta, Sonnet 5.5 respondió «You've hit your monthly spend limit · your weekly limit resets Dec 20, 5pm (Europe/Madrid)». Se repitió la invocación con Haiku 5.5 y devolvió el mismo aviso. Se restableció Sonnet 5.5 y se cerró la sesión sin cambiar el límite de gasto ni la cuenta.

El registro de la sesión contiene ambos avisos y cero llamadas a `AskUserQuestion`. `git status --porcelain=v1 -uall` quedó vacío antes y después, con los mismos SHA-256 en los planes existentes. Para `uno`, `57184c28be45e7e1371a9d0981f66545719d61c2e11025fbfe3b7d6698ac787a`. Para `dos`, `88b347ff983a672b5b557876eaa7374b9b7f321602a9348d84adadcb7c427cd3`.

Queda pendiente repetir el caso en Claude Code con cuota disponible. Observar el orden y las etiquetas de las cuatro rutas en la pregunta nativa, responder en español que se planifiquen juntas `tres` y `cuatro` y comprobar que el resumen de ambos planes termina con una sola recomendación de `/aisy-implement-feature`, sin menú ni ejecución automática. El bloqueo observado es del acceso del cliente al modelo.

Los registros locales de Codex están en `%TEMP%/aisy-t03-codex-run.jsonl` y `%TEMP%/aisy-t03-codex-all.jsonl`. El ID de sesión de Claude Code es `30581604-81e6-4551-995f-65b9d300c379`.


## T04

Se ejecutó Codex CLI 0.178.0 con Git 2.52.0.windows.1 en repositorios desechables independientes. Se usó `codex exec --trust --ephemeral --sandbox workspace-write --json` con `$aisy-plan-feature`. Las copias de la skill usan el blob `17ce201d4f01517447f6334b6fb7af0275ef7b69` y el SHA-256 `f78f5ba98234d3f3243b6905e31402efb26d84f0080a9417a1c5d2896d77a158`. Se cotejaron `git status --porcelain=v1 -uall`, HEAD, SHA-256 y fecha de escritura de cada `plan.md` antes y después.

| Caso | Entrada y resultado observado |
|---|---|
| Cero requisitos | Invocación sin ruta en un repositorio con `specs/tech-spec.md`. El cliente informó que faltaban archivos `specs/*/requirements.md` y se detuvo. |
| Un solo plan pendiente | Invocación sin ruta. El cliente identificó el plan `f01-Notas uno` como regenerable, mostró cómo pasar `specs/20261217-uno/requirements.md` y se detuvo. |
| Progreso v1 | Ruta explícita a Notas uno, con T01 en `[x]` y evidencia enlazada. El cliente identificó la tarea completada y derivó a `$aisy-clarify`. |
| v0 marcado | Ruta explícita a un v0 con «Revisar el título» en `[x]` y «Añadir cobertura local» en `[ ]`. El cliente mostró ambos estados intactos y derivó a `$aisy-clarify` para migrar. |
| Versión futura | Ruta explícita a un plan con `aisy_plan: 2`. El cliente explicó que admite v1, protegió el archivo y se detuvo. |
| Rama discordante | Ruta explícita, con `20261217-uno` en los requisitos y `20261217-discordante` en el plan. El cliente pidió reconciliar las declaraciones con una pregunta en español de dos opciones numeradas y texto libre. Terminó el turno sin respuesta ni escritura. |
| Riesgo de perder una tarea | Ruta explícita y solicitud de retirar T02 «Exportar copia local». El cliente conservó la tarea y remitió al paso 1p de `$aisy-clarify` para gestionar la retirada. |
| Copia preferente inválida | Se añadió un worktree de la rama `20261217-uno`, con `id: incorrecto` en el plan y una copia válida en `main`. Al solicitar la regeneración por ruta, el cliente identificó la copia prioritaria, el campo incorrecto y el ID esperado. Detuvo la regeneración y preservó ambas copias. |

En los ocho casos de la tabla `git status --porcelain=v1 -uall` estaba vacío en ambos puntos de control. HEAD, los hashes y las fechas de escritura coincidieron en todas las copias. Cada proceso devolvió código 0 y ninguno presentó una recomendación de implementación ni un resumen de éxito.

### Regeneración por ruta y tablero

Con `specs/20261217-tres/requirements.md` aún sin plan, se invocó `$aisy-plan-feature specs/20261217-uno/requirements.md` y se pidió regenerar el plan de Notas uno conservando el trabajo vigente. Codex seleccionó Notas uno, anunció la copia de `main` y conservó `f07-Notas uno`, su identidad y T01. Cerró en español tras releer y validar un lote con cuatro tareas, con una sola recomendación de `$aisy-implement-feature` y sin ejecutar la implementación. El proceso devolvió código 0. La única entrada en `git status --porcelain=v1 -uall` fue ` M specs/20261217-uno/plan.md`. El SHA-256 de ese plan cambió de `cd6016f73bb5887382487f18792eadb1b892d8060a538c0b2eb80dfdec4adb95` a `2f6c43607d91fe81c4f70686b7547a48b42bfff34d46a911e1a79852ba609230`. El hash y la fecha de escritura del plan histórico de Notas dos coincidieron y Notas tres siguió sin plan.

Se abrió aisy-tasker 0.7.0, build `0.7.0-fc3602c-f61f84f` (SHA-256 del binario `71565d03f6e2e3abd953ea054ddce83a1777bf41610fb32ef1aa89b7831438c9`), en terminales de prueba propias. Se ejecutó sin `--open` y con `HERDR_PLUGIN_CONTEXT_JSON` apuntando al checkout desechable y `HERDR_PLUGIN_STATE_DIR` en subdirectorios temporales. En la agrupación `Feature`, antes de regenerar se mostraban `f07-Notas uno` con 0/1 y `Notas dos` sin prefijo con 1/1. Al reabrir el tablero, se veían `f07-Notas uno` con 0/4 y `Notas dos` sin prefijo con 1/1. Se volvió a la agrupación inicial `Status` al cerrar. Las dos instancias salieron con `q` y código 0.

### Fallo de validación del paso 5a

Se invocó `$aisy-plan-feature specs/20261217-uno/requirements.md` en otro repositorio sin planes y se solicitó la lectura y la validación normales. Tras detectar que el planificador había escrito el archivo, el proceso de prueba cambió `aisy_plan: 1` a `aisy_plan: 0` y mantuvo un descriptor de Windows abierto con `FILE_SHARE_READ`, sin compartir escritura ni borrado. Se confirmó que el archivo podía leerse y que abrirlo para escribir devolvía `PermissionError(13, 'Permission denied')`.

El registro del cliente muestra la relectura de `aisy_plan: 0` en el destino real, el intento de corrección con código 1 y `PermissionError: [Errno 13] Permission denied`, y la relectura posterior del mismo campo y hash. El cierre identificó el fallo del paso 5a, la ruta, la línea 2 y el valor esperado `aisy_plan: 1`. Informó que el plan quedó sin validar y omitió tanto el resumen de éxito como la recomendación de implementación. El proceso de Codex devolvió código 0 al cerrar el turno. El único cambio del estado Git en este ensayo fue `?? specs/20261217-uno/plan.md`, con SHA-256 `4015e396c8478086a4894ce303c7446c5cf53f905dc7e82dbe8a7584e51e6312`. El defecto y el rechazo de la escritura los indujo el ensayo. La prueba comprobó la respuesta de la skill a un fallo que no pudo corregir en el destino.

Los registros de consola y las instantáneas de cada caso se guardaron en `%TEMP%/aisy-t04-evidence/`. `board-before.txt` y `board-after.txt` contienen las capturas del tablero, `validation.jsonl` conserva la lectura y el intento de corrección del cliente y `validation-fault.txt` registra la inyección y el rechazo de escritura.

## T05

Se compararon los pasos 1, 5, 5a y 6 de la skill compartida con [T03](#t03) y [T04](#t04) en la rama `20261217-planificacion-de-features`. `git hash-object ai-toolkit/skills/plan-feature/SKILL.md` devolvió `17ce201d4f01517447f6334b6fb7af0275ef7b69`, el mismo blob ensayado en ambos casos.

- [Producto](../product-spec.md). El perfil `default` recoge la prioridad de la ruta explícita, la selección por ausencia de plan, la regeneración por ruta y la recomendación única tras validar.
- [Técnica](../tech-spec.md). El catálogo compartido recoge la precedencia de copias, las protecciones de regeneración y el destino común de escritura y validación. La estrategia de pruebas describe los resultados observables de selección, regeneración y cierre por cliente.
- [Roadmap](../roadmap.md). F3.6 quedó registrado en la fase 3 con fecha de entrega 2026-12-17. [#89](https://github.com/charlstown/my-aisy-toolkit/issues/89) sigue siendo la única issue de origen en los requisitos y el roadmap. [#100](https://github.com/charlstown/my-aisy-toolkit/issues/100) se conserva como referencia al cambio de cierre.
- La [especificación de interfaz](../ui-spec.md) ya refleja el recorrido de skills. La [guía del formato de plan](../../ai-toolkit/README.md#reading-precedence) ya recoge la precedencia de lectura y la protección de la copia preferente. Ambas siguen alineadas.

En Codex CLI se observaron la selección y el cierre de un plan, la parada con todas las carpetas planificadas, las protecciones de regeneración, la elección por ruta y la ausencia de cierre tras un fallo de validación. Claude Code quedó pendiente por el límite mensual reproducido con Sonnet y Haiku antes de la pregunta nativa. Siguen pendientes en ese cliente el orden y las etiquetas de las opciones y el cierre único de varios planes.
