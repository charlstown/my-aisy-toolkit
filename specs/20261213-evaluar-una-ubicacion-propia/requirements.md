# Ubicación propia para la observabilidad local y herencia en worktrees
Feature Branch: 20261213-evaluar-una-ubicacion-propia
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/76
Roadmap Item: F2.1

Created: 2026-12-13

Status: Draft

Input: User description: "Evaluar y definir una ubicación propia para la observabilidad local de My AIsy Toolkit (por ejemplo `.aisy/observability/`), accesible para personas y futuras herramientas, conservando el comportamiento compartido entre worktrees. Ampliación en un comentario de la issue: si la observabilidad está activada en el checkout principal, todo worktree creado después debe registrar eventos desde su primera sesión, sin ejecutar `Enable` en cada uno."

## User Scenarios & Testing (mandatory)

### User Story 1 - Los worktrees nuevos heredan la observabilidad (Priority: P1)

Quien activa la observabilidad en el checkout principal quiere que cualquier worktree creado después registre eventos desde su primera sesión, sin ningún paso manual.

Why this priority: sin herencia, el almacenamiento compartido entre worktrees pierde buena parte de su sentido y se pierden los eventos del trabajo aislado.

Independent Test: activar la observabilidad en el checkout principal, crear un worktree, abrir una sesión del agente en él y comprobar que genera registros.

Acceptance Scenarios:

1. Given la observabilidad activada en el clon, When se crea un worktree con `git worktree add` y se abre en él una sesión del agente, Then la sesión registra eventos sin ejecutar `Enable`.
2. Given la observabilidad activada en el clon, When una skill del toolkit crea un worktree, Then sus sesiones registran eventos igual que en el caso anterior.
3. Given la observabilidad activada en el clon, When se desactiva sin indicar alcance, Then deja de registrarse en todos los worktrees.
4. Given la observabilidad activada en el clon, When se desactiva solo en un worktree mediante la opción específica, Then ese worktree no registra y los demás siguen registrando.
5. Given la observabilidad desactivada en el clon, When se trabaja en cualquier worktree, Then no se registra nada, sea cual sea el ajuste de ese worktree.

### User Story 2 - Datos localizables (Priority: P2)

Una persona, o un futuro plugin o panel, quiere saber dónde están la configuración y los registros y si la captura está activa. La ubicación se mantiene en `aisy/observability/` bajo el directorio Git común.

Why this priority: `.git` está oculto en el Explorador; sin una forma de localizarlos, los datos cuesta encontrarlos.

Independent Test: localizar configuración y registros desde el checkout principal y desde un worktree con la acción `Status` o siguiendo solo la documentación.

Acceptance Scenarios:

1. Given la observabilidad instalada, When se ejecuta `Set-Observability.ps1 -Action Status` en cualquier worktree, Then se muestran las rutas absolutas de la configuración y los registros y el estado de la captura, global y de ese worktree.
2. Given una herramienta externa que puede invocar Git, When aplica la regla documentada (`git rev-parse --path-format=absolute --git-common-dir` + `/aisy/observability/`), Then encuentra los datos.
3. Given la captura en varios worktrees, When se retira uno vinculado, Then sus registros siguen disponibles para consulta.
4. Given hooks del usuario ajenos al toolkit, When se activa, desactiva o elimina la observabilidad, Then esos hooks no cambian.

## Edge Cases

- ¿Qué ocurre si el repositorio ya tiene un hook de Git que el mecanismo de herencia necesita, o usa `core.hooksPath`?
- ¿Qué ocurre con un worktree creado con `--no-checkout`?
- En una carpeta sin Git, el instalador avisa de que no habrá observabilidad ni worktrees para paralelizar tareas, y no escribe nada.
- ¿Qué ocurre al mover el repositorio?
- ¿Qué ocurre al eliminar el checkout principal o un worktree vinculado?
- ¿Qué ocurre si la configuración o los hooks de un worktree nuevo no pueden escribirse sin tocar un fichero trackeado por Git?

## Requirements (mandatory)

### Functional Requirements

