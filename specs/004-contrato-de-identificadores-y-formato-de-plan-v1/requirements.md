# Contrato de identificadores y formato de plan v1
Feature Branch: 004-contrato-de-identificadores-y-formato-de-plan-v1

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b1-plan-v1 (T14, T15, T16, T17, T11, T18, T19)

## User Scenarios & Testing (mandatory)

### User Story 1 - Crear un plan con identidad y referencias estables (Priority: P1)

Como mantenedor, quiero que la carpeta, los requisitos y el plan identifiquen la misma feature para seguir su entrega aunque cambien el título o la fase del roadmap.

Why this priority: El contrato de identificación sostiene la ejecución, la actualización del roadmap y la consulta desde herramientas externas.

Independent Test: Especificar y planificar una feature con issue y fila de roadmap y comprobar que las referencias de los artefactos coinciden.

Acceptance Scenarios:

1. Dada una feature con una URL canónica de issue y un ítem de roadmap, cuando se crean sus requisitos y su plan, entonces la carpeta coincide con el `id` del plan y el frontmatter contiene el número derivado de `Source Issue:` y el identificador de `Roadmap Item:`.
2. Dada una discrepancia entre las referencias de los requisitos y las de un plan, cuando se resuelve su identidad, entonces prevalecen las referencias de `requirements.md`.
3. Dada una propuesta de plan con una tarea mal formada, cuando `plan-feature` la revisa en el paso 5a, entonces identifica el incumplimiento y evita dar el plan por válido.
4. Dado un plan con una tarea en un estado distinto de `[ ]`, cuando se vuelve a invocar `plan-feature`, entonces conserva el plan y propone `clarify`.
5. Dadas dos features distintas con la misma fecha y slug, cuando se crea la segunda, recibe el primer sufijo numérico libre y la primera conserva su ID.

### User Story 2 - Aclarar y cerrar un plan sin perder el estado de sus tareas (Priority: P1)

Como responsable de una feature, quiero aclarar una tarea pendiente en la copia de trabajo y conservar la evidencia y el estado de las demás, para que el cierre refleje solo entregas terminadas.

Why this priority: Una edición puede alterar el progreso registrado y un cierre prematuro afecta al issue o al roadmap.

Independent Test: Aclarar un plan en su worktree que tenga una tarea terminada, una bloqueada y una duda abierta. Comprobar el resultado del cierre antes y después de resolver el bloqueo.

Acceptance Scenarios:

1. Dado un plan con un worktree activo, una tarea completada y otra pendiente, cuando `clarify` registra una aclaración y una tarea adicional, entonces avisa de qué copia edita, conserva el bloque completado y asigna a la nueva tarea el mayor `Txx` más uno.
2. Dado un plan con una tarea bloqueada, cuando la persona aclara su descripción sin pedir un cambio de estado, entonces conserva `[blocked]`.
3. Dado un plan con una tarea bloqueada, cuando `clean-feature` evalúa su estado, entonces omite la limpieza de la feature y conserva el issue y el estado del roadmap.
4. Dado un plan con tareas completadas o descartadas y una duda con casilla sin `Txx`, cuando `clean-feature` evalúa las tareas, entonces clasifica el plan como completo y aplica los demás criterios de cierre.
5. Dado un plan v0 con tareas pendientes y una tarea completada sin evidencia, cuando la persona autoriza migrarlo en su rama activa, se solicita la evidencia que falta. Una vez aportada, el plan v1 conserva el progreso registrado.

### User Story 3 - Consultar el diseño y la evidencia junto al plan (Priority: P2)

Como revisor, quiero poder abrir las decisiones técnicas y la evidencia de una tarea desde el plan, con los comandos, las versiones y los límites de la verificación cuando sean relevantes.

Why this priority: Permite revisar lo ejecutado y mantener legible el plan.

Independent Test: Revisar una feature con contexto técnico extenso y una tarea cuya evidencia remita al informe del tester.

Acceptance Scenarios:

1. Dado un plan cuyo preámbulo superaría los 8.000 caracteres, cuando se prepara el plan, entonces el detalle excedente queda en `design.md` y el preámbulo respeta su límite.
2. Dada una verificación que necesita un informe persistente, cuando el tester registra comandos, versiones, resultados y limitaciones en `verification.md`, entonces `Evidence` puede enlazar a la entrada correspondiente.

### User Story 4 - Consultar el avance de los planes desde una herramienta externa (Priority: P3)

Como autor de un lector o plugin, quiero una gramática publicada y una salida JSONL documentada para mostrar el avance de un plan distribuido entre ramas y worktrees.

Why this priority: Facilita la integración una vez establecido el contrato del plan.

Independent Test: Seguir la precedencia documentada para un mismo `id` visible en varios árboles y comprobar que la salida de referencia contiene un registro de plan y un registro por tarea.

Acceptance Scenarios:

