# Planes ejecutables con una sola revisión inicial por lote
Feature Branch: 20261217-planes-ejecutables
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/92
Roadmap Item: F3.2

Created: 2026-12-17

Status: Draft

Input: User description: "Detectar planes que bloquean su propia entrega, delegan operaciones reservadas, duplican la revisión del juez o ejecutan alternativas excluyentes. Preservar el trabajo iniciado y agrupar tareas por resultado verificable."

## User Scenarios & Testing (mandatory)

### User Story 1 - Detectar bloqueos antes de aceptar el plan (Priority: P1)

Quien planifica una entrega necesita saber qué condición impide terminarla y cómo corregirla.

Why this priority: Un plan válido en formato v1 puede bloquear a todas las funcionalidades que dependen de él.

Independent Test: Preparar dos planes donde B depende de A y A espera el despliegue de B. Revisar el diagnóstico y comprobar que una entrega conjunta posterior resuelve la espera.

Acceptance Scenarios:

1. Dada la dependencia de B respecto de A, cuando A exige verificar B desplegada, la validación identifica la espera circular y señala la tarea afectada.
2. Dada una tarea que exige comprobar la propia publicación antes de abrir la PR que la hace posible, cuando se valida el plan, se propone trasladar esa comprobación a una entrega posterior.
3. Dado un despliegue conjunto viable, cuando se acepta el plan, una sola entrega se responsabiliza del despliegue y conserva las autorizaciones y verificaciones de A y B.
4. Dado un encargo de editar el seguimiento, hacer commit o publicar la rama, cuando se valida la tarea delegada, se identifica la operación reservada y se propone quién debe realizarla y cuándo.

### User Story 2 - Revisar el lote con el juez nativo (Priority: P2)

Quien ejecuta el plan quiere que el juez reciba los criterios del lote una sola vez en la primera ronda y que cada veredicto tenga efecto.

Why this priority: Una tarea ordinaria de juez duplica la revisión y devuelve un formato incompatible con el de un delegado.

Independent Test: Observar los despachos y el resultado de la primera ronda de un lote normal en Codex.

Acceptance Scenarios:

1. Dado un lote listo para revisar, cuando el juez emite `PASS`, la única revisión inicial acredita el lote.
2. Dado un `CHANGES_REQUESTED` con hallazgos accionables, cuando se registra, se activan las correcciones y la ronda posterior prevista.
3. Dada una respuesta inválida, cuando se evalúa, queda registrada como inválida y el lote carece de aprobación.

### User Story 3 - Ejecutar solo la alternativa elegida (Priority: P2)

Quien decide entre adoptar y retirar una solución necesita mantener esa elección al reanudar o migrar el plan.

Why this priority: Ejecutar ambas opciones puede deshacer trabajo ya validado.

Independent Test: Observar qué tareas quedan ejecutables al elegir cada opción y ante una decisión pendiente.

Acceptance Scenarios:

1. Dadas dos alternativas, cuando se elige adoptar, solo se ejecuta la adopción. Si se elige retirar, solo se ejecuta la retirada.
2. Dada una decisión pendiente, cuando el ejecutor desatendido la alcanza, queda bloqueado antes de iniciar cualquiera de las alternativas.
3. Dado un plan iniciado con ambas opciones pendientes, cuando se autoriza su migración, se informa de la incompatibilidad y se conservan los identificadores, el orden, los estados y las evidencias protegidas.

## Edge Cases

