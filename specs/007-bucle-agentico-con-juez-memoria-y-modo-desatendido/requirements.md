# Bucle agéntico con juez, memoria y modo desatendido
Feature Branch: 007-bucle-agentico-con-juez-memoria-y-modo-desatendido

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b4-bucle-agentico (T4, T9, T7)

## User Scenarios & Testing (mandatory)

### User Story 1 - Revisar cada lote antes de avanzar (Priority: P1)

Como mantenedor de una feature, quiero que un juez independiente revise el trabajo de cada lote frente a los requisitos y que los agentes responsables reciban sus hallazgos antes de pasar al siguiente lote.

Why this priority: El veredicto permite detectar trabajo incompleto aunque las tareas individuales hayan comunicado éxito.

Independent Test: Ejecutar un lote de prueba con un incumplimiento, verificar a quién se devuelve el hallazgo y observar si el lote avanza al resolverse o queda bloqueado si persiste.

Acceptance Scenarios:

1. Dado un lote listo para revisión, cuando el juez recibe el diff del lote y su `requirements.md` y devuelve `PASS`, entonces el orquestador registra la aprobación del lote en `progress.md` y puede continuar.
2. Dado un veredicto `CHANGES_REQUESTED`, cuando el orquestador procesa los hallazgos, entonces los dirige a los agentes responsables y, tras la corrección, somete el trabajo a una nueva revisión si queda una ronda disponible.
3. Dado que un hallazgo que afecta al lote completo sigue abierto al agotar dos rondas, cuando el orquestador recibe el resultado, registra el bloqueo del lote y su motivo en `progress.md` y detiene el plan. Las tareas conservan su estado y evidencia. Al reanudar, se retoma la revisión del lote.
4. Dada una llamada al juez que termina con error o sin un veredicto utilizable, cuando el orquestador evalúa el resultado, consume una ronda y repite la revisión si queda margen. Si agota las dos rondas sin veredicto válido, registra el bloqueo del lote en `progress.md` y detiene el plan.
5. Dado un plan sujeto a revisión con todas sus tareas completas, cuando `clean-feature` evalúa su estado, aplaza la limpieza si algún lote carece de `PASS` en `progress.md` o mantiene un bloqueo.

### User Story 2 - Recuperar el contexto de tareas anteriores (Priority: P2)

Como agente asignado a una tarea, quiero consultar el progreso de las tareas anteriores de la feature junto con los requisitos para partir del estado real de la implementación.

Why this priority: El contexto mínimo para una tarea debe permitir aprovechar los resultados anteriores al cambiar de agente o sesión.

Independent Test: Ejecutar dos tareas consecutivas y comprobar que el segundo agente recibe el progreso de la primera y puede localizar los requisitos en la copia de trabajo.

Acceptance Scenarios:

1. Dada la primera tarea de una feature, cuando termina la ejecución, entonces el orquestador registra su progreso en `progress.md` dentro de la carpeta de la feature.
2. Dada la siguiente tarea del plan, cuando se prepara el despacho, entonces el agente recibe `progress.md` y la ruta de `requirements.md` junto con el contexto mínimo definido por 005.

### User Story 3 - Ejecutar tareas desde sesiones desatendidas acotadas (Priority: P1)

Como mantenedor de un plan largo, quiero poder activar explícitamente un ejecutor desatendido opcional que trabaje una tarea por sesión para limitar el crecimiento del contexto del orquestador.

Why this priority: El modo opcional permite avanzar en planes largos con un tope explícito de ejecución.

Independent Test: Lanzar un plan con ruta, runtime y límite explícitos. Verificar los resultados al completar el plan, al encontrar un bloqueo y al agotar el límite con trabajo pendiente.

Acceptance Scenarios:

1. Dada una invocación que activa expresamente el modo desatendido con la ruta inequívoca a un `plan.md`, un runtime y un máximo positivo de sesiones, cuando se inicia la ejecución, entonces cada sesión trabaja como máximo una tarea sin preguntas interactivas.
2. Dada una ejecución desatendida, cuando una sesión informa `done` o `blocked`, o se alcanza el máximo con trabajo pendiente, el ejecutor termina e informa el motivo con el avance persistido en la copia de trabajo.
3. Dada una invocación con un argumento obligatorio ausente, inválido o ambiguo, cuando se valida, termina con un error que identifica el argumento antes de iniciar sesiones o modificar el plan.

## Edge Cases

