# Profundidad de aclaración y elección del siguiente paso
Feature Branch: 20261220-profundidad-de-aisy-clarify
Roadmap Item: F3.12

Created: 2026-12-20

Status: Draft

Input: User description: "Elegir cuántos puntos de un documento aclarar y qué hacer con los menores. Cuando una skill ofrezca varias formas de continuar, elegir el siguiente paso con la herramienta de preguntas. Al terminar aisy-specify-feature, ofrecer aclarar (recomendado), planificar o especificar otra feature."

Esta especificación reúne la profundidad de `aisy-clarify` (F3.12) y la elección del siguiente paso (F3.13). Ambas decisiones forman parte de un mismo recorrido cuando se elige aclarar los requisitos recién generados.

## User Scenarios & Testing (mandatory)

### User Story 1 - Elegir qué puntos requieren una respuesta (Priority: P1)

Quien aclara un documento con varios puntos abiertos quiere conocer su número y elegir cuánto diálogo necesita. Puede participar en todas las decisiones, delegar los puntos menores a la propia skill o conservarlos pendientes para otra sesión.

Why this priority: El selector permite elegir según el alcance real de la revisión. Así la persona puede reservar su atención para las decisiones críticas y saber qué ocurrirá con el resto.

Independent Test: Invocar `aisy-clarify` sobre un documento desechable con puntos de distinta importancia y uno repetido. Observar los recuentos, las opciones, qué puntos se consultan y cómo se incorporan o conservan en el documento según el modo seleccionado.

Acceptance Scenarios:

1. Dado un documento con puntos abiertos de distintas criticidades, cuando la persona elige «Resolver los X puntos abiertos», la skill consulta todos los puntos detectados, empezando por los críticos. El número X corresponde al total deduplicado.
2. Dado el mismo conjunto de puntos, cuando la persona elige consultar los Y más críticos y delegar los menores, la skill consulta los críticos e incorpora las decisiones menores que pueda justificar. El resumen distingue las decisiones de la persona de las que tomó la skill.
3. Cuando la persona elige consultar los Y más críticos y dejar pendientes los demás, la skill consulta los críticos y conserva los puntos restantes como abiertos en el documento.
4. Cuando la persona aplaza un punto concreto durante la consulta, dicho punto queda abierto en el documento y en el resumen de la sesión.

### User Story 2 - Elegir cómo continuar al terminar una skill (Priority: P1)

Cuando una skill termina y tengo varias formas de seguir, quiero elegir la siguiente mediante la herramienta de preguntas. Al terminar `aisy-specify-feature`, quiero poder aclarar los requisitos, que es la opción recomendada, planificarlos directamente o especificar otra funcionalidad.

Why this priority: La elección permite continuar desde el resultado que acaba de generarse y evita tener que copiar una invocación o volver a identificar el archivo.

Independent Test: Completar `aisy-specify-feature` para una funcionalidad en un repositorio de prueba. Verificar los archivos comunicados, las opciones de la pregunta y la ruta que recibe la skill elegida. Comprobar la entrada de una segunda especificación y el cierre cuando la persona decide terminar ahí.

Acceptance Scenarios:

1. Dada una especificación generada correctamente, cuando termina `aisy-specify-feature`, informa del `requirements.md` y pregunta si se quiere aclarar los requisitos con `aisy-clarify` (recomendado), planificarlos con `aisy-plan-feature` o especificar otra funcionalidad.
2. Cuando la persona elige aclarar o planificar, se inicia únicamente esa skill con el archivo de requisitos generado. Las preguntas y autorizaciones de la skill que continúa se tramitan cuando correspondan.
3. Cuando la persona elige «Especificar otra feature», empieza una nueva ejecución de `aisy-specify-feature` con una nueva entrada o mediante su detección habitual. El primer `requirements.md` se conserva y la detección reconoce cualquier funcionalidad ya especificada.
4. Si la persona cancela la pregunta o indica que quiere terminar, se cierra la interacción y conserva el resultado generado. Una respuesta ambigua deja la elección pendiente hasta que pueda identificarse la opción o se dé por terminada la interacción.
5. Si el cierre de una skill ofrece una sola continuación aplicable, mantiene su salida habitual. Si la ejecución se detiene antes de producir un resultado válido, se aplica su cierre de interrupción.

