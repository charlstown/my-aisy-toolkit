# Estado fiable y evidencia en implement-feature
Feature Branch: 005-estado-fiable-y-evidencia-en-implement-feature

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b2-implement-fiable (T20, T21, T22, T23, T24, T25)

## User Scenarios & Testing (mandatory)

### User Story 1 - Conservar el progreso en la rama del plan (Priority: P1)

Como responsable de una feature, quiero que el plan y los cambios de cada tarea queden registrados juntos en su rama para que un bloqueo posterior conserve el trabajo realizado y su contexto.

Why this priority: El progreso de todo un lote puede perderse hoy si una tarea se bloquea antes del commit del lote.

Independent Test: Partir de una carpeta de feature aún sin commit, completar la primera tarea y agotar el reintento de la segunda dentro del mismo lote. Inspeccionar el historial de la rama y el worktree al detenerse la ejecución.

Acceptance Scenarios:

1. Dada una carpeta de feature con cambios locales ausentes de `HEAD`, cuando comienza la ejecución, el worktree contiene y registra la versión de la carpeta que se seleccionó, y la copia del árbol principal permanece intacta.
2. Dada una tarea completada seguida de otra bloqueada tras el reintento, cuando termina la ejecución, el historial contiene un commit por cada resultado con el cambio de estado y el trabajo de su tarea. El worktree queda disponible con el motivo del bloqueo.
3. Dados dos planes que se ejecutan en paralelo, cuando sus agentes devuelven un resultado, el worker de cada plan actualiza únicamente el `plan.md` del worktree que tiene asignado.
4. Dado un worktree con la misma feature ya registrada y con progreso distinto del árbol principal, cuando se reanuda, se usa el contenido del worktree y se informa de la divergencia. Si la importación quedó incompleta y no puede verificarse, se detiene la ejecución para reconciliar las copias.

### User Story 2 - Completar con evidencia y reanudar en orden (Priority: P1)

Como persona que revisa o retoma una ejecución, quiero poder comprobar la evidencia de cada tarea completada y volver al primer punto pendiente para mantener el orden previsto.

Why this priority: Un estado de completitud fiable permite distinguir el trabajo verificable del que todavía requiere intervención.

Independent Test: Revisar el estado de una tarea cuando su agente declara haber terminado sin aportar evidencia y relanzar el plan tras registrar un bloqueo definitivo.

Acceptance Scenarios:

1. Dada una tarea cuyo agente declara que ha terminado sin evidencia verificable, cuando se evalúa el resultado, se usa el reintento de la tarea para corregir el informe. Si aporta un resultado satisfactorio con evidencia válida, se registra `[x]` con `Evidence`. Si el informe sigue sin ser verificable al agotar el reintento, se registra `[blocked]` con su motivo.
2. Dada una tarea `@human`, cuando la persona confirma que ejecutó el paso indicado, el orquestador registra esa confirmación como evidencia.
3. Dado un worktree cuyo plan contiene una tarea `[blocked]` antes de una tarea `[ ]`, cuando se reanuda la ejecución, el orquestador lee ese plan y atiende primero el bloqueo, aunque la copia del árbol principal muestre otro estado.
4. Dado que una ejecución se detuvo con el plan editado y el commit de la tarea pendiente, cuando se reanuda en el mismo worktree, el orquestador comprueba el trabajo y su evidencia. Si coinciden, reintenta el commit sin repetir la tarea. Si hay dudas, pide revisión antes de avanzar.

### User Story 3 - Ejecutar el plan con sus metadatos declarados (Priority: P2)

Como responsable de una feature, quiero que la ejecución use la rama y dependencias declaradas y que cada agente reciba el contexto de su tarea. Al revisar la PR, quiero que el issue siga disponible hasta la auditoría de cierre.

Why this priority: La ejecución debe respetar el plan que se revisó y conservar la trazabilidad hasta `clean-feature`.

Independent Test: Ejecutar un plan cuyo nombre de carpeta difiera de `branch` y cuyas dependencias consten en `depends_on`. Inspeccionar un despacho de tarea y comprobar el estado del issue tras abrir la PR.