- Si un lote supera la revisión con observaciones no bloqueantes, `PASS` permite continuar.
- Un resultado sin un veredicto utilizable consume una ronda y no permite aprobar el lote.
- En la primera tarea puede no haber entradas anteriores en `progress.md`. El valor del registro comienza con el primer resultado.
- Una tarea `@human` conserva su condición de intervención humana en cualquier modalidad. Un bloqueo persistido sigue las reglas de reanudación de 005.
- Si una sesión termina sin devolver un resultado válido, el ejecutor informa el error, conserva el worktree y termina. Una reanudación posterior se basa en lo que quedó persistido conforme a 005.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `implement-feature` debe invocar al agente nativo `judge` al cerrar cada lote, desde el worktree de la feature y con el diff del lote y el `requirements.md` correspondiente. El contrato de revisión debe ser equivalente para Claude Code y Codex CLI.
- FR-002: El orquestador debe interpretar `VERDICT: PASS` como aprobación del lote y `VERDICT: CHANGES_REQUESTED` como solicitud de cambios bloqueantes. El juez debe devolver la ubicación, el problema y la corrección requerida para cada hallazgo bloqueante. Una llamada que falla o carece de veredicto válido consume una de las dos rondas y se reintenta si queda margen. Si se agotan las rondas sin veredicto utilizable, el orquestador debe registrar el bloqueo del lote y su motivo en `progress.md` y detener el plan.
- FR-003: Ante `CHANGES_REQUESTED`, el orquestador debe devolver los hallazgos a los agentes correspondientes y volver a revisar el resultado dentro del límite de dos rondas. Si el motivo persiste al agotar el límite, debe detener el plan. Si el hallazgo se atribuye a una tarea, registra `[blocked]` y `Reason` conforme a 004 y 005. Si el hallazgo afecta al lote completo, registra el bloqueo del lote y su motivo en `progress.md`, conserva los estados y la evidencia de las tareas y retoma la revisión del lote al reanudar.
- FR-004: `implement-feature` debe mantener `progress.md` junto a los requisitos y el plan de la feature en su copia de trabajo, con una entrada por tarea identificada mediante su ID y su avance registrado. El mismo archivo registra por lote el `PASS` del juez o el bloqueo y su motivo. El resultado de la revisión debe quedar versionado en la rama del plan para que la reanudación y la limpieza puedan verificarlo.
- FR-005: Al despachar cada tarea, `implement-feature` debe aportar al agente `progress.md` y la ruta de `requirements.md`, además de la cabecera y el bloque de la tarea que establece 005.
- FR-006: El modo desatendido debe activarse explícitamente con la ruta inequívoca al `plan.md` del worktree, el runtime elegido (`claude` o `codex`) y un número máximo positivo de sesiones. Si falta un argumento, es inválido o resulta ambiguo, el ejecutor debe identificarlo y terminar con error antes de iniciar sesiones o modificar el plan. Cada sesión recibe su plan explícitamente y trabaja sin preguntas interactivas. Si necesita una intervención humana, debe informar el bloqueo.
- FR-007: Un ejecutor externo y opcional, fuera de `setup-ai` y del catálogo, debe iniciar sesiones con `claude -p` o `codex exec` y limitar cada sesión a una sola tarea del plan. Cada sesión emite como resultado final un objeto JSON con `status` y, si hay bloqueo, `reason`. `continue` indica que queda trabajo ejecutable. `done` exige que el plan esté completo y que conste un `PASS` por cada lote que requiere revisión. `blocked` indica que el plan requiere intervención y lleva el motivo. El ejecutor cuenta cada sesión iniciada y continúa solo después de `continue` y mientras quede margen. Debe detenerse si agota el límite, si una sesión falla o si recibe un resultado inválido, conservando el avance y comunicando el motivo de parada. El instalador conserva su contrato de cero runtimes adicionales.
- FR-008: Para un plan sujeto a revisión por el juez, `clean-feature` debe exigir un `PASS` persistido en `progress.md` por cada lote que requiere revisión y aplazar la limpieza si falta una aprobación o hay un bloqueo de lote, aunque todas las tareas del plan estén completas.

### Key Entities

- **Revisión de lote**. Vincula el diff y los requisitos con un veredicto, sus hallazgos y las rondas de corrección.
- **Entrada de progreso**. Registro en `progress.md` asociado al ID de una tarea de la feature.
- **Iteración desatendida**. Sesión del ejecutor opcional que toma como punto de partida el estado persistido del plan y trabaja una tarea.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Un lote revisado con `PASS` puede avanzar. Un lote con un hallazgo bloqueante persistente sigue bloqueado al alcanzar el máximo de dos rondas y deja registrado el motivo.
- SC-002: El agente de la siguiente tarea puede identificar el resultado de la anterior desde `progress.md` y abrir el documento de requisitos de la feature.
- SC-003: Una ejecución de prueba en modo desatendido procesa como máximo una tarea por sesión, informa si terminó, se bloqueó o alcanzó el límite y conserva el progreso verificable.

## Assumptions

- 007 depende de 005 para el contexto mínimo de despacho y el progreso persistente en un solo worktree. 005 se apoya en el formato de plan v1 de 004.
- Las variantes de `judge` de Claude Code y Codex CLI ya están en el catálogo y comparten el contrato de veredicto.
- El ejecutor T7 se activa explícitamente y queda fuera de `setup-ai` y del catálogo. El ADR del instalador sigue aplicándose a la copia de Markdown y agentes nativos.

## Existing Behavior & Coverage

- Change boundary: El paso 1 de `ai-toolkit/skills/implement-feature/SKILL.md` siempre pide seleccionar los planes y pregunta el modo cuando hay varios. El paso 4a aporta las primeras 40 líneas del plan y el paso 4c interpreta `COMPLETED` o `BLOCKED`. El flujo carece de revisión de lote por el juez y de memoria en `progress.md`.
- Change boundary: `ai-toolkit/agents/claude/judge.md` y `ai-toolkit/agents/codex/judge.toml` ya declaran `VERDICT: PASS` y `VERDICT: CHANGES_REQUESTED`, y describen cómo devolver hallazgos accionables al orquestador.
- Related coverage: `.github/workflows/verify.yml` ejecuta `verify-aisy-install-matrix.ps1` para comprobar la instalación del catálogo, incluidas las variantes nativas, `verify-aisy-prefix.ps1` para rutas y nombres declarados y `verify-observability.ps1` para la observabilidad. Dentro del alcance revisado, la revisión de lote, la memoria y el modo desatendido quedan sujetos a verificación manual.
- Inspection limits: Inspección en solo lectura de la skill, las variantes de juez, el ADR, `setup-ai.md` y las comprobaciones de CI. La disponibilidad del ejecutor externo y sus invocaciones no se verificó.
