# Progreso

Plan: 20261219-observabilidad-de-las-skills

## Tareas

### T01

Estado: blocked
Resumen: Lote 1, ciclo 1, ronda 2 (2db316c). Filtrar credenciales tras separadores en session_id y plan. Exigir que aisy-plan-feature vincule la pareja baseline/artifact con la selección registrada antes de aceptar completed o partial. Añadir regresiones para ambos casos.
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

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04
Base: dfd7f63bbca02aa4ece791a09e8775a401c134f1
Ciclo: 1
Estado: blocked
Motivo: Agotadas dos rondas. T01 debe excluir credenciales tras separadores y cotejar la selección con la evidencia del plan.

#### Ronda 1

Punta: b887ccb4bbc4a9e626900d153b4e7f23d9ddcee5
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T01 · Observe.ps1:36–41,375–382 · FR-008. Se conserva en claro una etiqueta con prefijo de credencial glpat- en session_id y tool_call_id. Reforzar el filtrado de identificadores sensibles y añadir a verify-observability.ps1 una prueba de ausencia de ese formato sintético en el JSONL en ambos niveles de captura.
2. T01 · Observe.ps1:391–439 · FR-002. Dos selecciones de aisy-specify-feature y una entrega acreditada permiten el cierre completo. Exigir cobertura de todas las selecciones registradas para completed y conservar partial para un subconjunto verificado. Añadir a verify-observability.ps1 los casos de cobertura parcial y completa.

#### Ronda 2

Punta: 318bcf01cb5a1f800463844bcdc9b8bb010045fd
Requisitos: fea5266db7723e6fe28e14de77e3f8a041baa594
Resultado: CHANGES_REQUESTED

1. T01 · Observe.ps1:36–41,294–307,375–383 · FR-008. session_id y plan conservan una credencial sintética glpat- tras s: o tras la fecha del plan. Filtrar estos patrones después de separadores y comprobar su ausencia en el JSONL en basic y diagnostic.
2. T01 · Observe.ps1:409–445 · FR-002 y FR-003. aisy-plan-feature acepta el cierre de un plan distinto de la selección registrada. Exigir la pareja baseline/artifact de la selección para completed y partial. Probar selecciones coincidentes y contradictorias y el plan sin cambios en verify-observability.ps1:552–592.
