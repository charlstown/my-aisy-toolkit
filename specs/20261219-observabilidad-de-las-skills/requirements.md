# Observabilidad de las skills
Feature Branch: 20261219-observabilidad-de-las-skills
Roadmap Item: F3.11

Created: 2026-12-19

Status: Draft

Input: User description: "Mejorar la observabilidad del framework para saber cómo funciona cada skill, qué provoca retrabajo y si una versión nueva mejora los resultados, usando también las decisiones, ejecuciones y revisiones que ya se guardan."

## User Scenarios & Testing (mandatory)

### User Story 1 - Identificar qué skill se ejecutó y qué consiguió (Priority: P1)

Quien mantiene el toolkit quiere saber qué versión de una skill utilizó cada repositorio en Claude Code o Codex y si consiguió el resultado esperado. Necesita distinguir las invocaciones con resultado acreditado de aquellas para las que faltan datos.

Why this priority: La comparación entre versiones depende de identificar la copia realmente ejecutada y el desenlace de cada invocación.

Independent Test: Consultar dos invocaciones de una misma skill con versiones identificables y resultados distintos. Contrastar el informe con la evidencia de cada ejecución, incluida una petición al modelo que terminó correctamente antes de un bloqueo.

Acceptance Scenarios:

1. Dadas dos invocaciones en un mismo turno, cuando se consulta su actividad, cada una tiene identidad propia, runtime, versión efectiva si consta y su propio resultado. Las llamadas sin vínculo verificable quedan sin atribuir.
2. Dada una petición al modelo completada y una tarea que requiere intervención humana, cuando se evalúa la skill, el informe refleja el estado funcional que acredita la evidencia y distingue la intervención del resultado técnico de la petición.
3. Dadas una copia oficial y otra modificada localmente de la misma skill, cuando se comparan sus ejecuciones, el informe las distingue por la huella de cada `SKILL.md` y muestra la versión oficial solo donde se haya verificado. Una actualización posterior conserva la identidad registrada en cada invocación.
4. En la primera instalación del toolkit en un repositorio compatible, el agente explica brevemente para qué sirve la observabilidad, dónde se guardan los archivos y cómo activarla después. Inmediatamente a continuación pregunta si se desea activarla. Si la persona acepta, el agente inicia el flujo de activación para el destino elegido.
5. Si la persona elige «Ahora no», la instalación termina con la captura desactivada. En otra sesión, al pedir «Activa la observabilidad», el agente encuentra la guía en las instrucciones del proyecto y puede activarla sin reinstalar el toolkit.
6. Si `aisy-plan-feature` declara que ha terminado, el informe acredita la finalización cuando se verifica el `plan.md` generado en esa invocación. La presencia de un plan anterior por sí sola resulta insuficiente.
7. Cuando una skill exclusivamente conversacional indica de forma explícita que ha cumplido su objetivo, el informe registra el cierre sin guardar el contenido de la conversación.

### User Story 2 - Localizar el origen del retrabajo (Priority: P2)

Quien revisa un proyecto quiere seguir una corrección desde el dictamen del juez hasta la tarea, los artefactos y las decisiones implicadas. Así puede valorar si conviene mejorar la especificación, la planificación o la ejecución.

Why this priority: Una segunda ronda puede resolver varios hallazgos distintos. La cifra de rondas por sí sola deja abierta la causa de cada corrección.

Independent Test: Partir de un lote con cambios solicitados y posterior aprobación. Cotejar los hallazgos, las intervenciones humanas y las correcciones con el plan, la memoria de revisión y las evidencias disponibles.

Acceptance Scenarios:

1. Dado un lote con varios hallazgos en la primera ronda y un `PASS` en la segunda, cuando se resume su revisión, figura un lote aprobado tras correcciones. Se conservan las dos rondas y los motivos acreditados de los hallazgos.
2. Dada una tarea que se detuvo para una decisión humana y luego se completó, cuando se reconstruye su historia, se distinguen la espera, la reanudación y el resultado final. La decisión solo se clasifica como defecto si hay evidencia que lo justifique.
3. Dado un hallazgo vinculado a una tarea cuya causa de origen se desconoce, cuando se agrupan motivos por skill, se muestra la tarea afectada y queda pendiente la atribución causal.

### User Story 3 - Comparar resultados entre versiones y repositorios (Priority: P3)

