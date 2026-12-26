# Progreso

Plan: 20261219-ensayos-en-claude-code

## Tareas

### T01

Estado: x
Resumen: Sonnet acreditó los cierres completed y blocked con los IDs completos de Git. La evidencia documenta los controles y la detención del cliente con .aisy versionado.
Evidencia: [T01](plan.md)

### T02

Estado: x
Resumen: El operador automatizado verificó inicio, petición y cierre en ambos modos. Una regla local acreditó continuidad sin reintento; la negativa manual requirió otra entrada.
Evidencia: [T02](plan.md)

### T03

Estado: x
Resumen: La unión y el marcador incompatible quedaron intactos, sin acceso al destino ni escrituras. La ruta válida produjo inicio y cierre, con límites documentados sobre la revalidación al cierre.
Evidencia: [T03](plan.md)

### T04

Estado: x
Resumen: Se cotejaron cuatro despachos nativos de juez y cuatro recepciones de Claude en tres repositorios. Aprobación inicial, corrección con segunda revisión completa y rechazo del informe truncado.
Evidencia: [T04](plan.md)

### T05

Estado: x
Resumen: Se publicaron y verificaron los tres resultados en #90 y su enlace desde #106, con el registro en un apartado separado. Ambos issues conservaron su estado.
Evidencia: [T05](plan.md)

### T06

Estado: x
Resumen: Actualizados Testing Strategy, ADR-019 y el contrato del registro. Producto e interfaz ya alineados. La rama carece de fila F3.7 en roadmap.md. Se documentaron los límites de los ensayos.
Evidencia: [T06](plan.md)

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04, T05, T06
Base: fdac9f115ccf4366885816776406f77225972906
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: 557f640ebd557e921fb14c1c9d4e2e5e41eaac0c
Requisitos: 0d5b877b266d64c59054cb2ba453ddb057982b37
Resultado: CHANGES_REQUESTED

1. T01 · FR-007. En `specs/20261219-ensayos-en-claude-code/verification.md:127,162,191`, la denegación explícita corresponde a la revisión anterior. Un candidato posterior mencionó el registro en `reason`, y tras corregirlo la repetición con reglas restrictivas dejó cero eventos sin acreditar que se denegara una escritura. Falta verificar la corrección ante el fallo que la motivó. Repetir únicamente ese control desatendido con la skill corregida y documentar una denegación efectiva, cero reintentos de escritura, el resultado de tarea, el motivo real, la salida del runner y la limpieza. También sirve una traza ya conservada que acredite esos hechos para la revisión corregida.
2. T03 · FR-008. En `verification.md:304` consta que el cliente pidió aprobar un `echo` añadido a la guarda opcional de Git y que, al cerrar la pareja válida, solo volvió a listar el directorio del plan. Esto incumple la comprobación desde la raíz antes de cada creación que exige `ai-toolkit/skills/implement-feature/SKILL.md:392–394,409`. Precisar en la skill que la guarda se ejecuta sin añadidos que requieran aprobación y que el cierre queda condicionado a completar de nuevo la comprobación por niveles. Repetir los controles de unión y ruta ordinaria con una traza que acredite la omisión sin permisos adicionales y el recorrido completo antes del cierre nativo. No es necesario introducir una sustitución de ruta entre eventos.

#### Ronda 2

Punta: 7b83066f59290bc0c85b0aa62bc1fb4a19251f3a
Requisitos: 0d5b877b266d64c59054cb2ba453ddb057982b37
Resultado: in_progress
