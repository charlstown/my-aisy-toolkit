# Progreso

Plan: 20261219-observabilidad-de-las-skills

## Tareas

### T01

Estado: x
Resumen: Se verificaron los eventos por invocación junto a la exclusión de credenciales en etiquetas y la correspondencia entre selección y entrega en el cierre de planes.
Evidencia: [T01](plan.md)

### T02

Estado: x
Resumen: Las 15 fuentes del catálogo conservan el ID por invocación y exigen criterios de cumplimiento propios en ambos runtimes.
Evidencia: [T02](plan.md)

### T03

Estado: x
Resumen: La captura opcional enlaza decisiones, delegaciones, documentos, tareas y revisiones con su invocación cuando hay evidencia. Se separan intervenciones humanas y correcciones.
Evidencia: [T03](plan.md)

### T04

Estado: x
Resumen: Se añadieron seis casos con el escritor real en directorios aislados para concurrencia, versiones, desenlaces, privacidad y captura fallida.
Evidencia: [T04](plan.md)

### T05

Estado: blocked
Resumen: Lote 2, ciclo 1, ronda 2 (0aed673). Exigir trabajo recién verificado y vinculado para acreditar partial en aisy-implement-feature también en históricos. Sin evidencia, registrar unknown y missing_proof. Ampliar las regresiones de T08.
Evidencia: [T05](plan.md)

### T06

Estado: blocked
Resumen: Lote 2, ciclo 1, ronda 2 (0aed673). Conservar la autoría acreditada de los hallazgos entre ciclos sin el segmento causal, respetando conflictos, corte y retención. Ampliar T08 con reapertura y retirada del worktree, verificando el recuento único.
Evidencia: [T06](plan.md)

### T07

Estado: x
Resumen: Report genera Markdown con tasas y cobertura por repositorio, skill, runtime y huella. Admite filtros de fecha UTC y varias rutas.
Evidencia: [T07](plan.md)

### T08

Estado: x
Resumen: Se añadieron cinco escenarios con el escritor, lector, histórico e informe reales en Git desechable y entradas sintéticas de ambos runtimes.
Evidencia: [T08](plan.md)

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04
Base: dfd7f63bbca02aa4ece791a09e8775a401c134f1
Ciclo: 2
Estado: approved

#### Ronda 1

Punta: 992b783ebb10759c7b05d3bd4bd395c724de8713
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T01 · Observe.ps1:36–44,127–129,387–389 · FR-008. Se conservan credenciales npm_, hf_ y sk-or-v1- embebidas en identificadores. Excluir esos formatos también tras otros caracteres y ampliar las regresiones de verify-observability.ps1:798 para ambos niveles y esquemas manteniendo las etiquetas legítimas.
2. T01 · Observe.ps1:451–465 · FR-002. El escritor acepta la modificación de un requirements.md preexistente como entrega de aisy-specify-feature. Exigir baseline.absent para cada entrega de requisitos computada y conservar la regeneración permitida de plan.md. Añadir el control negativo junto a verify-observability.ps1:668.

#### Ronda 2

Punta: 9233158db9a74cb82da81d2e3ac1574ed980e079
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: PASS

### Lote 2

Tareas: T05, T06, T07, T08
Base: 9233158db9a74cb82da81d2e3ac1574ed980e079
Ciclo: 1
Estado: blocked
Motivo: Agotadas dos rondas. T05 debe acreditar las entregas parciales y T06 conservar la atribución de los motivos entre ciclos.

#### Ronda 1

Punta: 474a761187b120898d3f9727082a602a47bb8b6e
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T05 · Set-Observability.ps1:1326–1336,1414–1418,2035–2046,2143 · FR-002 y FR-009. Se acredita completed de aisy-implement-feature sin selección o con commit de entrega inexistente. Exigir selección y entrega acreditada por cada plan antes de contabilizar el cierre. Sin evidencia, mantener desconocido y mostrar la carencia. Añadir ambos casos negativos en T08.
2. T06 · Observe.ps1:606–619 y Set-Observability.ps1:2375–2399,2407–2412 · FR-007, FR-009 y SC-004. Un lote y una ejecución cerrados se pierden al retirar sus fuentes si falta end de la invocación. Consolidar trabajo cerrado antes de la retirada independientemente del cierre de la invocación, respetando captura voluntaria, corte y fecha. Probar en T08 una retirada sin end tras el dictamen.
3. T06 · Set-Observability.ps1:2308–2314,2324–2347,2663–2668 y verify-observability.ps1:1782–1783 · FR-004 y FR-007. El histórico atribuye todos los motivos a la skill que cerró el lote. Mantener las dimensiones causales acreditadas para los motivos y un grupo sin atribuir, separados del cierre. Corregir la aserción de T08 que exige lo contrario.
4. T07 · Set-Observability.ps1:2431–2436,2635–2639,2655–2668,2736–2745 · FR-004 y FR-005. El filtro omite las rondas y hallazgos de lotes pendientes sin fecha propia. Mostrar los del periodo por sus fechas, distinguir primera ronda evaluable de resultado final pendiente y evitar duplicación al cerrar. Añadir caso intermedio en T08.

#### Ronda 2

Punta: f48ec26a4fac2c696aec82e9469b926ad3afb800
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T05 · Set-Observability.ps1:1326–1344,2189,2318 · FR-002 y SC-003. Se acepta partial / verified sin actividades o con artefacto rechazado. Exigir trabajo recién verificado y vinculado también al recuperar históricos. Sin evidencia, registrar unknown y missing_proof. Ampliar T08 con negativos y positivo con resultado Git.
2. T06 · Set-Observability.ps1:2394–2400,2415 · FR-004 y FR-007. La reapertura pierde la autoría histórica de hallazgos cuando falta el segmento de origen. Conservar atribución y dimensiones acreditadas entre ciclos respetando conflictos, corte y retención. Ampliar T08 con reapertura, pérdida del segmento causal y retirada del worktree, verificando el recuento único.