Acceptance Scenarios:

1. Dado un plan con `branch` y `depends_on` declarados, cuando el orquestador prepara la ejecución, usa esa rama y toma las dependencias entre planes del frontmatter.
2. Dado un plan con varias tareas, cuando se despacha una de ellas, su agente recibe el frontmatter, el contexto del plan, el bloque de la tarea y la ruta de `requirements.md`.
3. Dados un plan completo y un issue vinculado abierto, cuando `implement-feature` abre la PR, el issue sigue abierto para la auditoría de `clean-feature`.
4. Dados varios planes seleccionados y una dependencia ausente, bloqueada o en ciclo, cuando se prepara la ejecución, se informa qué dependencia impide comenzar cada plan afectado y se ejecutan los planes independientes.

## Edge Cases

- Si un plan solo tiene tareas `[blocked]` entre sus tareas pendientes, sigue siendo seleccionable para reanudar.
- Si Git rechaza la retirada de un worktree con cambios locales, se conserva el worktree y se informa del motivo.
- Si un plan carece de los metadatos de v1, su tratamiento sigue el contrato de la feature 004.
- Si falla un commit después de editar el plan o la ejecución se interrumpe antes de registrarlo, el worktree conserva los cambios para la reanudación.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `implement-feature` DEBE preparar la carpeta de la feature en el worktree de su rama y registrarla allí antes de ejecutar la primera tarea. Esto incluye los archivos del plan que estén pendientes de commit. La copia del árbol principal queda congelada durante la ejecución. Si el worktree existe y ya contiene la feature registrada, su copia es la referencia para reanudar y se informa de cualquier divergencia respecto del origen. Si la importación está incompleta o no se puede acreditar que la copia corresponde a la feature seleccionada, DEBE detenerse para reconciliarla sin sobrescribir los archivos existentes.
- FR-002: `implement-feature` DEBE asignar las escrituras de estado al orquestador en modo secuencial y al worker del plan en modo paralelo. Los agentes de tarea solo devuelven su resultado para que ese responsable lo registre. En paralelo, el orquestador principal se limita a recopilar los resúmenes.
- FR-003: Al resolver una tarea, `implement-feature` DEBE limitar los cambios de `plan.md` a su bloque y crear un commit con esos cambios y los cambios de la tarea. El mensaje sigue `{tipo}: {id del plan} {ID de tarea} {título}`. Si se agota el reintento de la tarea, el commit registra también `[blocked]` y su motivo. Si el commit falla o queda pendiente tras una interrupción, `implement-feature` DEBE conservar el worktree y los cambios. Al reanudar, DEBE comprobar si el resultado ya quedó en el historial y, si falta el commit, verificar el trabajo y la evidencia disponibles. Si el resultado es coherente, DEBE reintentar el mismo commit sin volver a ejecutar la tarea. Si es ambiguo, DEBE detenerse y pedir revisión. Solo puede avanzar una vez registrado el resultado.
- FR-004: `implement-feature` DEBE conservar el worktree si termina con tareas bloqueadas. Cuando proceda retirarlo, DEBE usar `git worktree remove` sin `--force`.
- FR-005: El agente de tarea DEBE devolver `STATUS:` y `EVIDENCE:`. El escritor del plan solo PUEDE marcar `[x]` cuando el estado indica un resultado satisfactorio y puede registrar como `Evidence` el comando ejecutado con su código de salida, un enlace a un artefacto de la carpeta de la feature o, para una tarea `@human`, la confirmación de la persona responsable. Cuando falta un estado válido o la evidencia es insuficiente, DEBE dedicar el reintento disponible a corregir el informe y aprovechar el trabajo ya verificable. Si se agota el reintento sin un resultado verificable, DEBE registrar `[blocked]` y el motivo conforme a FR-003.
- FR-006: Para descubrir y reanudar planes, `implement-feature` DEBE leer la copia de su worktree cuando exista. Al reanudar, primero DEBE resolver cualquier resultado cuyo commit haya quedado pendiente. Luego DEBE contar `[ ]` y `[blocked]` como pendientes y comenzar por la primera tarea en uno de esos estados según el orden del archivo.
- FR-007: `implement-feature` DEBE usar `branch` para resolver la rama y `depends_on` para las dependencias entre planes, según el contrato 004. Ante una dependencia ausente, bloqueada o en ciclo, DEBE informar el problema y detener únicamente los planes afectados. Los planes independientes pueden continuar.
- FR-008: En ambos modos, el contexto del plan remitido a cada agente de tarea DEBE limitarse al frontmatter, el contexto de cabecera y el bloque de la tarea que se le asigna. El despacho incluye la ruta de `requirements.md` y el directorio de trabajo.
- FR-009: En la finalización de ambos modos, `implement-feature` DEBE dejar abierto el issue vinculado y reservar su cierre a `clean-feature`. La finalización ya no busca el patrón `> GitHub: #N`. La PR sigue la convención vigente del repositorio.

