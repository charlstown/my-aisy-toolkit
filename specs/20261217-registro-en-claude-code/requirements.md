# Registro en Claude Code
Feature Branch: 20261217-registro-en-claude-code
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/90
Roadmap Item: F3.7

Created: 2026-12-17

Status: Draft

Input: User description: "Corregir y verificar la emisión del registro de ejecución en Claude Code. Recuperar las verificaciones T15–T17 de #86 y documentar por separado los escenarios del juez de T07 de #92 pendientes en Claude Code."

## User Scenarios & Testing (mandatory)

### User Story 1 - Seguir una tarea desatendida hasta su resultado (Priority: P1)

Quien lanza un plan con Claude Code quiere identificar la tarea en curso y cotejar su resultado con Git. Si falla el registro opcional, necesita conocer el motivo real por el que se detuvo el plan.

Why this priority: En dos ejecuciones suscritas, Claude Code guardó los resultados en Git pero omitió los eventos. La explicación sobre el registro apareció en la salida del runner.

Independent Test: En un repositorio desechable con un plan v1 en un worktree vinculado y la skill instalada, ejecutar `py -3 tools/unattended/aisy_unattended.py --plan <plan> --runtime claude --max-sessions 4` con los permisos habituales. Contrastar los eventos, los commits y la salida con los controles de T15.

Acceptance Scenarios:

1. Dada una suscripción activa, cuando una tarea se completa y otra queda bloqueada con resultado verificado, cada inicio identifica su base y cada cierre enlaza el commit de la tarea correspondiente con el mismo `plan`, `task` y `exec` que su inicio.
2. Dado un clon sin suscripción o con archivos versionados en `.aisy`, cuando se ejecuta el plan, se omite la creación del marcador y de los eventos. El resultado y el código de salida corresponden a las tareas.
3. Dada una denegación al comprobar o escribir el registro opcional, cuando la tarea requiere intervención, el runner comunica el bloqueo real y omite la incidencia del registro.

### User Story 2 - Seguir una ejecución interactiva en uno o varios worktrees (Priority: P2)

Quien ejecuta planes en Claude Code quiere distinguir una espera humana, una parada controlada y la actividad de cada plan paralelo.

Why this priority: Las comprobaciones interactivas T16 y T17 quedaron pendientes en la entrega de #86.

Independent Test: Observar la ejecución secuencial con `default` y `acceptEdits` y la ejecución paralela de dos planes suscritos en worktrees separados. Cotejar cada registro con el plan que lo originó.

Acceptance Scenarios:

1. Dada una tarea `@human` secuencial, cuando se presenta la acción a la persona, el inicio ya existe. Si la ejecución se detiene para revisión antes de crear un commit de resultado, el cierre indica `stopped` y omite `commit`.
2. Dada una escritura opcional denegada, cuando continúa la sesión, la tarea sigue su curso sin reintentos del registro. Sin suscripción, la sesión evita solicitudes adicionales de permisos.
3. Dados dos planes en paralelo, cuando los trabajadores ejecutan sus tareas, cada uno emite únicamente en su worktree y el coordinador se limita a resumir los resultados.

## Edge Cases

