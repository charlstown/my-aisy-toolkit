# Ensayos del registro y del juez en Claude Code
Feature Branch: 20261219-ensayos-en-claude-code
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/106
Roadmap Item: F3.7

Created: 2026-12-19

Status: Draft

Input: User description: "Agrupar los ensayos pendientes del registro desatendido, secuencial y paralelo y de la revisión por lotes en Claude Code. Continuar el trabajo aplazado de F3.7 en [#105](https://github.com/charlstown/my-aisy-toolkit/issues/105) y [#106](https://github.com/charlstown/my-aisy-toolkit/issues/106)."

## User Scenarios & Testing (mandatory)

### User Story 1 - Seguir una tarea hasta su resultado en Claude Code (Priority: P1)

Quien ejecuta un plan en Claude Code quiere comprobar en sesiones reales que el registro refleja el resultado de cada tarea y que un fallo opcional del registro deja que la tarea siga su curso.

Why this priority: La corrección integrada se apoya en una traza de diagnóstico y en adaptadores simulados. Falta observar su efecto con los permisos habituales en las sesiones desatendidas y secuenciales.

Independent Test: Ejecutar en repositorios desechables los ensayos T15 y T16 de #86 con la skill candidata instalada. Compartir la preparación y el cotejo de evidencias, y aplicar a cada modalidad únicamente sus variantes de suscripción y permisos.

Acceptance Scenarios:

1. Dada una ejecución desatendida suscrita, al completar una tarea y registrar otra bloqueada, el inicio y cierre de cada tarea coinciden en `plan`, `task` y `exec`. Git acredita `baseline` y el `commit` de los resultados `completed` y `blocked`. El bloqueo deliberado devuelve código `3` y comunica su motivo real.
2. Dada una sesión desatendida que ya emitió un inicio, al retirar la suscripción esa sesión emite su cierre y la siguiente sesión carece de eventos nuevos.
3. Dada una sesión desatendida sin suscripción o con una ruta versionada bajo `.aisy`, el ensayo produce cero marcadores y eventos nuevos. Una denegación de escritura opcional desactiva el registro durante la sesión. En cada control se cotejan resultado, reintentos, limpieza y código de salida.
4. Dada una sesión secuencial suscrita en cada uno de los modos `default` y `acceptEdits`, el escritor comprueba la suscripción antes de escribir y emite el inicio antes de la petición de la tarea humana. Si la persona detiene la tarea para revisión sin commit de resultado, el cierre correlacionado es `stopped` y omite `commit`.
5. Si se deniega una escritura opcional en secuencial, la tarea continúa y se observan cero reintentos de esa escritura. En el control sin suscripción se observan cero eventos y cero peticiones adicionales atribuibles al registro.

### User Story 2 - Distinguir planes activos en paralelo (Priority: P2)

Quien sigue dos planes simultáneos quiere atribuir cada serie de eventos a su plan y a su trabajador, con la ruta y los archivos protegidos ante condiciones incompatibles.

Why this priority: La ejecución paralela introduce un coordinador y varios worktrees. La prueba secuencial deja ese aislamiento sin verificar.

Independent Test: Ejecutar T17 de #86 con dos planes suscritos en worktrees separados y reservar copias desechables separadas para las dos guardas de escritura.

Acceptance Scenarios:

1. Al ejecutar los dos planes con Claude Code interactivo, cada serie corresponde a su plan y trabajador, el coordinador emite cero eventos y la retirada ordinaria de los worktrees resulta verificable.
2. Ante un marcador incompatible o una ruta insegura, la sesión suspende el registro en silencio y preserva los archivos. El cotejo del directorio Git común solo muestra cambios propios de Git.

### User Story 3 - Verificar el dictamen del juez por lote (Priority: P3)

Quien revisa un lote quiere comprobar que el resultado del juez queda acreditado por los despachos nativos, los commits y `progress.md`.

Why this priority: Es una comprobación separada del registro de actividad y completa la verificación de #92 pendiente en Claude Code.

Independent Test: Ejecutar el flujo real del juez nativo sobre un lote mínimo en tres repositorios desechables independientes, uno por cada resultado esperado.

Acceptance Scenarios:

1. Con `PASS`, un único despacho inicial aprueba el lote. Con `CHANGES_REQUESTED` accionable, se verifica la corrección y el segundo despacho vuelve a revisar el lote completo.
2. Con un informe incompleto, la primera ronda se registra como `invalid` y el lote queda `pending` antes de la segunda ronda.
3. Tras los ensayos, #90 contiene un resumen de los tres escenarios del juez con la versión de Claude Code, la revisión del toolkit y evidencia por escenario. #106 enlaza ese comentario y la evidencia de T15 a T17 se conserva aparte.

## Edge Cases