1. Dadas varias copias de un plan, cuando un lector sigue el contrato de consulta, entonces usa el worktree de la rama declarada si está disponible, después la copia de dicha rama y finalmente la del árbol principal.
2. Dado un plan con estados distintos, cuando se proyecta como JSONL, entonces el lector emite por stdout los conteos derivados del Markdown y los registros correspondientes a cada tarea.

## Edge Cases

- Un plan sin frontmatter se reconoce como v0 y se lee en modo de mejor esfuerzo. Una versión posterior a v1 se omite con aviso.
- Las casillas sin `Txx` quedan fuera del progreso. Un `Txx` fuera de un lote, repetido o incompatible con la gramática invalida el plan v1.
- Un plan vacío permanece incompleto. Una tarea bloqueada o pendiente basta para impedir que el plan se clasifique como completo.
- Una feature puede carecer de issue o de ítem de roadmap. El frontmatter representa la ausencia del vínculo con `null`.
- Alcanzado `T99`, `clarify` informa del límite antes de añadir otra tarea y propone un plan separado para el trabajo adicional. Si el trabajo nuevo depende del actual, el nuevo plan lo declara en `depends_on`.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `specify-feature` debe crear las nuevas carpetas en `specs/<id>/`, donde `<id>` coincide con el `id` inmutable del plan, se forma con la fecha de creación y el slug según `^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$` y tiene hasta 40 caracteres. Si otra feature ya tiene el mismo ID base, debe usar el primer sufijo numérico libre a partir de `-2` para el nuevo ID, dentro del mismo límite de 40 caracteres. `AGENTS.md` y `ai-toolkit/README.md` deben documentar el contrato.
- FR-002: Los ítems del roadmap deben tener un ID estable que siga `^[FP]\d+\.\d+$`, como `F2.3` o `P0.1`. Se conserva si el ítem cambia de fase y queda reservado al retirarlo.
- FR-003: `requirements.md` debe conservar la URL canónica en `Source Issue:` cuando haya issue y el ID literal en `Roadmap Item:` cuando haya una fila asociada. La línea del roadmap va inmediatamente después de `Source Issue:` o de `Feature Branch:` si falta issue. `plan-feature` debe derivar `issue` de la URL y copiar `roadmap` del requisito, usando `null` por cada vínculo ausente. Si las referencias discrepan, se toman las de `requirements.md`.
- FR-004: `plan-feature` debe generar `plan.md` v1 con los campos de frontmatter `aisy_plan: 1`, `id`, `title`, `requirements`, `issue`, `roadmap`, `branch` y `depends_on`, cuya lista contiene IDs de plan. Los contadores se derivan de las tareas. Las tareas nuevas del plan se generan en `[ ]`.
- FR-005: El formato debe reconocer lotes mediante `^## \S+ (\d+) · (.{1,80})$`, con numeración creciente desde 1. Dentro de un lote, las tareas deben seguir `^- \[( |x|blocked|-)\] (T\d{2}) · (?:@([a-z0-9][a-z0-9-]*) · )?([^:\n]{1,80}): (.{1,500})$`. Cada tarea puede llevar hasta una sublínea contigua por etiqueta con el formato `^  - (Check|Evidence|Reason): (.{1,300})$`. Las dudas se representan con casillas sin ID de tarea.
- FR-006: El estado `[x]` requiere `Evidence`, `[blocked]` y `[-]` requieren `Reason`, y `[ ]` admite `Check` sin `Evidence` ni `Reason`. El lector normaliza `[X]` a `x`. La evidencia puede registrar un comando y su resultado, enlazar a un artefacto de la carpeta o recoger confirmación explícita de la persona en una tarea `@human`.
- FR-007: Cada tarea debe conservar su ID único al editarla. Las altas reciben el mayor número más uno y las bajas quedan en el plan con `[-]` y `Reason`. El orden del archivo define el de ejecución. El límite es de 99 tareas y 8.000 caracteres de preámbulo, con el detalle excedente en `design.md`.
- FR-008: En el paso 5a, `plan-feature` debe validar el contrato v1 y sus límites antes de comunicar éxito. Si el plan existente tiene tareas en un estado distinto de `[ ]`, debe conservarlo y remitir a `clarify`. La lectura habitual de planes v0 es de mejor esfuerzo y de solo lectura. Para continuar un v0 con tareas pendientes, se requiere una migración explícita a v1 autorizada por la persona responsable en la rama activa del plan. La migración debe conservar los estados y la evidencia ya registrados y solicitar la evidencia que falte para validar las tareas completadas antes de darla por terminada.
- FR-009: Al editar un plan, `clarify` debe usar su copia en el worktree si existe y comunicar la ruta. Puede editar el preámbulo y el contenido de tareas `[ ]` o `[blocked]` y agregar tareas con nuevos IDs. Debe conservar el `id` del plan, los `Txx` existentes y los bloques `[x]`. Solo puede descartar una tarea elegible o devolver una bloqueada a pendiente si la persona lo pide explícitamente. Las dudas se registran como casillas sin `Txx`. Cuando ya se asignó `T99`, debe mantener los IDs existentes y tramitar las tareas adicionales en otro plan.
- FR-010: `clean-feature` debe clasificar un plan como completo cuando tiene al menos una tarea y todas están en `[x]` o `[-]`. Si existe una tarea `[blocked]`, debe omitir el cierre del issue y conservar el estado de la fila del roadmap.
- FR-011: `plan-feature` y las variantes nativas del agente `tester` deben reconocer `design.md` y `verification.md` como artefactos opcionales. `design.md` recoge el diseño que amplía el plan y `verification.md` permite conservar comandos, versiones relevantes, resultados y limitaciones. `Evidence` puede enlazar a esos documentos.
- FR-012: `ai-toolkit/README.md` debe publicar la gramática v1 y el esquema JSONL para lectores externos. El contrato de lectura enumera worktrees con `git worktree list --porcelain`, descubre planes en `specs/*/plan.md`, agrupa por `id` y prioriza el worktree con `branch` activa, luego `git show <branch>:<ruta>` y finalmente el árbol principal. El lector genera una línea por plan y otra por tarea en stdout. El estado editable y versionado reside en `plan.md`.
- FR-013: El registro JSONL `kind: plan` debe especificar `kind`, `repo`, `plan`, `grammar`, `issue`, `roadmap`, `branch`, `source` (`worktree`, `branch` o `main`), `total`, `done`, `dropped`, `blocked`, `pending` y `complete`. El registro `kind: task` debe especificar `kind`, `plan`, `task`, `batch`, `agent`, `state`, `title` y `reason`.