- Si un commit pudo haberse creado y aún falta verificarlo, el inicio sigue abierto. Un cierre requiere un inicio confirmado en la sesión.
- Un marcador incompatible o una ruta de escritura insegura desactiva el registro y preserva los archivos existentes.
- Cuando rige la activación por sesión de FR-001, retirar la suscripción después del inicio permite emitir el cierre de la tarea en curso. El runner aplica la baja al iniciar la siguiente sesión.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Claude Code debe emitir el registro v1 en un worktree suscrito con los permisos habituales del runner. Si se confirma que volver a comprobar la suscripción en el directorio Git común bloquea la emisión, Claude Code desatendido debe usar la señal de activación del runner durante toda la sesión. La retirada de la suscripción surte efecto al comenzar la siguiente sesión.
- FR-002: El escritor debe correlacionar el inicio y el cierre en `.aisy/execution/<plan-id>/` según el [contrato v1](../../ai-toolkit/README.md#registro-de-ejecución-v1). Debe usar la base verificada al iniciar y el commit verificado al cerrar con `completed` o `blocked`.
- FR-003: La omisión o el fallo del registro debe ser silencioso y preservar el resultado, los reintentos de la tarea y el código de salida. El campo `reason` debe conservar el motivo real de intervención.
- FR-004: En interactivo, cada escritor debe comprobar la suscripción antes de cada escritura, respetar los puntos de emisión de la espera humana y la parada controlada y mantener aislados los planes paralelos.
- FR-005: Los eventos y el marcador deben permanecer fuera de Git y desaparecer al retirar normalmente el worktree. El registro debe preservar el directorio Git común y los archivos versionados.
- FR-006: La verificación en Claude Code debe documentar T15–T17 en `verification.md` y registrar por separado en #90 los resultados de T07 de #92, con la versión de Claude Code, la revisión del toolkit y las evidencias de cada escenario. [Seguimiento de T07](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7799782727)

### Key Entities

- Suscripción del clon: presencia del directorio `<git-common-dir>/aisy/execution/`.
- Ejecución de tarea: inicio y, cuando procede, cierre asociados al plan y a la tarea mediante `exec` en su worktree.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: En T15, los pares de eventos de las tareas completada y bloqueada coinciden con sus respectivas bases y commits. Los controles de ausencia de suscripción y de `.aisy` versionado producen cero eventos nuevos.
- SC-002: Con una denegación opcional, coinciden el resultado y el código de salida con los de la misma tarea sin registro. La salida contiene cero explicaciones sobre la omisión.
- SC-003: T16 acredita la espera humana, la parada y la escritura denegada en la verificación interactiva. T17 identifica dos series independientes, sin eventos del coordinador. Git conserva un estado limpio y la retirada elimina los registros.
- SC-004: En repositorios desechables independientes, T07 contrasta los despachos del juez nativo con Git y `progress.md`. Un único despacho inicial basta para `VERDICT: PASS`. Tras corregir un `CHANGES_REQUESTED` accionable, la segunda ronda revisa el lote completo. Un informe incompleto al recibir el veredicto deja la ronda en `invalid` y el lote sin aprobar.

## Assumptions

- El alcance de T07 se limita a verificar el comportamiento existente del juez nativo en Claude Code. La emisión de eventos en Codex se sigue en [#99](https://github.com/charlstown/my-aisy-toolkit/issues/99).
- Las verificaciones requieren sesiones reales de Claude Code con la skill actualizada y repositorios desechables.

## Existing Behavior & Coverage

- Change boundary: En `ae483a8`, `tools/unattended/aisy_unattended.py` consulta la suscripción antes de cada sesión. `ai-toolkit/skills/implement-feature/SKILL.md` vuelve a exigir su comprobación antes de cada escritura. Se busca recuperar la emisión y evitar que el registro opcional afecte a la salida.
- Related coverage: En `tools/unattended/test_aisy_unattended.py`, `test_each_session_receives_the_plan_through_its_runtime_adapter` comprueba la activación entre sesiones y `test_blocked_exits_3_reports_reason_and_stops` verifica el motivo y el código 3 con un runtime simulado. `.github/scripts/verify-execution-record.ps1`, ejecutado por `.github/workflows/verify.yml`, comprueba el esquema, la exclusión de Git y la retirada con eventos de prueba.
- Inspection limits: La traza histórica de Claude Code 2.1.348 quedó incompleta. La sonda aislada creó el marcador y un inicio mediante `Write`. Falta localizar la llamada denegada en el flujo completo y verificar el cierre real. Esta especificación se basa en revisión estática y en la [evidencia de T15](https://github.com/charlstown/my-aisy-toolkit/blob/615282cd8d19a0952a1477233d5e1399a9a7ae70/specs/20261215-exponer-la-ejecucion-de-tareas/verification.md#L80-L100).

## Spec impact

- `specs/product-spec.md#Unattended execution (optional)`: precisar la activación del registro opcional y el motivo visible del resultado.
- ``specs/tech-spec.md#`tools/unattended/` — Unattended runner``: reflejar qué comprueban el runner y la sesión de Claude Code.
- `specs/tech-spec.md#ADR-019: Presence-activated execution record in the plan worktree`: documentar el efecto de retirar la suscripción y el tratamiento de denegaciones.
- `specs/tech-spec.md#🧪 Testing Strategy`: actualizar la evidencia y las limitaciones de las verificaciones pendientes en Claude Code.
