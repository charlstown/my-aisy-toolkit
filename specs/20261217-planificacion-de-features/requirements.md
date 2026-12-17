# Planificación de features
Feature Branch: 20261217-planificacion-de-features
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/89
Roadmap Item: F3.6

Created: 2026-12-17

Status: Draft

Input: User description: "Agrupar en una feature la selección de requisitos sin plan ([#89](https://github.com/charlstown/my-aisy-toolkit/issues/89)) y la recomendación única de implementación al terminar la planificación ([#100](https://github.com/charlstown/my-aisy-toolkit/issues/100))."

## User Scenarios & Testing (mandatory)

### User Story 1 - Encontrar qué falta por planificar (Priority: P1)

Al invocar `aisy-plan-feature` sin ruta, quiero identificar las funcionalidades que necesitan su primer plan y poder solicitar por separado la regeneración de uno existente.

Why this priority: En el caso de #89, cuatro de las cinco carpetas ya tenían plan. El selector obligó a revisar las carpetas para averiguar cuál faltaba.

Independent Test: Preparar cinco carpetas con requisitos, tres con planes pendientes, una con un plan completado y una sin plan. Invocar la skill sin ruta y observar qué carpeta anuncia y qué archivos modifica.

Acceptance Scenarios:

1. Dada una sola carpeta sin plan entre varias con requisitos, cuando inicio la planificación sin ruta, la skill anuncia y selecciona esa carpeta sin pedirme que elija.
2. Dadas varias carpetas sin plan y otras ya planificadas, cuando inicio la planificación sin ruta, veo todas las carpetas con requisitos. Las que necesitan plan aparecen primero y cada carpeta ya planificada indica si admite regeneración.
3. Dadas únicamente carpetas ya planificadas, cuando invoco la skill sin ruta, explica cómo solicitar una regeneración permitida por ruta y se detiene sin modificar los planes.
4. Dada una ruta explícita a requisitos con un plan regenerable, cuando hay otra carpeta sin plan, la skill respeta mi selección y aplica las reglas de regeneración vigentes.

### User Story 2 - Pasar de un plan validado a la implementación (Priority: P2)

Cuando termino de planificar, quiero recibir una única recomendación para ejecutar el trabajo y abrir las PR correspondientes. Decido cuándo empezar.

Why this priority: Tras validar los planes, el menú de #100 exige elegir de nuevo entre revisar y ejecutar.

Independent Test: Revisar el mensaje que sigue al resumen de una planificación correcta y comprobar que la sesión espera una nueva invocación.

Acceptance Scenarios:

1. Dado un plan escrito y validado en Codex, cuando termina la planificación, el resumen concluye con una única sugerencia de `$aisy-implement-feature` en mi idioma.
2. Dados varios planes escritos y validados en Claude Code, cuando termina la planificación, recibo una sola sugerencia de `/aisy-implement-feature` para el conjunto y la ejecución queda a mi iniciativa.
3. Dada una validación pendiente de corrección, cuando la skill se detiene sin obtener un plan válido, informa del problema y omite el cierre de éxito.

## Edge Cases

- Si faltan archivos `requirements.md`, se mantiene el aviso de ausencia de requisitos.
- Un único plan con todas las tareas pendientes también cuenta como existente. Invocar la skill sin ruta conserva ese plan.
- Si existen copias en varios worktrees, rige la precedencia de lectura publicada en `ai-toolkit/README.md`, sección «Reading precedence». Un plan inválido en la copia preferente requiere informar del problema antes de actuar.
- Ante una ruta explícita con progreso, se conserva la derivación a `aisy-clarify` para editar el plan. Los planes heredados y los de versión posterior a la admitida conservan sus protecciones.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Sin ruta explícita, la skill compartida DEBE comprobar la existencia de `plan.md` para cada `specs/*/requirements.md` antes de decidir si corresponde seleccionar, preguntar o detenerse.
- FR-002: La skill DEBE anunciar y seleccionar automáticamente la única candidata sin plan. Con varias candidatas sin plan, DEBE mostrar todas las carpetas con requisitos mediante el mecanismo de preguntas propio de Codex o Claude Code. DEBE presentar primero las que necesitan plan, identificar las demás como ya planificadas e indicar para cada una si admite regeneración.
- FR-003: Si todas las carpetas tienen plan, la skill DEBE explicar la situación y cómo solicitar una regeneración explícita, sin regenerar automáticamente. Si faltan requisitos, DEBE conservar el aviso actual.
- FR-004: La ruta explícita DEBE prevalecer sobre el descubrimiento. La skill DEBE mantener las comprobaciones del paso 1 sobre formato, progreso, identidad de rama y conservación de tareas.
- FR-005: Tras escribir y validar uno o varios planes en el paso 5a, la skill DEBE conservar el resumen y cerrar con una sola recomendación de `aisy-implement-feature` para ejecutar los planes y abrir las PR correspondientes, sin menú A/B ni sugerencia de `aisy-clarify` en ese cierre.
- FR-006: El cierre DEBE usar el idioma del usuario y la sintaxis de invocación de su entorno. La skill DEBE esperar la iniciativa del usuario y omitir el bloque de éxito si se detiene sin un plan válido.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: En el caso de cinco carpetas de #89, la planificación se dirige a la única carpeta sin plan con cero preguntas de selección y conserva los cuatro planes previos.
- SC-002: Cuando todas las carpetas tienen plan y se omite la ruta, se regeneran cero planes y el usuario recibe instrucciones para solicitar una regeneración permitida.
- SC-003: Cada cierre satisfactorio presenta una única recomendación de implementación para el conjunto y genera cero ejecuciones automáticas. Una parada sin plan válido muestra cero bloques de éxito.

## Assumptions

- La selección y el cierre pertenecen a la misma skill compartida por Codex y Claude Code. La referencia a varios planes describe el mensaje final cuando ya se han generado juntos.

## Existing Behavior & Coverage

- Change boundary: En `ae483a8`, el paso 1 de `ai-toolkit/skills/plan-feature/SKILL.md` elige según el número de archivos de requisitos antes de comprobar el plan. El paso 6 ofrece dos opciones tras el resumen. Se aprovechan las reglas de idioma, protección del plan y validación del paso 5a.
- Related coverage: `specs/tech-spec.md` contempla comprobar cero, una y varias candidatas y la precedencia de una ruta explícita en un repositorio desechable. La matriz de instalación y la verificación de prefijos de `.github/workflows/verify.yml` cubren la distribución y los nombres de las skills.
- Inspection limits: En `.github/` y `tools/` no se encontraron comprobaciones directas de la clasificación por plan existente ni de la recomendación final. La inspección fue estática.

## Spec impact

- ``specs/product-spec.md#`default` profile``: describir la selección por ausencia de plan y la recomendación de implementación tras validar.
- ``specs/tech-spec.md#`ai-toolkit/skills/` — Shared skill catalog``: precisar la prioridad de las candidatas sin plan, la ruta explícita y el cierre condicionado a la validación.
- `specs/tech-spec.md#🧪 Testing Strategy`: distinguir la cantidad de requisitos de la cantidad de candidatas sin plan y recoger los resultados observables del cierre.