- Una dependencia explícita válida puede ocultar un bloqueo descrito en la comprobación de una tarea.
- Una ronda posterior a correcciones responde a cambios reales. La duplicación ocurre cuando una tarea ordinaria repite el juicio inicial del mismo lote.
- Una suite que ya incluye E2E puede cubrir el riesgo previsto para una ejecución adicional.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Antes de aceptar el plan, contrastar las condiciones de entrega de los planes implicados con sus dependencias y el orden de finalización. Distinguir código terminado, PR abierta, integración efectiva y servicio verificado. Señalar cada espera imposible y proponer una corrección. El ejecutor seguirá resolviendo dependencias exclusivamente mediante `depends_on`.
- FR-002: Asignar cada despliegue compartido a una única entrega posterior, conservando las decisiones humanas de fusión y despliegue y la evidencia por funcionalidad. El planificador identifica la entrega responsable y propone que su `depends_on` incluya los IDs verificados de los planes que debe esperar. Si falta esa entrega o hay varias candidatas, presenta la propuesta para decisión humana y deja pendiente la asignación antes de aceptar el despliegue. Los planes previos pueden terminar sin esperar su publicación conjunta.
- FR-003: Devolver los encargos incompatibles con el rol delegado para corregirlos. Asignar el seguimiento y los commits al escritor del plan, dirigir las evidencias extensas a `verification.md` y reservar la publicación de la rama y la apertura de la PR al coordinador en la finalización.
- FR-004: Trasladar los criterios del lote al juez nativo y actualizar los ejemplos del toolkit. Procesar `VERDICT` mediante el protocolo de revisión, evitando una tarea ordinaria `@judge` que exija `STATUS` y `EVIDENCE`. Toda revisión adicional requiere una decisión independiente, alcance y tratamiento del veredicto definidos. Solo procede si un requisito o una política del proyecto exige un dictamen separado que pueda cambiar el curso de la entrega y tenga criterios propios. Los demás criterios se integran en la revisión nativa.
- FR-005: Planificar la decisión y documentar las opciones en `design.md`. Incorporar solo la elegida. Para descartar una tarea existente con `[-]`, solicitar autorización expresa y registrar el motivo. Ante una decisión pendiente, solicitarla en interactivo y bloquear en desatendido antes de ejecutar una opción.
- FR-006: Informar de incompatibilidades al migrar un plan iniciado. Preservar su contenido protegido y exigir autorización separada para simplificarlo. Si la incompatibilidad impide ejecutar la siguiente tarea o validar el lote, detener ese plan en ese punto hasta que se autorice y aplique la corrección. Se permite completar el trabajo previo independiente respetando el orden. Los demás planes siguen sujetos a sus dependencias explícitas.
- FR-007: Agrupar tareas que compartan responsable, alcance y evidencia por resultado verificable, sin cuotas de tareas. Conservar requisitos, CI y cobertura por riesgo. Exigir una justificación concreta para repetir E2E incluidos en una suite ya ejecutada en la misma revisión.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Ambos bloqueos de entrega se detectan antes de aceptar el plan. El despliegue conjunto válido tiene un responsable y conserva las comprobaciones de ambas funcionalidades.
- SC-002: Cada operación reservada detectada tiene una propuesta de reasignación concreta.
- SC-003: En Codex, un lote normal genera una invocación inicial al juez y distingue aprobación, correcciones y respuesta inválida.
- SC-004: Cada decisión ejecuta una sola alternativa y la ausencia de decisión ejecuta cero. La migración conserva todos los datos protegidos.
- SC-005: Cada repetición de E2E en la misma revisión tiene un motivo explícito y cada riesgo conserva cobertura tras agrupar tareas.

## Assumptions

- El formato v1, la migración autorizada y el protocolo nativo de revisión constituyen la base de la validación.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/plan-feature/SKILL.md` valida formato y cobertura. Falta contrastar la viabilidad de las tareas con `implement-feature`, que selecciona pendientes y ya revisa lotes en el paso 4e. `ai-toolkit/README.md` ejemplifica una tarea ordinaria `@judge`.
- Related coverage: `tools/unattended/test_aisy_unattended.py::test_last_round_is_not_pass` rechaza la finalización si la última ronda exige cambios, es inválida o sigue en curso.
- Inspection limits: Inspección estática. No se encontró cobertura directa de la validación semántica ni del número de despachos del juez en el ámbito revisado.

## Spec impact

- `specs/product-spec.md#🛠️ Interfaces`: describir la validación de viabilidad y la revisión nativa de lotes.
- `specs/tech-spec.md#ADR-011: One feature identity and a Markdown plan format v1`: precisar los criterios de aceptación de tareas y alternativas.
- `specs/tech-spec.md#ADR-012: Single effective plan copy and authorized v0 migration`: distinguir diagnóstico, migración y simplificación autorizada.
- `specs/tech-spec.md#ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery`: precisar el orden de entrega y las responsabilidades reservadas.
- `` specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md` ``: definir la revisión inicial única y el alcance de revisiones adicionales.

### Alcance de SC-003 acordado el 17 de diciembre de 2026

Por decisión expresa del usuario, esta entrega valida el ciclo nativo en Codex. La comprobación de los tres escenarios en Claude Code se aplaza y conserva su [seguimiento en el issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7799782727).