### Key Entities

- **Feature e ítem del roadmap**. El `id` de la feature identifica su carpeta y plan. El ID del ítem vincula la feature con el roadmap y la URL canónica identifica su issue.
- **Plan v1**. Documento Markdown con frontmatter, preámbulo, lotes y tareas en orden de ejecución.
- **Tarea**. Bloque identificado por `Txx` dentro de un plan, con estado, título, descripción y, según el caso, agente, check, evidencia o razón.
- **Proyección JSONL**. Registros derivados de la copia efectiva del plan, enlazados por su `id`.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Una feature recién especificada que tenga issue y fila de roadmap se puede seguir desde la carpeta y los requisitos hasta los campos equivalentes en un plan v1 válido.
- SC-002: La revisión de un plan con una duda abierta y una tarea bloqueada identifica solo la tarea como bloqueo. Tras resolverla, las tareas completadas o descartadas permiten evaluar el resto de las condiciones de cierre.
- SC-003: Una edición de `clarify` en la copia activa deja intactos el `id` del plan y los IDs y la evidencia de las tareas completadas.
- SC-004: Una persona puede consultar la gramática y deducir de la copia efectiva los registros JSONL y los conteos de avance conforme al contrato publicado.

## Assumptions

- El contrato se aplica a Claude Code y Codex CLI. El instalador conserva su modelo sin dependencias de runtime. El lector JSONL se desarrolla fuera del toolkit.
- 005 aplica el contrato a la ejecución y persistencia de tareas, 006 al ciclo de vida del roadmap y 007 al bucle agéntico. 008 también modifica algunas de las mismas skills.
- La carpeta y rama 004 conservan el nombre asignado para este borrador. El contrato de identificadores describe el resultado futuro de esta feature.
- T19 se aplaza. Esta entrega conserva la validación del paso 5a. Se reconsiderarán el verificador de gramática en CI y el control automático del diff por tarea si se documentan discrepancias entre skills o ediciones incorrectas de planes v1.

## Existing Behavior & Coverage

- Change boundary: `specify-feature` asigna prefijos `NNN` consultando las carpetas presentes. `plan-feature` genera casillas sin ID y el paso 5a revisa cobertura y validación. `clarify` escribe dudas abiertas con `- [ ]`, y el criterio de `clean-feature` incluye planes con `[blocked]` cuando faltan tareas `[ ]`. Los planes 001 y 003 muestran lotes sin IDs de tarea.
- Change boundary: 001 y 003 conservan un `verification.md` y 003 incluye un `design.md`. Las variantes `ai-toolkit/agents/claude/tester.md` y `ai-toolkit/agents/codex/tester.toml` piden reportar con evidencia y carecen de un contrato para esos archivos.
- Related coverage: `.github/workflows/verify.yml` ejecuta `verify-aisy-install-matrix.ps1` para comprobar instalación de skills y agentes, `verify-aisy-prefix.ps1` para validar nombres y rutas declaradas y `verify-observability.ps1` para verificar la observabilidad. Dentro del alcance revisado, la gramática y el comportamiento de estas skills se verifican manualmente.
- Inspection limits: Se revisaron las instrucciones de las skills, los planes de ejemplo y las comprobaciones declaradas en CI. La inspección fue de solo lectura.
