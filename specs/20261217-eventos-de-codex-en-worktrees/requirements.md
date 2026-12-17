# Eventos de Codex en worktrees
Feature Branch: 20261217-eventos-de-codex-en-worktrees
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/99
Roadmap Item: F3.8

Created: 2026-12-17

Status: Draft

Input: User description: "Comprobar el flujo de actualización de la skill instalada en Codex para que una instalación antigua pueda incorporar el protocolo de eventos del catálogo. Documentar cómo identificar esa diferencia, actualizar la copia del proyecto y verificar la emisión en una ejecución nueva. Revisar la asociación del escritor cuando el coordinador trabaja desde el checkout principal y la tarea se ejecuta en un worktree vinculado."

## User Scenarios & Testing (mandatory)

### User Story 1 - Actualizar la copia que usa Codex (Priority: P1)

Quien mantiene un proyecto necesita averiguar qué copia de `aisy-implement-feature` carga Codex y actualizarla cuando es anterior al registro de ejecución.

Why this priority: En la ejecución de #98, el clon tenía la suscripción activa y la copia instalada carecía del protocolo que ya incluía el catálogo.

Independent Test: En un proyecto desechable con la copia antigua, seguir el procedimiento documentado y comprobar la ruta y el contenido que carga una sesión nueva de Codex.

Acceptance Scenarios:

1. Dada la copia antigua, cuando se compara con el artefacto del catálogo, la persona puede identificar la ruta efectiva y la diferencia de contenido.
2. Dado ese proyecto, cuando se ejecuta `$aisy-setup-ai` y se abre una sesión nueva, Codex invoca la copia actualizada del proyecto y su SHA-256 coincide con el del artefacto descargado.

### User Story 2 - Seguir una tarea desde el checkout principal (Priority: P1)

Con el tablero abierto en el checkout principal, la persona quiere reconocer qué tarea está en curso en un worktree vinculado y ver su resultado al terminar.

Why this priority: Los resultados en Git permiten conocer el progreso acumulado. Para identificar la tarea activa hace falta vincular su inicio con una señal fiable del escritor.

Independent Test: Ejecutar una tarea con Codex y suscripción activa en un worktree vinculado. Mantener el coordinador y el tablero en el checkout principal y cotejar la actividad real de Herdr con los eventos y el historial de Git.

Acceptance Scenarios:

1. Dada una tarea pendiente, cuando el escritor inicia su ejecución, el worktree del plan contiene un `start` que identifica el plan, la tarea, la ejecución y el commit base verificado.
2. Dado un inicio vigente con `writer`, cuando el único panel activo está en el checkout principal del mismo repositorio y coinciden el panel y el terminal verificados, el tablero identifica la tarea «En progreso».
3. Dada la tarea en curso, cuando el escritor verifica el commit de resultado, el `end` de la misma ejecución referencia ese commit y el tablero abierto refleja el resultado.

## Edge Cases

- Si la integración local está ausente o no puede verificar ambos identificadores, el escritor emite el inicio habitual sin `writer`. La actividad del checkout principal por sí sola deja ese inicio sin confirmar. Un panel reutilizado con otro terminal tampoco confirma la actividad.
- Sin suscripción, la tarea sigue su curso sin generar eventos. Si se deniega una escritura opcional, el registro se desactiva en silencio durante el resto de la sesión y se conserva el resultado real.
- Las revisiones y correcciones de lote quedan en `progress.md` sin abrir una ejecución ficticia de tarea.

## Requirements (mandatory)

### Functional Requirements

- FR-001: El toolkit debe documentar cómo localizar la skill que usa Codex, compararla con el catálogo, actualizarla mediante `$aisy-setup-ai` y verificar la copia efectiva en una nueva sesión. Debe corregirse cualquier desajuste reproducible en esa actualización.
- FR-002: La verificación con Codex debe cotejar `start` y `end` en `.aisy/execution/<plan-id>/` del worktree vinculado. Ambos deben compartir `plan`, `task` y `exec`. El inicio debe identificar la base en `baseline` y el cierre con resultado debe identificar el commit verificado en `commit`.
- FR-003: Una integración local debe verificar en una misma consulta a Herdr el panel y el terminal del escritor, su actividad y su pertenencia al repositorio del plan. El toolkit debe recibir de esa integración la identidad verificada, documentar cómo se atribuye la actividad al escritor y comprobar la asociación con el tablero abierto.
- FR-004: La asociación debe conservar la compatibilidad con los registros v1 existentes y la independencia de los artefactos distribuidos respecto a consumidores concretos.
- FR-005: La comprobación debe distinguir las tareas de las revisiones de lote y demostrar que el registro opcional queda fuera de Git y permite continuar sin suscripción o ante una escritura denegada.
- FR-006: El escritor debe incluir el objeto opcional `writer` en el evento `start` cuando reciba ambos identificadores verificados, `writer.pane_id` y `writer.terminal_id`. Si falta alguno o la verificación falla, debe emitir el inicio v1 sin ese objeto.