Quien decide qué skills optimizar quiere consultar un informe automático con resultados comparables, también después de retirar los worktrees de features integradas.

Why this priority: El histórico permite comprobar si una modificación reduce el retrabajo y detectar cuándo la cobertura resulta insuficiente para concluirlo.

Independent Test: Comparar dos versiones con distinta cobertura, repetir la consulta tras la limpieza de un worktree y contrastar los agregados conservados con los resultados previos.

Acceptance Scenarios:

1. Dados repositorios con distintas fuentes activas, cuando se genera el informe, cada indicador muestra su población evaluable y sus límites de cobertura. Los datos ausentes quedan identificados.
2. Dado un plan cuyo worktree se retira, cuando se consulta el periodo conservado, el agregado histórico sigue disponible, se cuenta una sola vez y el plan retirado queda fuera de la actividad vigente.

## Edge Cases

- Un corte de sesión puede dejar un inicio abierto. Si el resto de la evidencia tampoco confirma el desenlace, este permanece indeterminado.
- Dos worktrees pueden compartir identificadores de plan y tarea, o reutilizar una ruta en momentos distintos. El análisis distingue las series de origen y señala los conflictos sin resolver.
- Una skill puede producir un documento sin tener un plan asociado. El vínculo con una tarea es opcional.
- Si dos runtimes miden conceptos diferentes o faltan límites temporales fiables, el informe separa las mediciones disponibles e indica qué comparaciones quedan sin soporte.
- Una actualización o reinstalación conserva la elección previa. Si el entorno carece de los requisitos de activación, el agente explica la limitación y permite terminar la instalación.

## Requirements (mandatory)

### Functional Requirements

- FR-001: La primera entrega cubre todas las skills del catálogo en Codex y Claude Code. Con la observabilidad habilitada, cada invocación observable debe tener un identificador propio y registrar la skill, el runtime, el origen, la versión efectiva y el resultado funcional. La huella digital del `SKILL.md` realmente utilizado identifica la versión efectiva. El informe añade la versión oficial del toolkit cuando se verifica su correspondencia con esa copia. Si falta la huella verificable, la versión efectiva queda como desconocida. El análisis detallado de decisiones, reintentos, herramientas, agentes y revisiones se aplica inicialmente a `aisy-specify-feature`, `aisy-plan-feature` y `aisy-implement-feature`.
- FR-002: El sistema debe evaluar cada invocación según el objetivo y los criterios de cierre de la skill. Si requiere entregables, debe verificar que los resultados de esa invocación cumplen dichos criterios. En una skill exclusivamente conversacional basta una señal explícita de cumplimiento del objetivo. Debe distinguir la finalización, el bloqueo, el abandono y la entrega parcial según la evidencia funcional disponible. Si una interrupción deja el desenlace sin acreditar, el resultado queda como desconocido. El éxito técnico de una petición al modelo, una herramienta o un agente por sí solo resulta insuficiente para acreditar la finalización.
- FR-003: Debe relacionar las invocaciones con agentes, herramientas, planes, tareas, artefactos, lotes, ciclos, rondas y decisiones cuando exista un vínculo verificable. Compartir turno o proximidad temporal resulta insuficiente.
- FR-004: Debe distinguir iteraciones, reintentos, aclaraciones, decisiones e intervenciones humanas de las correcciones derivadas de la revisión. Cada hallazgo se clasifica por el motivo documentado (requisitos, planificación, implementación, verificación, entorno o desconocido). Solo se atribuye el origen a una skill si el hallazgo o la evidencia de la corrección identifica su intervención concreta. La tarea que recibe la corrección se registra por separado.
- FR-005: Al solicitar el análisis, debe generar automáticamente un informe local en Markdown para el repositorio actual y el periodo conservado, con opción de indicar otros repositorios y fechas. Debe agrupar por skill, versión, runtime y repositorio los resultados, el retrabajo y las aprobaciones en primera ronda. Cada indicador muestra el periodo, la unidad, el numerador y denominador cuando corresponda, y los casos sin datos. Al comparar versiones se mantiene la misma definición del indicador y unidad de análisis dentro de cada skill, runtime y repositorio. Los grupos con mediciones incompatibles se presentan por separado y las diferencias de cobertura quedan visibles.
- FR-006: Debe informar de duración, uso de herramientas, delegaciones y tokens solo cuando la medida se pueda atribuir a la invocación. Debe mantener separadas las métricas de distinta semántica y distinguir valores ausentes de ceros observados.
- FR-007: Debe conservar en el clon los agregados diarios de trabajo cerrado por skill, versión, runtime y categoría de resultado o retrabajo, con las bases de cálculo de cada indicador. Al retirar un worktree, los agregados permanecen consultables durante su plazo y quedan fuera de la actividad actual. Releer las fuentes debe contar cada caso una sola vez. Se aplica el plazo local configurado en `retentionDays` (7 días por defecto) desde el cierre, sin reiniciarlo al consultar o limpiar. El usuario puede borrar el histórico agregado del clon a petición sin afectar a los planes, las revisiones ni los registros de origen.
- FR-008: La captura debe seguir siendo local y voluntaria. Debe preservar las exclusiones de contenido sensible, incluidos prompts, respuestas, argumentos, entradas y salidas de herramientas, secretos y transcripciones. Un fallo de captura debe permitir que continúe el trabajo de la skill.
- FR-009: Debe admitir registros anteriores con cobertura parcial, respetar la independencia entre hooks y registro de ejecución y conservar la autoridad del plan y las revisiones sobre el estado del trabajo.
- FR-010: En la primera instalación del toolkit en el repositorio, tanto desde `setup-ai.md` como desde los lanzadores nativos, el agente debe ofrecer una única pregunta de activación voluntaria, independiente de la elección de perfil. Justo antes debe explicar la utilidad, la ubicación local real de los archivos y la posibilidad de pedírselo más adelante, en tono conversacional, breve y directo, en el idioma del usuario. Solo una respuesta afirmativa explícita autoriza la activación. La guía de activación debe aprovechar las elecciones ya confirmadas y pedir solo los datos que falten.
- FR-011: El bloque gestionado que se instala en `AGENTS.md` debe incluir un comentario legible por el agente que vincule la petición «Activa la observabilidad» con la acción `Enable` de la [guía de activación](https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md). El comentario debe estar disponible aunque se posponga la activación, respetando los permisos del bloque y la importación existente de `AGENTS.md` en Claude Code. Leer el comentario por sí solo no autoriza la captura.

