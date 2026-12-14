# Progreso

Plan: 20261214-instrucciones-agents-md

## Tareas

### T01

Estado: x
Resumen: Las sesiones reales confirman la carga de AGENTS.md supuesta; quedan tres matices de diseño para T03.
Evidencia: [verification.md](verification.md#t01--carga-en-sesiones-reales)

### T02

Estado: x
Resumen: Creada la fuente del bloque y declarada en catalog.yaml con la clave instructions (ruta única).
Evidencia: [plan.md](plan.md) (T02)

### T03

Estado: x
Resumen: setup-ai.md valida instructions y añade el Step 4a; dejar un bloque distinto no impide crear o añadir el import.
Evidencia: [plan.md](plan.md) (T03)

### T04

Estado: x
Resumen: Las plantillas de Claude y Codex incorporan la clave instructions y su Step 4a; la de Codex no toca CLAUDE.md.
Evidencia: [plan.md](plan.md) (T04)

### T05

Estado: x
Resumen: La ruta Other copia el bloque en AGENTS.md solo con evidencia oficial y lo informa en otro caso como omitido.
Evidencia: [plan.md](plan.md) (T05)

## Lotes

### Lote 1

Tareas: T01
Base: 4c41bd15f5893f80530fc32741013fa398aa35f4
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 93bf95e0ddc302ff4f1139c41a63d2ee91d00082
Requisitos: dad0f82551aa8aea766896d70b8d3e0435d46e76
Resultado: PASS

### Lote 2

Tareas: T02, T03, T04, T05
Base: 93bf95e0ddc302ff4f1139c41a63d2ee91d00082
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: 8ac7b494a3e2ed332a213f2ea4b44e8cc2a3bcc1
Requisitos: 118cc558c5ec498eb5529fa3585e832a8eb65ea8
Resultado: in_progress