### User Story 3 - Elegir cuántos planes ejecutar a la vez (Priority: P1)

Cuando elijo paralelizar los planes seleccionados, quiero poder lanzar todos los que estén listos o fijar un máximo de workers simultáneos para controlar el uso de recursos.

Independent Test: En un repositorio desechable con varios planes independientes y otro dependiente, elegir paralelo y probar ambas opciones. Verificar los turnos, la capacidad efectiva y la entrada de planes en espera. Comparar con una selección secuencial.

## Edge Cases

- Si aparecen varias anotaciones sobre la misma decisión, se cuenta un solo punto abierto.
- Si el documento carece de puntos abiertos, se aplica el cierre vigente de `aisy-clarify`.
- Si la skill recibe delegación para un punto menor y este requiere una decisión material de la persona o carece de fundamento suficiente, el punto sigue abierto y se indica el motivo.
- Se conserva la consulta directa de todos los puntos cuando hay cuatro o menos. Si todos son críticos, se consulta el conjunto completo sin presentar opciones equivalentes. Si hay más de cuatro y ninguno es crítico, las opciones distinguen entre consultarlos todos, delegarlos o dejarlos pendientes.
- Si la herramienta nativa de preguntas de Codex está indisponible, la alternativa conversacional identifica las opciones por índice, acepta respuestas libres y mantiene una sola pregunta pendiente.
- Cuando una skill se ejecuta como paso subordinado y su cierre está suprimido, también se omite su pregunta. Por ejemplo, `aisy-constitution` gestiona el cierre de la ejecución que incluye `aisy-roadmap`.
- Cuando `aisy-specify-feature` genera varios archivos, la opción de aclarar incluye todos los `requirements.md` generados y la de planificar identifica el primero como destino antes de la elección. Se conserva el orden del resumen.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Cuando corresponda mostrar el selector de profundidad y haya puntos críticos y menores, `aisy-clarify` DEBE presentar en este orden «Resolver los X puntos abiertos», «Resolver los Y más críticos y que la skill resuelva los menores» y «Resolver los Y más críticos y dejar los demás pendientes». X es el total de puntos abiertos deduplicados. Y es el número de puntos críticos según la clasificación de la skill. Los textos se muestran en el idioma de la persona.
- FR-002: La skill DEBE consultar todos los puntos con la primera opción y los puntos críticos con las otras dos. DEBE conservar el orden de mayor a menor criticidad y usar el mecanismo vigente de preguntas del entorno, incluido el turno individual en Codex.
- FR-003: La selección de la segunda opción autoriza a `aisy-clarify` a resolver en la misma sesión los puntos menores para los que encuentre fundamento suficiente en el documento o en el repositorio. La skill DEBE incorporar y justificar esas decisiones. DEBE preservar los puntos que requieran una decisión material, una autorización específica o información que falte.
- FR-004: La tercera opción DEBE conservar abiertos los puntos que queden fuera de la consulta. En los tres modos, la skill DEBE conservar abierto cualquier punto cuyo aplazamiento haya pedido la persona.
- FR-005: El resumen DEBE distinguir los puntos resueltos por la persona, los resueltos por la skill y los pendientes. La incorporación de decisiones DEBE respetar el alcance de los archivos indicados y las protecciones vigentes de los planes v1.
- FR-006: Al terminar correctamente una skill compartida con dos o más continuaciones aplicables, la skill DEBE informar del resultado y presentar una sola pregunta con las continuaciones disponibles. DEBE usar la herramienta nativa de preguntas de Claude Code o Codex cuando esté disponible, con la regla de alternativa conversacional vigente para Codex. Las opciones se muestran en el idioma de la persona.
- FR-007: Tras generar los requisitos, `aisy-specify-feature` DEBE ofrecer `aisy-clarify` en primera posición con la indicación «recomendado», `aisy-plan-feature` en segunda posición y «Especificar otra feature» en tercera. La recomendación DEBE distinguirse visualmente en la opción y requerir una elección explícita para continuar.
- FR-008: La elección explícita DEBE iniciar solo la skill elegida y trasladar las rutas y el contexto que correspondan a esa opción. La skill elegida DEBE aplicar sus propias comprobaciones y pedir sus autorizaciones cuando proceda.
- FR-009: Ante cancelación o una respuesta explícita de terminar, la interacción DEBE cerrar conservando el resultado actual. En ausencia de elección inequívoca, toda continuación permanece sin iniciar.
- FR-010: El selector DEBE respetar las condiciones de cierre de las skills. La pregunta se presenta solo cuando el cierre está habilitado y hay varias continuaciones aplicables. Los cierres con una sola continuación, sin continuaciones o suprimidos siguen sus reglas vigentes.
- FR-011: «Especificar otra feature» DEBE iniciar `aisy-specify-feature` con la entrada nueva de la persona o con el descubrimiento habitual si todavía carece de ella. El nuevo ciclo DEBE conservar los requisitos escritos, aplicar las reglas de deduplicación y partir de la nueva elección de funcionalidad.
- FR-012: Al elegir ejecución paralela en `aisy-implement-feature`, la persona DEBE poder elegir entre ejecutar todos los planes elegibles a la vez o limitar el número de workers simultáneos. Solo se pregunta al elegir paralelo, tras advertir sobre las rutas compartidas. Se mantienen los modos exclusivamente secuenciales y el mecanismo de preguntas de cada entorno.
- FR-013: Al elegir un límite sin indicar la cifra, la skill DEBE pedir un entero positivo. DEBE distinguir los índices de opción del número de workers y aclarar las respuestas inválidas o ambiguas. Mientras falte una respuesta, no inicia planes.
- FR-014: El coordinador DEBE respetar el máximo elegido, la capacidad real y las dependencias, explicar cualquier límite efectivo, mantener un escritor por plan en su worktree y ocupar las plazas disponibles con planes elegibles en espera. La opción de todos elimina el tope fijo de dos.

