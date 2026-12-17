# f01-Alinear las especificaciones al final de cada feature y limpiar sus planes y worktrees
Feature Branch: 20261217-alinear-las-especificaciones-al
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/98
Roadmap Item: F3.5

Created: 2026-12-17

Status: Draft

Input: User description:

> ## Problema
>
> Para preparar la PR #97, la limpieza pidió seleccionar carpetas, confirmar el borrado y decidir si cerrar la fase. Además, reconstruyó la aprobación de ocho lotes y lanzó tres revisores de documentación. Las entregas ya estaban integradas. El usuario tuvo que intervenir varias veces para obtener una PR de mantenimiento.
>
> ## Comportamiento solicitado
>
> Al invocar `$aisy-clean-feature`, localizar los `specs/*/plan.md` de la rama de integración y leer una vez las tareas de cada plan. Si todas están completadas o marcadas como omitidas (skip), retirar la carpeta en la rama de limpieza. Agrupar las retiradas en una única PR `chore:`.
>
> ## Criterios de aceptación
>
> - [ ] Descubrir las carpetas en la revisión actualizada de la rama de integración. Para un plan v1, basta comprobar que contiene al menos una tarea identificada y que todas están en `[x]` o `[-]`. Una nota con checkbox no cuenta como tarea.
> - [ ] Mantener las carpetas con tareas pendientes o bloqueadas, vacías o cuyo formato no se pueda interpretar. Informar de las omitidas y continuar con las demás.
> - [ ] Admitir como máximo una confirmación opcional para todo el conjunto, justo antes del borrado. Mostrar las carpetas y los worktrees asociados y pedir una sola confirmación. Si se confirma, continuar hasta abrir la PR sin más interacción. Si se rechaza, conservarlas. Omitir los pasos de selección individual y la pregunta sobre el cierre de fase.
> - [ ] Resolver la elegibilidad con la lectura de los estados del plan integrado. El resultado depende de una condición mecánica que puede comprobarse directamente. Ejecutar el recorrido ordinario con cero despachos a jueces, revisores o agentes de auditoría y sin reconstruir el historial de rondas. Conservar la trazabilidad de las entregas y el seguimiento de verificaciones aplazadas.
> - [ ] Abrir una sola PR `chore:` contra la rama de integración con las carpetas retiradas y las omitidas, si las hay. Si no hay nada que limpiar, terminar sin abrir PR. Preservar el trabajo local ajeno.
> - [ ] Probar con un plan con todas las tareas completadas, otro con tareas completadas y omitidas, otro con todas omitidas y otro bloqueado. Una invocación debe retirar los tres primeros, conservar el bloqueado y abrir una PR, con cero agentes auxiliares y como máximo una confirmación conjunta.
>
> ### Alineación al terminar la feature
>
> - [ ] `aisy-plan-feature` incluye siempre, como última tarea del último lote de cada plan, alinear las especificaciones con los cambios realmente implementados. El responsable de esa tarea contrasta el resultado con `specs/product-spec.md`, `specs/tech-spec.md`, el ítem vinculado de `specs/roadmap.md` y cualquier otra especificación afectada. Si un documento ya refleja el cambio o el plan carece de ítem vinculado, basta indicarlo en la evidencia.
> - [ ] Ejecutar esa tarea en la rama de la feature antes de abrir su PR. La PR de funcionalidad incluye las actualizaciones de contenido y del roadmap que correspondan, de modo que al fusionarla las especificaciones ya describen lo entregado.
>
> ### Limpieza de planes y worktrees
>
> - [ ] Limitar `aisy-clean-feature` a retirar los planes completados y los worktrees locales usados para ejecutarlos. La PR `chore:` contiene solo las eliminaciones de las carpetas de los planes. La limpieza deja fuera la alineación de contenido, las modificaciones del roadmap y el cierre de fases.
> - [ ] Identificar cada worktree asociado por la rama declarada del plan y el registro de Git. Retirar los worktrees de las features completadas, conservar la copia principal y los worktrees de otras features, y preservar cualquier trabajo local sin guardar. Si se usa confirmación, mostrar planes y worktrees en la misma lista.
> - [ ] Verificar el recorrido completo con una feature que cambie el producto, un contrato técnico y un ítem del roadmap. Tras fusionar su PR, los tres documentos deben reflejar la entrega. Tras ejecutar la limpieza, el worktree de esa feature debe desaparecer de `git worktree list` y el diff de la PR de limpieza debe limitarse a las carpetas de planes retiradas.
>
> La retirada de planes en el repositorio y la actualización de un tablero de Herdr ya abierto son problemas distintos. El segundo tiene seguimiento en charlstown/aisy-tasker#22.