Ejemplo orientativo para un clon con el directorio Git en `.git`. En un worktree se indica la ubicación del directorio Git común de ese clon.

> La observabilidad te ayuda a ver cómo funcionan las skills y dónde se repite trabajo. Guarda los datos en tu equipo, en `.git/aisy/observability/`. También puedes pedirme que la active más adelante.
>
> ¿Quieres activarla ahora?

### Key Entities

- Invocación de skill: identificador individual, nombre de la skill, huella del archivo utilizado, versión oficial si se acredita, runtime, procedencia, resultado y evidencia disponible.
- Evidencia de trabajo: relación acreditada con una tarea, decisión, artefacto, llamada o revisión, con su procedencia y límites de atribución.
- Hallazgo: problema documentado en una ronda, motivo, corrección y vínculo causal cuando se conoce.
- Agregado histórico: medidas de una población y periodo definidos, con su cobertura y unidades.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Dos invocaciones de una misma copia tienen identificadores distintos y comparten huella. Al modificar el contenido de la skill, la siguiente invocación queda en un grupo distinto, incluso si se desconoce la versión oficial. Los registros sin huella quedan fuera de la comparación entre versiones.
- SC-002: En una muestra con un lote aprobado a la primera y otro aprobado tras una corrección, el informe muestra una aprobación inicial de dos lotes evaluables y dos aprobaciones finales.
- SC-003: Si falta el desenlace de una invocación, se puede identificar esa carencia y comprobar qué casos sustentan la tasa de finalización. Si ninguno es evaluable, la tasa figura como no disponible.
- SC-004: Para el mismo periodo conservado, los agregados de trabajo cerrado coinciden antes y después de retirar el worktree y de repetir la consulta.
- SC-005: En una primera instalación compatible aparece una sola oferta con la explicación inmediatamente anterior. Tras posponerla, una nueva sesión puede localizar la guía y tramitar la activación a petición del usuario. Una actualización posterior conserva la elección sin repetir la oferta.
- SC-006: Ante una entrega verificada, un cierre conversacional explícito y una sesión interrumpida sin desenlace acreditado, el informe contabiliza dos finalizaciones y un resultado desconocido. Permite distinguir qué evidencia respalda cada finalización.