### Key Entities

- Punto abierto. Decisión, duda o inconsistencia identificada, deduplicada y clasificada por criticidad.
- Modo de profundidad. Elección que indica qué puntos se consultan y qué ocurre con los de menor importancia.
- Resultado de un punto. Decisión de la persona, decisión justificada de la skill o punto pendiente.
- Continuación. Acción que se ofrece al terminar una skill, con las rutas aplicables y el contexto necesario para iniciarla.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Con un documento de criticidad mixta, el selector muestra primero el modo completo y después los modos centrados en puntos críticos. Los recuentos coinciden con la clasificación y la deduplicación del documento.
- SC-002: El documento guardado y el resumen reflejan el modo seleccionado. La delegación produce decisiones menores justificadas. El aplazamiento, tanto por modo como en una respuesta individual, conserva los puntos correspondientes como abiertos.
- SC-003: La interacción puede completarse mediante los mecanismos de preguntas vigentes en Codex y Claude Code, con las decisiones aplicadas al archivo objetivo y los estados de las tareas de un plan protegidos por sus reglas actuales.
- SC-004: En una ejecución correcta de `aisy-specify-feature` para una funcionalidad, el resumen identifica los requisitos y aparece una sola pregunta con las tres continuaciones. Al elegir aclarar o planificar, la skill correspondiente recibe la ruta generada.
- SC-005: En sesiones representativas de Claude Code y Codex, la persona puede elegir mediante el mecanismo de preguntas que corresponda. Si falta la herramienta en Codex, la pregunta conversacional permite responder por índice o con texto propio.
- SC-006: Cancelar deja disponible el resultado de la skill inicial y concluye el flujo. Una ejecución subordinada con cierre suprimido y una con una sola continuación conservan sus salidas previstas.
- SC-007: Al elegir «Especificar otra feature», la persona puede aportar o seleccionar una funcionalidad distinta. Los requisitos anteriores se conservan y queda un solo archivo de requisitos por funcionalidad.
- SC-008: En Codex, la elección de paralelo abre la pregunta de alcance y el modo secuencial la omite. Al limitar, una respuesta inválida mantiene la espera hasta recibir un entero positivo. Se distingue el índice de la cantidad. Con todos y con límite, el despacho respeta capacidad, dependencias, cola y escritor único.