## User Scenarios & Testing (mandatory)

### User Story 1 - Limpiar en una sola PR los planes integrados que han terminado (Priority: P1)

Quien mantiene el repositorio invoca `$aisy-clean-feature` una vez y obtiene una PR de mantenimiento. Puede identificar qué carpetas se han retirado y por qué se han conservado las demás.

Why this priority: La limpieza de la PR #97 exigió varias intervenciones y repitió revisiones sobre trabajo ya integrado.

Independent Test: Ejecutar una limpieza sobre cuatro planes v1 integrados con los estados descritos en el primer escenario. Observar el diff, el cuerpo de la PR, las preguntas y los despachos de agentes de esa invocación.

Acceptance Scenarios:

1. Dados un plan con todas sus tareas completadas, otro con completadas y omitidas, otro con todas omitidas y otro bloqueado, cuando se ejecuta la limpieza, se retiran los tres primeros y se conserva el cuarto. Se abre una sola PR `chore:` contra la rama de integración que identifica las cuatro carpetas y sus resultados. El recorrido utiliza cero agentes auxiliares y como máximo una confirmación conjunta.
2. Dada una limpieza que pide confirmación, cuando se presenta el conjunto justo antes de retirarlo, se muestran juntos las carpetas y sus worktrees asociados. Si se rechaza, ambos se conservan. Si se acepta, el flujo ordinario continúa hasta abrir la PR sin nuevas preguntas.
3. Dada una revisión integrada sin carpetas elegibles, cuando se ejecuta la limpieza, termina sin abrir PR e informa de las carpetas omitidas, si las hay.
4. Dado un plan elegible con tareas omitidas, cuando el usuario pide limpiarlo, puede elegir entre abrir una issue con esas tareas antes de retirar el plan o retirarlo directamente. Una tarea todavía pendiente o bloqueada impide limpiar ese plan, aunque otras se hayan omitido.

### User Story 2 - Entregar las especificaciones junto con la funcionalidad (Priority: P1)

Quien entrega una feature revisa el resultado implementado en la última tarea del último lote. Así, quien revisa la PR de funcionalidad puede examinar tanto el cambio como las especificaciones que lo describen.

Why this priority: La actualización debe llegar a la rama de integración con la propia entrega para que una limpieza posterior pueda limitarse a retirar sus artefactos.

Independent Test: Seguir una feature que cambie el producto, un contrato técnico y un ítem vinculado del roadmap, desde su plan hasta la limpieza de su worktree local.

Acceptance Scenarios:

1. Dada esa feature, su worktree se conserva durante la revisión de la PR. Al fusionarla, GitHub cierra la issue vinculada y `product-spec.md`, `tech-spec.md` y la fila vinculada del roadmap ya reflejan lo entregado. Al ejecutar después la limpieza, su worktree local limpio desaparece de `git worktree list` y el diff de la PR de mantenimiento solo contiene eliminaciones bajo las carpetas de los planes retirados.
2. Dado un documento que ya describe el resultado o un plan sin ítem vinculado, cuando termina la tarea final, su evidencia identifica respectivamente el documento revisado o la ausencia del vínculo.
3. Dada una sola carpeta de feature con `requirements.md` bajo `specs/`, al invocar `$aisy-plan-feature` sin ruta, el agente lee ese archivo y continúa con la planificación sin preguntar qué feature elegir, incluso si todavía no existe `plan.md`.
4. Dados dos planes nuevos en un proyecto sin numeración previa, al planificar primero «Acceso» y después «Informes», la vista Feature de aisy-tasker muestra `f01-Acceso` y `f02-Informes`. Al regenerar «Acceso», sigue figurando como `f01-Acceso`.

## Edge Cases

