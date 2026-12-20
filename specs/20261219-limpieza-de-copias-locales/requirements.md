# Limpieza de copias locales de planes retirados
Feature Branch: 20261219-limpieza-de-copias-locales
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/109
Roadmap Item: F3.9

Created: 2026-12-19

Status: Draft

Input: User description: "Ampliar `aisy-clean-feature` para detectar y retirar con aprobación las copias sin seguimiento de planes cuya retirada ya se integró, incluidas las que quedaron de limpiezas anteriores. Conservar el trabajo local y comprobar el efecto en una nueva lectura de Aisy Tasker."

## User Scenarios & Testing (mandatory)

### User Story 1 - Retirar una copia local de un plan ya retirado (Priority: P1)

Como persona que mantiene el repositorio, quiero saber por qué sigue apareciendo un plan ya retirado, revisar los archivos de su copia local y autorizar únicamente la retirada de los archivos que correspondan a ese plan.

Why this priority: Una copia residual puede seguir apareciendo en el explorador y en Aisy Tasker después de integrar la retirada. La revisión archivo por archivo protege cambios que existen solo en la copia principal.

Independent Test: En un repositorio desechable, deja en la copia principal los archivos sin seguimiento de un plan retirado por una PR ya integrada. Ejecuta `aisy-clean-feature`, comprueba el inventario, aprueba una copia verificada y comprueba su retirada. Incluye un archivo local distinto y un plan pendiente para comprobar su conservación. Realiza una nueva lectura de Aisy Tasker con los casos de última copia y de otra copia efectiva disponible.

Acceptance Scenarios:

1. Dada una retirada integrada y una copia local sin seguimiento verificable que quedó de una ejecución anterior, cuando se invoca la limpieza, se muestran el plan, sus rutas y los archivos candidatos. Tras la aprobación válida y la revalidación, se retiran los archivos aprobados.
2. Dada una copia con archivos propios, contenido inesperado o procedencia dudosa, cuando falta una autorización concreta o falla la revalidación, los archivos afectados se conservan y se muestra el motivo. Los planes pendientes, las especificaciones vigentes y los worktrees de otras funcionalidades se conservan.
3. Dada una copia residual ya retirada, cuando Aisy Tasker vuelve a leer el repositorio, esa copia deja de ser una fuente de datos. El plan puede seguir apareciendo si otra copia efectiva satisface las reglas de descubrimiento.

## Edge Cases

- Si la retirada versionada aún no está integrada, la copia local se conserva.
- Si un archivo cambia entre la propuesta y la ejecución, se conserva hasta que su estado se verifique y quede cubierto por una aprobación válida.
- Si la retirada integrada es anterior y el único trabajo pendiente afecta a archivos sin seguimiento, el resumen de limpieza identifica el commit existente de retirada y el resultado local.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `aisy-clean-feature` DEBE detectar copias de planes sin seguimiento bajo `specs/` en la copia principal de trabajo, tanto al tramitar una retirada como al revisar residuos de retiradas ya integradas.
- FR-002: La propuesta DEBE enumerar las rutas y los archivos de cada copia candidata, indicar la evidencia disponible de retirada e identidad y explicar qué archivos se conservan y por qué.
- FR-003: La skill DEBE acreditar en el historial de integración la identidad y la ruta del plan en una revisión anterior a su retirada. La propuesta ordinaria DEBE incluir únicamente los archivos que coincidan con esa revisión verificable, teniendo en cuenta las conversiones de fin de línea de Git. Justo antes de retirar los archivos aprobados, DEBE revalidar la ruta y el contenido presentados.
- FR-004: La skill DEBE mostrar por separado los archivos propios, inesperados o discrepantes, con su ruta, huella de contenido y motivo. Para retirarlos DEBE contar con autorización expresa para cada archivo concreto y revalidar que sigue siendo el contenido presentado. Si la ruta, la pertenencia al plan o el contenido siguen sin poder verificarse, DEBE conservar el archivo e informar el motivo.
- FR-005: La ampliación DEBE proteger los archivos ajenos al inventario autorizado, las especificaciones vigentes, los planes de entregas pendientes y los worktrees de otras funcionalidades.
- FR-006: El resumen de `aisy-clean-feature` DEBE identificar el plan, los archivos retirados o conservados y el commit que acredita la retirada versionada integrada. Cuando solo se actúa sobre copias sin seguimiento, el resumen es la constancia de esa actuación local y referencia el commit existente. La verificación DEBE documentar qué se observa al releer el repositorio con Aisy Tasker cuando la copia retirada era la última y cuando queda otra copia efectiva.