- FR-001: System MUST mantener el escritor, la configuración y los registros en `aisy/observability/` bajo el directorio Git común, y documentar esa decisión y qué se comparte por clon y qué por worktree.
- FR-011: Users MUST be able to consultar con la acción `Status` las rutas de los datos y el estado de la captura.
- FR-012: System MUST documentar la regla para localizar los datos desde herramientas externas y que `.git` está oculto en el Explorador.
- FR-003: System MUST mantener la captura y la consulta desde varios worktrees, también tras retirar un worktree vinculado.
- FR-004: System MUST definir la exclusión de Git, las colisiones con hooks existentes y el comportamiento al mover el repositorio o eliminar el checkout principal.
- FR-005: System MUST registrar eventos en los worktrees creados después de la activación en el checkout principal, sin pasos manuales, tanto si los crea una skill del toolkit como `git worktree add`, mediante un mecanismo que se elegirá tras un PoC en ambos runtimes
- FR-006: System MUST cumplir FR-005 en Claude Code y en Codex CLI sin ningún paso manual por worktree; documentar una limitación no basta.
- FR-007: Users MUST be able to activar o desactivar la observabilidad para todo el clon, incluidos los worktrees ya existentes; este es el alcance por defecto.
- FR-010: Users MUST be able to desactivar la captura solo en un worktree mediante una opción no predeterminada. No existe la activación por worktree: con la observabilidad desactivada en el clon no se registra en ninguno.
- FR-008: System MUST actualizar la activación, los hooks, la documentación y el ADR correspondiente si cambia el contrato.
- FR-009: System MUST NOT perder registros ni modificar hooks ajenos al activar, desactivar o eliminar.

### Key Entities

- Escritor: script que ejecutan los hooks.
- Configuración: ajustes de captura, compartidos por el clon.
- Registros: eventos JSONL, compartidos por el clon.
- Hooks: registro por runtime y por working tree que invoca al escritor.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: un worktree creado tras la activación registra eventos en su primera sesión con cero pasos manuales, en cada runtime soportado.
- SC-002: una instalación existente conserva todos sus registros y su configuración al actualizarse, sin migración.
- SC-003: configuración y registros se localizan con `Status` o siguiendo solo la documentación.

## Assumptions

- Con la observabilidad activada, registran tanto los worktrees ya existentes como los creados después.
- El soporte sigue limitado a Windows con `powershell.exe`, como hasta ahora.
- El plugin o panel que consumiría los datos queda fuera de alcance; solo motiva la ubicación predecible.

## Existing Behavior & Coverage

- Change boundary: hoy el escritor, la configuración y los registros viven en `aisy/observability/` bajo `git rev-parse --git-common-dir` (ADR-010). Los hooks están en `.claude/settings.local.json` y `.codex/hooks.json`, por working tree y excluidos por `info/exclude`; `Disable` solo actúa sobre el working tree actual y un worktree nuevo nace sin captura. Cambian la herencia, el alcance de la desactivación y se añade `Status`; la ubicación no cambia.
- Related coverage: `.github/scripts/verify-observability.ps1` cubre la instalación bajo `.git` conservando hooks existentes (`Enable installs under .git and appends hooks after the existing ones`), la idempotencia, `Disable`/`Remove` conservando registros, el rechazo de ficheros trackeados o no analizables, el rollback y el escritor compartido entre worktrees (`linked worktrees share one script, which Remove keeps while any of them uses it`). `setup-observability.md publishes the SHA-256 of both scripts` obliga a actualizar los hashes si cambian los scripts. No se ha encontrado cobertura de herencia en worktrees nuevos, de desactivación por worktree ni de `Status`.
- Inspection limits: los tests se han leído, no ejecutado. La issue reporta comprobada la ausencia de captura en un worktree nuevo con Claude Code; Codex CLI no se ha verificado.

## Spec impact

- `specs/tech-spec.md#`ai-toolkit/observability/` — Opt-in hooks`: herencia en worktrees, `Status` y alcance de `Disable` y `Remove`
- `specs/tech-spec.md#ADR-010: Git-local storage and asynchronous hook contract`: se confirma la ubicación con sus compromisos y cambia el registro de hooks
- `specs/tech-spec.md#⚠️ Error Handling`: colisiones y fallos de herencia
- `specs/tech-spec.md#⚠️ Known Limitations`: limitaciones por runtime
- `specs/product-spec.md#Local observability (optional)`: herencia, desactivación y `Status`
- `specs/ui-spec.md#Observabilidad local opcional`: texto del README sobre cómo localizar los registros

## DEFINITION GAP

- [ ] ¿Qué mecanismo debe lograr la herencia en worktrees creados con `git worktree add`? Candidato a probar en el PoC para Claude Code: hook `post-checkout` de Git, que no se dispara con `--no-checkout` ni si el repositorio usa `core.hooksPath`.
- [ ] Confirmar con el PoC que los hooks de Codex CLI pueden escribir en `.git/aisy/` en Windows bajo `workspace-write`.
- [ ] Confirmar con el PoC que Codex CLI permite heredar sin pasos manuales: puede que un worktree vinculado use los hooks del checkout principal y conserve su aprobación (sin verificar).
- [ ] ¿Qué comportamiento se espera al mover el repositorio o eliminar el checkout principal? Hoy los hooks usan una ruta absoluta y hay que ejecutar `Enable` de nuevo.
- [ ] ¿Qué debe ocurrir si en un worktree nuevo el fichero de hooks está trackeado por Git y no se puede escribir?