## Assumptions

- El objetivo es decidir qué skills conviene optimizar a partir de evidencia comparable. Las diferencias entre proyectos o versiones requieren interpretación antes de atribuir una causa.
- La versión efectiva identifica el contenido utilizado durante la invocación. El tag actual del repositorio por sí solo resulta insuficiente para identificar una copia instalada anteriormente.
- Las pruebas reales de esta entrega se realizarán exclusivamente en Codex. La validación en Claude Code queda pendiente en la [issue #111](https://github.com/charlstown/my-aisy-toolkit/issues/111) y se informará como tal hasta disponer de resultados propios.
- Por delegación del usuario, los criterios de clasificación y atribución (FR-004), el formato del informe y las reglas de comparación (FR-005) y la conservación de agregados (FR-007) son decisiones técnicas de esta especificación.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/observability/Observe.ps1` correlaciona eventos por prompt o turno y reconoce algunas invocaciones explícitas de Claude Code. Los hooks de Codex carecen de atribución directa a una skill. El registro v1 de `ai-toolkit/README.md` sigue tareas en `.aisy/execution` por worktree. Los pasos 4d y 4e de `aisy-implement-feature` conservan resultados y revisiones en el plan, `progress.md` y Git. Al retirar el worktree, `aisy-clean-feature` elimina el registro local verificado. La novedad es relacionar esta evidencia por invocación y versión y conservar resultados agregados.
- Related coverage: `.github/scripts/verify-observability.ps1` comprueba la atribución de Claude al evento que la acredita, la exclusión de argumentos, los campos nativos de Codex y la retención configurable. `.github/scripts/verify-execution-record.ps1` valida ejemplos v1, suscripción, cierres `stopped`, derivación D1–D8 y retirada del worktree en Git. Ambos figuran en `.github/workflows/verify.yml`.
- Instalación: `ai-toolkit/instructions/agents-block.md` ya indica cómo encontrar la guía y dónde se guardan los datos. El paso 4a de `setup-ai.md` y los lanzadores gestionan ese bloque. `.github/scripts/verify-aisy-install-matrix.ps1` comprueba la fuente, los marcadores y el paso de instalación. Quedan por verificar la oferta inicial y la activación posterior en otra sesión.
- Inspection limits: Se revisaron las aserciones sin ejecutar las pruebas. Los casos inspeccionados cubren fuentes individuales y dejan pendiente verificar la correlación completa por skill, la comparación de versiones y la conservación de agregados.

## Spec impact

- `specs/product-spec.md#Operating contract`: incluir la oferta voluntaria en la primera instalación de cada repositorio.
- `specs/product-spec.md#Re-installation / update`: conservar la elección previa sin repetir la pregunta.
- `specs/product-spec.md#Local observability (optional)`: explicar la activación inicial o posterior, los resultados de las skills y la cobertura.
- `specs/product-spec.md#🩺 Operations`: describir los informes locales, los límites de captura y la conservación del histórico.
- `specs/tech-spec.md#📋 Logging`: definir identidad, versión, resultado, protección de datos y compatibilidad con registros anteriores.
- `specs/tech-spec.md#🧪 Testing Strategy`: recoger los riesgos de atribución, recuento, cobertura y retención tras la limpieza.
- ``specs/tech-spec.md#`setup-ai.md` — Installation instructions``: describir la oferta inicial y el paso de las decisiones confirmadas a la guía de activación.
- `specs/tech-spec.md#ADR-009: Separate opt-in Windows PowerShell observability`: documentar cómo se invoca el flujo independiente desde el instalador con autorización expresa.
- `specs/tech-spec.md#ADR-018: Verified insertion of a managed block into existing instruction files`: describir el comentario que permite al agente encontrar la guía en sesiones posteriores.
- `specs/tech-spec.md#ADR-010: Git-local storage and asynchronous hook contract`: precisar la relación entre eventos nativos y evidencias de invocación.
- `` specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md` ``: explicar el uso de ciclos, rondas y hallazgos como evidencia de retrabajo.
- `specs/tech-spec.md#ADR-019: Presence-activated execution record in the plan worktree`: delimitar la correlación con las series de tareas y el histórico tras retirar el worktree.
- `specs/ui-spec.md#Observabilidad local opcional`: explicar en el README la oferta inicial, la activación posterior y el alcance de los informes.