- La baja durante una sesión desatendida se aplica a la siguiente sesión. El inicio confirmado en la sesión activa conserva su cierre.
- Una parada interactiva para revisión carece de un commit de resultado y el cierre `stopped` omite ese campo.
- Los controles de marcador incompatible, ruta insegura y `.aisy` versionado aíslan cada guarda con sus propios datos de prueba.
- La primera sesión real prevista comprueba la disponibilidad de Claude Code. Si el proveedor impide el despacho por cuota, se registra el impedimento y se aplazan los ensayos que requieren esa disponibilidad hasta que pueda iniciarse una sesión. Los escenarios pendientes conservan ese estado.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Completar T15, T16 y T17 en sesiones reales de Claude Code con la skill candidata instalada. Reutilizar la preparación y las comprobaciones comunes sin cruzar los modos de permisos, las guardas y las variantes de suscripción que son independientes.
- FR-002: Cotejar cada pareja de eventos de T15 con Git, sus identificadores y su resultado. Verificar los controles de suscripción, `.aisy` versionado, escritura denegada y baja entre sesiones, junto con resultado, reintentos, limpieza y código de salida.
- FR-003: Dejar evidencia de T16 por modo de permisos, incluyendo orden del inicio y de la petición humana, cierre `stopped` sin `commit`, continuidad sin reintento tras la denegación y control sin suscripción. Registrar las respuestas del operador automatizado al diálogo real de Claude Code en las copias desechables.
- FR-004: Documentar las dos series de T17, la ausencia de eventos del coordinador, los resultados de las guardas, el cotejo de Git común y la retirada de los worktrees.
- FR-005: Cotejar los tres escenarios del juez nativo con despachos, commits y `progress.md`. Registrar el resumen de esos escenarios en #90, enlazarlo desde #106 y mantener separadas las evidencias del registro.
- FR-006: Anotar para los ensayos de registro la versión de Claude Code, la revisión del toolkit, el SHA-256 de la skill instalada y la evidencia del resultado. Para T16, registrar los datos por modo de permisos.
- FR-007: Corregir la fuente distribuible de `aisy-implement-feature` para que intente emitir inicio y cierre correlacionados en Claude Code desatendido con suscripción, incluido el resultado `blocked` con el ID completo del commit verificado. Mantener el contrato de baja entre sesiones y la continuidad silenciosa si falla una escritura opcional. Verificar la regresión en T15.
- FR-008: En la fuente distribuible de `aisy-implement-feature`, verificar cada componente existente antes de acceder al marcador o a los eventos. Ante una redirección o si la comprobación requiere permisos adicionales, omitir el registro en silencio. Conservar la emisión nativa en rutas verificadas y comprobar ambos casos en Claude Code.

### Key Entities

- Pareja de ejecución: Inicio y cierre correlacionados por `plan`, `task` y `exec`, con `baseline`, `commit` y desenlace según su contrato.
- Serie del worktree: Eventos de un plan atribuibles al trabajador responsable.
- Ronda del juez: Despacho nativo, resultado registrado y estado del lote corroborados por `progress.md` y Git.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: La evidencia de T15 acredita `completed` y `blocked`, el código `3` y el motivo real del bloqueo deliberado, y los efectos de cada control sobre eventos y ejecución.
- SC-002: La evidencia de T16 permite comprobar los criterios de orden, cierre y permisos en `default` y `acceptEdits` y los controles de denegación y ausencia de suscripción.
- SC-003: La evidencia de T17 identifica dos series independientes y cero emisiones del coordinador, documenta las guardas y acredita el estado de Git común y la retirada de los worktrees.
- SC-004: Los tres escenarios del juez tienen trazas cotejables con Git y `progress.md`. El comentario enlazado desde #106 permite localizar sus evidencias por separado.

## Assumptions

- La corrección integrada en [PR #107](https://github.com/charlstown/my-aisy-toolkit/pull/107) es la base de la verificación. La [PR #108](https://github.com/charlstown/my-aisy-toolkit/pull/108) retiró la carpeta histórica del plan. El seguimiento conserva el vínculo F3.7.
- El ejecutor desatendido y los worktrees se prueban en repositorios de ensayo. Para T16, la persona autorizó que un operador automatizado observe el cliente real y responda a sus peticiones de permiso en las copias desechables.
- La evidencia de Codex en [#99](https://github.com/charlstown/my-aisy-toolkit/issues/99) sirve de referencia para el cotejo. El alcance de estos ensayos es Claude Code.

## Existing Behavior & Coverage

- Change boundary: La skill de `aisy-implement-feature` ya distingue la señal por sesión del runner en Claude Code desatendido de la comprobación por escritura en la ejecución interactiva. Las correcciones se limitan al registro desatendido de FR-007, la guarda de rutas de FR-008 y sus respectivas regresiones. El plan también verifica esos contratos y el juez nativo en sesiones reales y recoge sus evidencias.
- Related coverage: `.github/scripts/verify-execution-record.ps1` comprueba con fixtures el esquema, `stopped` sin commit y la interacción del registro ignorado con la retirada de worktrees. En `tools/unattended/test_aisy_unattended.py`, `test_each_session_receives_the_plan_through_its_runtime_adapter` verifica la activación y la baja en prompts sucesivos. `test_blocked_exits_3_reports_reason_and_stops` verifica código `3`, motivo de bloqueo y un único despacho con un adaptador simulado.
- Inspection limits: El [diagnóstico y la verificación del plan anterior](https://github.com/charlstown/my-aisy-toolkit/blob/41ed3fabb715885097b6a405ce366c121db911a6/specs/20261217-registro-en-claude-code/verification.md) documentan la causa histórica y el límite de cuota que impidió completar T15 y T17 con la corrección. La cobertura simulada no acredita la ejecución real de T15 a T17 ni los dictámenes pendientes en Claude Code.

## Spec impact

- `specs/tech-spec.md#🧪 Testing Strategy`: Incorporar las referencias a los resultados de los ensayos reales y a su alcance comprobado.
- `specs/tech-spec.md#ADR-019: Presence-activated execution record in the plan worktree`: Actualizar la evidencia del registro de ejecución en Claude Code, incluidos los escenarios y limitaciones observados.