### Key Entities

- Copia local de plan: carpeta de la copia principal de trabajo y archivos sin seguimiento asociados a la identidad del plan.
- Retirada integrada: evidencia en Git de que los archivos versionados del plan se retiraron de la rama de integración.
- Propuesta de limpieza: inventario de rutas y archivos con su evidencia, decisión aprobada y resultado verificado.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Con una retirada ya integrada, el inventario identifica los archivos residuales de un caso histórico y permite retirar los que se verificaron y aprobaron.
- SC-002: El resultado y el estado del repositorio coinciden con el inventario autorizado. Se conservan las rutas y los contenidos de los archivos no aprobados, de los que cambiaron y de los planes y worktrees ajenos a la operación.
- SC-003: Una nueva lectura en Aisy Tasker deja de usar la copia retirada. Si el plan aún aparece, la comprobación indica si queda otra copia efectiva.

## Assumptions

- El caso de origen usa una copia principal de trabajo Git y planes bajo `specs/`.
- La retirada de archivos versionados sigue el flujo de mantenimiento existente. Las copias locales sin seguimiento requieren su propia comprobación y aprobación dentro de la propuesta.
- La comprobación de Aisy Tasker utiliza su descubrimiento vigente.

## Existing Behavior & Coverage

- Change boundary: [`clean-feature`](../../ai-toolkit/skills/clean-feature/SKILL.md) clasifica los planes de la revisión integrada, retira archivos versionados en la copia de mantenimiento y comprueba los worktrees asociados. La copia principal queda fuera del inventario de retirada. El flujo actual se detiene si no hay planes elegibles y acaba sin commit ni PR cuando no hay borrados versionados. Las PR [#102](https://github.com/charlstown/my-aisy-toolkit/pull/102) y [#108](https://github.com/charlstown/my-aisy-toolkit/pull/108) confirman retiradas versionadas de los casos f01 y f03, respectivamente.
- Related coverage: [`verify-execution-record.ps1`](../../.github/scripts/verify-execution-record.ps1) comprueba que la excepción del registro local excluya únicamente el registro válido, mantenga visibles otros archivos ignorados y retire el registro con el worktree de prueba. La estrategia de pruebas técnica enlaza la verificación de la retirada ordinaria de [#98](https://github.com/charlstown/my-aisy-toolkit/issues/98).
- Inspection limits: La cobertura revisada no verifica el borrado de copias sin seguimiento del checkout principal ni la nueva lectura de Aisy Tasker. Los residuos históricos están descritos en el issue de origen. Esta especificación se basa en inspección de la evidencia y el contrato existentes.

## Spec impact

- `specs/product-spec.md#Ejecución interactiva de planes`: incorporar la retirada de copias locales verificadas y aprobadas tras integrar la limpieza.
- ``specs/product-spec.md#`default` profile``: reflejar esta capacidad en la entrada de `aisy-clean-feature`.
- `specs/tech-spec.md#ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery`: precisar la evidencia, la aprobación y la revalidación para archivos sin seguimiento en la copia principal.
- `specs/tech-spec.md#🧪 Testing Strategy`: incorporar el caso de la copia residual, la conservación de archivos y el descubrimiento después de la retirada.