### Key Entities

- Plan de ejecución. Artefacto `plan.md` cuyo estado editable reside en el worktree de la rama que declara y usa el contrato de la feature 004.
- Tarea. Unidad identificada del plan cuyo resultado se registra con evidencia o con un motivo de bloqueo, y cuyo cambio queda en un commit.
- Issue asociado. Referencia de seguimiento cuyo cierre corresponde a `clean-feature` tras su auditoría.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: En una ejecución que se bloquea a mitad de lote, `git log` y `plan.md` permiten comprobar el resultado persistido de cada tarea atendida y la copia de origen mantiene su estado inicial.
- SC-002: En el plan resultante, cada nueva tarea marcada `[x]` tiene su evidencia y cada nuevo bloqueo definitivo tiene motivo. Al relanzar, se atiende la primera tarea pendiente del plan en el worktree.
- SC-003: La rama y las dependencias que utiliza la ejecución coinciden con las declaradas en el plan. El contexto del despacho se puede atribuir a una sola tarea.
- SC-004: Una PR abierta por `implement-feature` deja el issue correspondiente abierto y disponible para que lo gestione `clean-feature`.

## Assumptions

- La feature 004 define el frontmatter, los IDs, los estados y las reglas de las sublíneas. Sus decisiones de formato y compatibilidad se reutilizan aquí.
- Se conservan el reintento vigente ante un bloqueo, la intervención humana en `@human` y la ejecución secuencial o paralela con un worktree por plan.
- La memoria entre tareas que propone T9 pertenece a la feature 007. Este bloque prepara el contexto de cada despacho.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/implement-feature/SKILL.md`, pasos 0 a 5, hoy busca solo `[ ]`, infiere dependencias de las rutas y referencias, deriva la rama del nombre de carpeta, permite actualizaciones de estado desde el orquestador y el worker, pasa las primeras 40 líneas del plan, acepta declaraciones de completitud, hace commits por lote e instruye retirar worktrees con `--force` y cerrar el issue en la finalización. `ai-toolkit/skills/plan-feature/SKILL.md` genera `plan.md` junto a `requirements.md`, cuyos ejemplos 001 y 003 usan `Source Issue:`. `ai-toolkit/skills/clean-feature/SKILL.md`, paso 6.5, incluye el cierre del issue. En la feature 001, `plan.md` da por completada la verificación del catálogo y `verification.md` registra una verificación parcial.
- Related coverage: `.github/workflows/verify.yml` ejecuta `verify-observability.ps1`, `verify-aisy-install-matrix.ps1` y `verify-aisy-prefix.ps1`. Cubren observabilidad, instalación nativa y prefijos y rutas del catálogo. En el alcance inspeccionado, la ejecución, persistencia y reanudación de `implement-feature` se verifican manualmente.
- Inspection limits: Se inspeccionaron las instrucciones, los ejemplos y la configuración de CI en el worktree. Queda por comprobar el comportamiento de ejecución en una sesión real de Claude Code o Codex.
