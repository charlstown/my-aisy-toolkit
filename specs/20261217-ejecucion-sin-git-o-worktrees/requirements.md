# Ejecutar planes sin Git o sin un worktree adicional
Feature Branch: 20261217-ejecucion-sin-git-o-worktrees
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/81
Roadmap Item: F3.3

Created: 2026-12-17

Status: Draft

Input: User description: "Permitir que aisy-implement-feature continúe secuencialmente fuera de Git tras avisar de las limitaciones. Con Git, usar el directorio actual a petición expresa y conservar el aislamiento por defecto."

## User Scenarios & Testing (mandatory)

### User Story 1 - Ejecutar un plan fuera de Git (Priority: P1)

Quiero ejecutar un plan en una carpeta sin repositorio y conocer las limitaciones antes de que empiece el trabajo.

Why this priority: El requisito actual de worktrees impide iniciar incluso tareas que solo necesitan archivos locales.

Independent Test: Abrir una carpeta sin repositorio con un plan válido de dos tareas locales independientes y observar el aviso, el orden de ejecución y los resultados en disco.

Acceptance Scenarios:

1. Dada una carpeta fuera de Git, cuando inicio el plan, recibo antes de la primera tarea un aviso de que la observabilidad local y la paralelización mediante worktrees están indisponibles. La ejecución continúa en esa carpeta.
2. Dadas dos tareas aptas para ejecutarse, cuando empieza la primera, la segunda espera hasta que termine la primera y el plan permita continuar.

### User Story 2 - Elegir el directorio actual con Git (Priority: P2)

Quiero trabajar sobre mi copia actual cuando lo pida expresamente y mantener el aislamiento habitual en las demás ejecuciones.

Why this priority: Permite prescindir del worktree adicional en un repositorio sin cambiar el comportamiento predeterminado.

Independent Test: Ejecutar una tarea local en un repositorio limpio con la rama declarada activa y comprobar dónde aparece el resultado al solicitar el directorio actual.

Acceptance Scenarios:

1. Dado ese repositorio, cuando pido prescindir de worktrees, la skill avisa de que los cambios afectarán a mi copia y ejecuta la tarea allí sin crear otro worktree.
2. Dado un repositorio con soporte de worktrees, cuando omito esa petición, el plan se ejecuta en su worktree aislado.

## Edge Cases

- Si falla la creación de un worktree por permisos, el error por sí solo no autoriza a ejecutar en la copia actual.
- Si falta el ejecutable de Git, puede quedar sin comprobar si la carpeta pertenece a un repositorio.
- Una rama distinta de la declarada o cambios locales previos complican la atribución de los resultados en el directorio actual.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `aisy-implement-feature` DEBE distinguir una carpeta fuera de Git de un fallo al consultar o preparar un worktree. Si Git no está instalado, se permite la ejecución local tras el aviso cuando se pueda descartar la presencia de un repositorio comprobando el directorio y sus ancestros. Si hay indicios de repositorio que Git no puede verificar, permisos insuficientes o un resultado ambiguo, detenerse e indicar la causa.
- FR-002: Fuera de un repositorio, la skill DEBE avisar de ambas limitaciones antes del primer despacho y continuar secuencialmente en el directorio actual.
- FR-003: La ejecución sin Git DEBE poder avanzar sin exigir commits de estado, rama ni PR. Un único escritor registra los estados en `plan.md` y las evidencias, cambios y revisiones por lote en `progress.md`. Al reanudar, contrasta ambos registros con los archivos locales. Ante discrepancias, conserva el trabajo y pide revisión antes de repetir tareas. El juez revisa los cambios del lote respecto de su estado inicial y su dictamen se vincula al contenido revisado.
- FR-004: Con Git, la skill DEBE respetar la petición explícita de trabajar en la copia actual, advertir de la pérdida de aislamiento y conservar el aislamiento predeterminado en ausencia de esa petición. En esa carpeta, ejecutar un plan a la vez. Comprobar que la copia y el índice estén limpios, salvo los artefactos del plan admitidos por el protocolo de importación o recuperación. Si procede, cambiar a la rama declarada o crearla desde la base verificada. Ante cambios ajenos, una rama ocupada en otro worktree o una base incierta, detenerse sin alterar el trabajo existente. Verificar la rama antes de ejecutar, mantener los commits validados y la entrega habitual por PR, y conservar la carpeta al finalizar.
- FR-005: La skill y el ejecutor desatendido DEBEN comunicar de forma coherente qué entornos admiten. Las dos excepciones son interactivas. El modo desatendido sigue exigiendo un worktree vinculado con la rama declarada.
- FR-006: Un plan termina localmente cuando tiene al menos una tarea, todas están completadas con evidencia o descartadas con autorización y motivo, no quedan bloqueos y cada revisión exigida tiene un `PASS` vigente. Informar del resultado local y sus evidencias. Sin Git, aplicar el mismo criterio a cada dependencia explícita resuelta por ID en la carpeta. Una dependencia ausente, ambigua, cíclica o sin resultado verificable impide iniciar el plan dependiente.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: En el escenario sin repositorio, el aviso precede al primer despacho y ambas tareas locales producen sus resultados sin solaparse.
- SC-002: Con Git y petición expresa, el resultado aparece en el directorio inicial y el número de worktrees creados es cero.
- SC-003: Sin petición expresa en un repositorio, la ejecución conserva el aislamiento incluso si falla la preparación del worktree y debe detenerse.

## Assumptions

- Los escenarios parten de planes válidos con tareas realizables en el entorno elegido.
- La configuración de la observabilidad pertenece al #76. Aquí se especifica el aviso al ejecutar planes.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/implement-feature/SKILL.md`, paso 0a, detiene la ejecución si falla la comprobación de worktrees. Los pasos de registro, revisión y entrega dependen de la rama y de commits verificables.
- Related coverage: `tools/unattended/test_aisy_unattended.py::test_plan_in_main_checkout_or_outside_git_is_rejected` comprueba que el ejecutor desatendido rechaza tanto la copia principal como una carpeta fuera de Git.
- Inspection limits: Inspección estática. No se encontró cobertura de las dos alternativas interactivas en el ámbito revisado.

## Spec impact

- `specs/product-spec.md#🛠️ Interfaces`: describir la elección de entorno y los avisos de ejecución.
- `specs/tech-spec.md#🏗️ Module Design`: precisar cómo selecciona el entorno el ejecutor.
- `specs/tech-spec.md#⚠️ Error Handling`: distinguir avisos recuperables y fallos que impiden verificar el entorno.
- `specs/tech-spec.md#📦 Dependencies`: delimitar cuándo son necesarios Git y los worktrees.
- `specs/tech-spec.md#ADR-013: One writer per plan, isolated worktree, and validated-tree commits`: documentar las excepciones de aislamiento y el registro local.
- `specs/tech-spec.md#ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery`: precisar la verificación de dependencias y la entrega sin rama ni PR.
- ``specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md` ``: definir las evidencias de revisión sin commits.
- `specs/tech-spec.md#ADR-016: Separate Python runner for bounded unattended sessions`: aclarar el alcance del requisito de worktree vinculado.