### Key Entities

- **Copia efectiva**. Archivo que carga Codex al invocar la skill, identificado por su ruta y contenido.
- **Ejecución de tarea**. Inicio y posible cierre de una misma serie del worktree, vinculados a un plan, una tarea y un ordinal de ejecución.
- **Escritor**. Responsable de registrar los resultados del plan. En secuencial es el orquestador y en paralelo es el trabajador asignado al plan.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: El procedimiento permite pasar de una copia anterior al protocolo a una copia cargada por Codex con el mismo SHA-256 que el origen descargado.
- SC-002: Para la tarea completada se puede cotejar un par de eventos con la base y el resultado en Git. Ningún archivo del registro queda versionado.
- SC-003: Con actividad real atribuible al escritor, el tablero muestra la tarea en curso y después el resultado sin reabrirlo. Un panel ajeno o un terminal distinto en el checkout principal no producen una confirmación falsa. Con identidad incompleta, el inicio sigue siendo válido y omite `writer`.
- SC-004: La ausencia de suscripción y la denegación de escritura permiten registrar el resultado de la tarea. Las revisiones y correcciones del lote generan cero inicios de tarea adicionales.

## Assumptions

- La comprobación se centra en Codex interactivo con Git. La verificación de Claude Code corresponde a [#90](https://github.com/charlstown/my-aisy-toolkit/issues/90).
- La comparación con el tablero usa el comportamiento de [AIsy Tasker #24](https://github.com/charlstown/aisy-tasker/issues/24). Las mejoras de visualización del tablero quedan fuera de esta entrega.

## Existing Behavior & Coverage

- Change boundary: En `ae483a8`, `setup-ai.md` ya exige actualizar los archivos distintos y verificar sus hashes. La copia local revisada coincidía con el catálogo. Queda por reproducir un posible fallo de actualización. El inicio v1 de `ai-toolkit/skills/implement-feature/SKILL.md` carece de identidad del escritor. [Tasker](https://github.com/charlstown/aisy-tasker/blob/878564af74eab8df8a26336beefc294e2e1ec816/src/reconciliation/sources.rs#L115-L152) exige que coincidan `writer.pane_id` y `writer.terminal_id` para aceptar actividad del checkout principal. Sin `writer`, exige que el panel trabaje en el directorio del propio worktree.
- Related coverage: `.github/workflows/verify.yml` ejecuta `.github/scripts/verify-aisy-install-matrix.ps1`, que compara hashes en una instalación simulada, y `.github/scripts/verify-execution-record.ps1`, que usa ejemplos y worktrees de Git para comprobar el esquema, campos desconocidos, exclusión de Git, retirada del worktree y neutralidad de los artefactos.
- Inspection limits: La verificación previa de Codex confirmó el inicio con suscripción y la ausencia de eventos sin ella. El cierre vinculado al commit quedó pendiente. La reproducción del tablero usó una señal simulada. El [emisor local de Tasker](https://github.com/charlstown/aisy-tasker/blob/cc64846398c5c08f05243d04cff72fa78c4ffc51/tools/record-execution.py) ya comprueba ambos identificadores en una consulta a Herdr. Queda por verificar el flujo completo con el toolkit y Herdr real.

## Spec impact

- `specs/product-spec.md#Re-installation / update`: explicar cómo comprobar qué copia utiliza Codex después de actualizar.
- `specs/product-spec.md#Local observability (optional)`: explicar cómo comprobar la emisión en el worktree del plan y distinguirla de la confirmación de actividad.
- `specs/tech-spec.md#ADR-019: Presence-activated execution record in the plan worktree`: documentar la validación local de la identidad, el objeto opcional `writer` en `start` y la compatibilidad con los inicios que lo omiten.
- `specs/tech-spec.md#🧪 Testing Strategy`: registrar el alcance verificado de la actualización, la correlación con Git y la actividad real entre worktrees.