- Un plan v1 con casillas en notas y ninguna tarea identificada se conserva. Una casilla pendiente en una nota tampoco bloquea un plan cuyas tareas identificadas han terminado.
- Un plan con tareas pendientes, bloqueadas, vacío o ilegible se conserva. La limpieza informa del motivo y continúa con las demás carpetas.
- Si la copia de trabajo local y la rama de integración muestran estados distintos, para seleccionar las carpetas cuentan las tareas de la revisión integrada actualizada.
- Si el worktree asociado contiene cambios locales, la limpieza muestra su ruta y enumera los archivos afectados. El usuario puede retirar solo la carpeta del plan integrado y conservar el worktree, o autorizar expresamente que también se retire ese worktree y se descarten los cambios indicados.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `aisy-plan-feature` debe incluir en cada plan, como última tarea de su último lote, contrastar los cambios realmente implementados con las especificaciones de producto y técnica, el ítem de roadmap vinculado y cualquier otra especificación afectada.
- FR-002: El responsable debe ejecutar esa tarea en la rama de la feature antes de abrir la PR de funcionalidad e incluir en ella las actualizaciones que correspondan. Basta dejar evidencia de los documentos ya alineados y de la ausencia de ítem cuando proceda. Al abrir la PR, `aisy-implement-feature` conserva el worktree para la revisión e incluye una referencia de cierre a la issue vinculada, si existe. GitHub cierra esa issue al fusionar la PR.
- FR-003: `aisy-clean-feature` debe descubrir los `specs/*/plan.md` en la revisión actualizada de la rama de integración y leer una sola vez las tareas de cada plan. En v1 es elegible el plan interpretable con al menos una tarea identificada y todas sus tareas en `[x]` o `[-]`, aplicando la normalización vigente de `[X]`. Las notas con casillas se excluyen del recuento.
- FR-004: La limpieza debe conservar las carpetas no elegibles, informar del motivo de cada omisión y continuar con las demás. Debe resolver la elegibilidad por los estados integrados, con cero despachos a agentes auxiliares y sin reconstruir el historial de rondas. Para un plan elegible con tareas en `[-]`, puede proponer abrir una issue de seguimiento con lo omitido. Solo la abre si el usuario elige esa opción. El usuario también puede retirar el plan directamente.
- FR-005: La limpieza admite como máximo una confirmación conjunta, justo antes del borrado. La propuesta muestra las carpetas y sus worktrees asociados e incluye, cuando corresponda, las opciones sobre las tareas omitidas y los archivos con cambios locales. Un rechazo conserva el conjunto. La aceptación permite ejecutar las opciones elegidas sin preguntas posteriores.
- FR-006: Después de la fusión, la limpieza identifica los worktrees de ejecución mediante la rama declarada del plan y el registro de Git. Retira los worktrees limpios de los planes elegibles y conserva la copia principal y los worktrees ajenos. La autorización para retirar la carpeta de un plan solo se extiende a descartar los cambios locales de su worktree si el usuario lo elige expresamente tras ver los archivos afectados.
- FR-007: Las carpetas deben retirarse en la rama de limpieza y agruparse en una única PR con título `chore:` contra la rama de integración. Su diff debe contener exclusivamente eliminaciones dentro de las carpetas retiradas y su descripción debe identificar las retiradas y las omitidas. Si no hay nada que retirar, la invocación termina sin PR. La alineación de contenido, las modificaciones del roadmap y el cierre de fases quedan fuera de esta operación.
- FR-008: Al invocar `aisy-plan-feature` sin ruta, el agente debe usar automáticamente el único `specs/*/requirements.md` que encuentre, sin pedir selección ni confirmación. Si encuentra varios, debe preguntar cuál usar. Si no encuentra ninguno, debe informarlo y terminar. Una ruta explícita tiene prioridad.
- FR-009: `aisy-plan-feature` debe escribir el título visible de cada feature en el campo YAML `title` del plan y en su encabezado `# Plan · …` con el formato `fNN-<nombre de la feature>`. Para cada plan nuevo se asigna el número siguiente al mayor de los planes presentes en el proyecto, empezando en `f01` y usando al menos dos dígitos. Al regenerar un plan se conserva su número y se escribe el prefijo una sola vez. El nombre conserva los espacios, acentos y puntuación del título de los requisitos. El ID canónico, la rama, la carpeta y los enlaces entre planes siguen usando el contrato v1. Los planes históricos sin prefijo siguen siendo legibles.
- FR-010: En modo interactivo, `aisy-implement-feature` debe seleccionar automáticamente el único plan ejecutable o finalizable tras el descubrimiento y la clasificación, sin pedir selección ni confirmación. Si hay varios, debe pedir la selección. Si no hay ninguno, debe explicar por qué y terminar. La selección automática conserva los controles de dependencias, revisión, recuperación y publicación.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: En el recorrido de cuatro planes de la historia 1 se retiran exactamente tres carpetas, se conserva la bloqueada y se abre una PR, con cero despachos auxiliares y como máximo una confirmación.
- SC-002: En el recorrido completo de la historia 2, los tres documentos reflejan la entrega en la revisión fusionada de la PR de funcionalidad antes de iniciar la limpieza.
- SC-003: Después de la limpieza, el worktree asociado que era seguro retirar ya no figura en el registro de Git. La copia principal, los worktrees de otras features y el trabajo local ajeno se conservan. Cada entrada del diff de la PR de mantenimiento es una eliminación dentro de una carpeta retirada.
- SC-004: Tras retirar un plan, la PR de funcionalidad permite consultar la entrega. Si el usuario eligió dar seguimiento a las tareas omitidas, estas figuran en la issue creada antes de retirar el plan. Si eligió la retirada directa, la limpieza termina sin crear esa issue.
- SC-005: Al abrir los dos planes del escenario 4 en aisy-tasker, cada grupo de la vista Feature muestra el título numerado que se lee de su `plan.md`. Sus tareas siguen agrupadas por el ID canónico de cada plan.

