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

Estado: x
Resumen: El lector mantiene el histórico sin acreditar cierres ni aprobaciones mientras la fuente vigente sea inválida. Verificada su restauración en el candidato combinado.
Evidencia: [T05](plan.md)

### T06

Estado: x
Resumen: Los conflictos históricos de ejecución y dictamen se conservan tras caducidad parcial, reconsolidación y relectura. Verificado ClearHistory con preservación de fuentes.
Evidencia: [T06](plan.md)

### T07

Estado: x
Resumen: Report genera Markdown con tasas y cobertura por repositorio, skill, runtime y huella. Admite filtros de fecha UTC y varias rutas.
Evidencia: [T07](plan.md)

### T08

Estado: x
Resumen: Se añadieron cinco escenarios con el escritor, lector, histórico e informe reales en Git desechable y entradas sintéticas de ambos runtimes.
Evidencia: [T08](plan.md)

### T09

Estado: x
Resumen: El bootstrap y ambos lanzadores ofrecen activación voluntaria en la primera instalación. La guía reutiliza decisiones y documenta activación posterior, informe y borrado.
Evidencia: [T09](plan.md)

### T10

Estado: x
Resumen: Los cuatro controles integrados pasaron en Windows con salida 0. La suite de observabilidad completó 74/74 escenarios sobre la revisión candidata.
Evidencia: [T10](plan.md)

### T11

Estado: x
Resumen: Codex autenticado verificó tres invocaciones y sus huellas, con dos documentos entregados y una implementación parcial. Se conservó la evidencia previa del consentimiento.
Evidencia: [T11](plan.md)

### T13

Estado: x
Resumen: El escritor y las 15 skills usan el hook consentido de Codex sin ampliar permisos. Pasaron 76 controles y el transporte con proveedor simulado en ambos motores.
Evidencia: [T13](plan.md)

### T12

Estado: x
Resumen: Alineados 13 puntos de producto, técnica e interfaz y las guías. El roadmap de la rama carece de F3.11. Se distingue el alcance de Codex y la comprobación pendiente de Claude en #111.
Evidencia: [T12](plan.md)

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
Ciclo: 3
Estado: approved

#### Ronda 1

Punta: 3b7d9ed9f6386cba452b50f173a16e8599a3ddd3
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T05 · Set-Observability.ps1:1527–1534,2731–2744 · FR-002 y FR-009. Si el HEAD del worktree vigente también contiene una cabecera inválida, el lector pierde la identidad de la fuente y recupera su aprobación y entrega archivadas. Tras caducar el JSONL, un plan v1 con ruta requirements inválida y registrada en Git devolvió 1/1 en finalización y aprobación final. Conservar la identidad acreditada de la fuente vigente e invalidar esos resultados mientras persista el defecto. Probar la variante registrada en Git en T08 y preservar el histórico de los worktrees retirados.

#### Ronda 2

Punta: bf53781a66ba7b4d43cdc7e884b92de8dfcd4b51
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: PASS

### Lote 3

Tareas: T09, T10, T13, T11, T12
Base: bf53781a66ba7b4d43cdc7e884b92de8dfcd4b51
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: 9b56484adeeef5f8f5d0757aab66dbf10936d075
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: in_progress