## Assumptions

- La clasificación de criticidad existente en `aisy-clarify` determina qué puntos son críticos.
- La delegación de puntos menores se refiere a la propia skill en la sesión que aclara el documento.
- El selector de profundidad afecta a la skill compartida `aisy-clarify`. `aisy-clarify-uix` conserva su propio flujo de preguntas de profundidad.
- Cada skill determina qué continuaciones son aplicables con sus condiciones de cierre vigentes. La petición identifica la recomendación de `aisy-specify-feature`.
- La elección se recibe en la conversación con el resultado generado y las rutas disponibles.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/clarify/SKILL.md`, pasos 1a a 1f, deduplica y clasifica los puntos. El selector ofrece cantidades fijas de 4, 6, 12 o todos. La skill consulta todos los puntos directamente cuando detecta cuatro o menos. Las reglas actuales exigen una respuesta explícita de la persona para cada resolución. El paso 1p protege el estado de las tareas en planes v1 y el paso 2 muestra los resultados.
- Cierres actuales: El paso 5 de `ai-toolkit/skills/specify-feature/SKILL.md` muestra como texto `aisy-clarify` y `aisy-plan-feature` y espera una invocación posterior. Su paso 2 ya presenta una selección con `AskUserQuestion` en Claude Code y el mecanismo de Codex. `constitution`, `product-spec`, `tech-spec`, `roadmap`, `clarify`, `plan-feature`, `ui-spec` y `clarify-uix` también describen cierres con alternativas cuya disponibilidad depende de sus propias condiciones.
- Related coverage: `.github/scripts/verify-aisy-install-matrix.ps1`, ejecutado por `.github/workflows/verify.yml`, comprueba el destino y la copia literal de las skills de los perfiles y de `packs.utils` para Codex y Claude. `catalog.yaml` distribuye `aisy-clarify` como una sola skill compartida. El paso 4 de `constitution` está precedido por una regla que suprime el cierre subordinado de `roadmap`.
- Inspection limits: Las comprobaciones revisadas cubren la instalación de las skills. El selector de profundidad, la edición del documento, la presentación de la pregunta, la continuación con el archivo generado y el cierre tras cancelar quedan por verificar en sesiones representativas. El cierre único de `aisy-plan-feature` tras planificar correctamente se sigue en [#100](https://github.com/charlstown/my-aisy-toolkit/issues/100) y la [PR #103](https://github.com/charlstown/my-aisy-toolkit/pull/103).

## Spec impact

- `specs/product-spec.md#Catalog — Utils pack (automatic)`: actualizar la descripción de `clarify` para reflejar los modos de consulta y el alcance de la delegación de puntos menores.
- ``specs/product-spec.md#`ui-ux` profile``: documentar el uso de una pregunta nativa al presentar varias continuaciones aplicables, la alternativa conversacional y el efecto de elegir.
- ``specs/product-spec.md#`default` profile``: reflejar en `aisy-specify-feature` las opciones de aclarar o planificar los requisitos generados y de especificar otra funcionalidad.
- `specs/ui-spec.md#How it works — flujo completo y vía rápida`: explicar la elección interactiva de la continuación en el recorrido del toolkit.
- `README.md`, `ai-toolkit/README.md`, `specs/product-spec.md` y `specs/tech-spec.md`: revisar la elección de concurrencia y sustituir el tope fijo de dos planes por el límite elegido y la capacidad disponible.

## DEFINITION GAP

- [x] Los casos de alcance reducido y de varios documentos siguen las reglas de continuidad descritas en `Edge Cases`. Las decisiones de planificación y su fundamento se detallan en [design.md](design.md).