## Assumptions

- El recorrido de entrega y limpieza de la issue utiliza un repositorio Git con rama de integración y publicación por PR. La actualización de un tablero de Herdr ya abierto tiene seguimiento separado en `charlstown/aisy-tasker#22`.

## Existing Behavior & Coverage

- En aisy-tasker, `src/plans/parser.rs` lee el campo YAML `title`. En `src/app/board.rs` la vista Feature muestra `plan.title` y agrupa por ID. El contrato actual de `ai-toolkit/README.md` exige que el título coincida literalmente con el encabezado de los requisitos. La generación y su validación deben admitir el prefijo aunque ese encabezado aún no lo incluya.

- `ai-toolkit/skills/clean-feature/SKILL.md`, paso 0, ya distingue tareas v1 y notas, interpreta `[-]`, normaliza `[X]` y admite lectura de planes v0 cuando puede interpretarlos. El criterio de completitud v1 también figura en `ai-toolkit/README.md`. El cambio afecta al origen de la lectura y a los pasos posteriores, que hoy seleccionan carpetas, auditan entregas, verifican aprobaciones, alinean documentos y gestionan issues y fases.
- `ai-toolkit/skills/plan-feature/SKILL.md` ya valida lotes y tareas e identifica comprobaciones que deben aplazarse. Falta exigir la tarea final de alineación. El paso 1 pide elegir el archivo de requisitos siempre que se omite la ruta, incluso cuando solo hay uno. `ai-toolkit/skills/implement-feature/SKILL.md`, pasos 5b y 5c, mantiene abierta la issue para la limpieza y contempla retirar el worktree aislado al verificar la publicación. El modelo de consumidores de `ai-toolkit/skills/roadmap/SKILL.md` todavía atribuye a la limpieza el marcado de la entrega y la pregunta de cierre de fase.
- En `tools/unattended/test_aisy_unattended.py`, `UnverifiedDoneTests.test_pending_task`, `test_blocked_task` y `test_completion_not_committed` comprueban que el ejecutor desatendido rechaza un resultado de finalización con una tarea pendiente, bloqueada o completada solo en la copia de trabajo. Son pruebas del ejecutor.
- La inspección fue estática. La CI de `.github/workflows/verify.yml` comprueba instalación, prefijos, observabilidad y registro de ejecución. En el alcance revisado no se encontró un escenario que ejecute la limpieza conjunta ni el recorrido de ambas PR. No se ejecutaron pruebas.
- Como precedente de trazabilidad, la PR #97 referencia las entregas #91, #93, #94 y #95 y la verificación aplazada #90. La sección de estrategia de pruebas de `specs/tech-spec.md` conserva el alcance pendiente.

## Spec impact

- ``specs/product-spec.md#`default` profile``: actualizar las responsabilidades de planificación, entrega y limpieza del catálogo.
- `specs/product-spec.md#Ejecución interactiva de planes`: reflejar cuándo se alinea la documentación en las entregas por PR y cuándo se retira el worktree de ejecución.
- ``specs/tech-spec.md#`ai-toolkit/skills/` — Shared skill catalog``: recoger la tarea final del plan y la elegibilidad mecánica de la limpieza en lote.
- `specs/tech-spec.md#🔄 Integration Mapping`: documentar el cierre de la issue al fusionar la PR de funcionalidad y la creación opcional de una issue para las tareas omitidas al limpiar el plan.
- `specs/tech-spec.md#ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery`: situar la alineación en la entrega y documentar la responsabilidad de retirar los worktrees con seguridad.
- `` specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md` ``: delimitar la comprobación de aprobaciones por lote para que la limpieza no la reconstruya.
- `specs/tech-spec.md#🧪 Testing Strategy`: recoger los recorridos de aceptación de entrega y limpieza conjunta.
