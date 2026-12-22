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
Resumen: Lote 2, ciclo 2, ronda 2 (b890978). Distinguir planes vigentes inválidos de fuentes retiradas. No acreditar entregas y aprobaciones que contradicen la copia vigente. Probar restauración en T08.
Evidencia: [T05](plan.md)

### T06

Estado: blocked
Resumen: Lote 2, ciclo 2, ronda 2 (b890978). Conservar los conflictos de ejecución y dictamen del histórico si caduca uno de los segmentos, reflejarlos en cobertura e impedir atribuciones a la invocación superviviente. Probar reconsolidación y relectura en T08.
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
Ciclo: 2
Estado: blocked
Motivo: Agotadas dos rondas. T05 debe distinguir los planes vigentes inválidos de los retirados y T06 mantener los conflictos de ejecución y dictamen cuando caduquen segmentos.

#### Ronda 1

Punta: 6b69b7a159eae4a564912a2ec3e8f60144a6e181
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T05 · Set-Observability.ps1:2596–2624 y verify-observability.ps1:2255. Al caducar el JSONL, un cierre archivado vuelve a completed y 1/1 aun con una revisión vigente invalidada. Contrastar las entregas archivadas del mismo plan y worktree con las fuentes vigentes. Conservar unknown ante contradicción y proteger el histórico válido al retirar el worktree. Probar la caducidad en T08.
2. T06 · Set-Observability.ps1:1439–1464,2421–2436,2773–2783. Con dos propietarios incompatibles y un único hook, al perder un segmento el informe duplica la duración y los tokens. Resolver la propiedad sobre las actividades conservadas y las recién leídas, mantener el conflicto y dejar el evento una sola vez sin atribución. Probar la pérdida parcial de segmentos y los filtros temporales en T08.

#### Ronda 2

Punta: feeb6f59998a4a63e63f61c50a77b645e7f0a5d8
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T05 · Set-Observability.ps1:1564–1573,2201–2202,2710–2722. Con PASS cambiado a in_progress y [blocked] sin Reason, el lector descarta la procedencia del plan vigente inválido y recupera 1/1 cierres y aprobaciones del histórico. Distinguir origen inválido de retirado, mantener sin acreditar las entregas y aprobaciones contradictorias y probar la restauración en T08.
2. T06 · Set-Observability.ps1:2104–2110,2403–2405,2530–2574. Al caducar solo un segmento, una ejecución y un dictamen reclamados por dos invocaciones se atribuyen a la superviviente pese a conflict = true en el histórico. Conservar ambos conflictos y su cobertura durante la combinación e impedir la atribución. Probar pérdida parcial, reconsolidación y relectura en T08.
