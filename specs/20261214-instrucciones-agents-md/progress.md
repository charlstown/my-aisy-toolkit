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

### T06

Estado: x
Resumen: La matriz de instalación comprueba la fuente de instructions, sus marcadores y el paso en instaladores y lanzadores.
Evidencia: [plan.md](plan.md) (T06)

### T07

Estado: x
Resumen: README, README-ES, ai-toolkit/README y CHANGELOG describen la gestión de AGENTS.md y CLAUDE.md y el nuevo bootstrap de lanzadores.
Evidencia: [plan.md](plan.md) (T07)

### T08

Estado: x
Resumen: Registrado ADR-018 y alineadas product-spec.md y tech-spec.md con la gestión de AGENTS.md y CLAUDE.md.
Evidencia: [plan.md](plan.md) (T08)

### T09

Estado: x
Resumen: Las comprobaciones estáticas pasan en la rama y detectan marcadores rotos.
Evidencia: [verification.md](verification.md#t09--comprobaciones-estáticas)

### T10

Estado: x
Resumen: Las pruebas en repos desechables no muestran fallos del instalador; quedan casos no verificados y un hueco en la comprobación de carpetas superiores.
Evidencia: [verification.md](verification.md#t10--instalación-en-repos-desechables)

### T11

Estado: x
Resumen: La revisión de la entrega pasa sin hallazgos bloqueantes.
Evidencia: [verification.md](verification.md#t11--revisión-de-la-entrega)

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
Estado: approved

#### Ronda 1

Punta: 8ac7b494a3e2ed332a213f2ea4b44e8cc2a3bcc1
Requisitos: 118cc558c5ec498eb5529fa3585e832a8eb65ea8
Resultado: CHANGES_REQUESTED

1. Ubicación: Step 4a de `setup-ai.md` (ejecución y ambas plantillas) y 5.3 de `setup-other.md` (T03, T04, T05). Problema: si falla la escritura o la verificación de un fichero existente, queda alterado. Corrección: conservar los bytes originales, restaurarlos, verificar su SHA-256 y registrar `failed` indicando si la restauración funcionó.
2. Ubicación: Step 4a de `setup-ai.md` y ambas plantillas (T03, T04), 4.5 de `setup-other.md`. Problema: un enlace simbólico o junction entre `AGENTS.md` y `CLAUDE.md` permite escribir `CLAUDE.md` en una ejecución solo de Codex o añadir un import dentro de `AGENTS.md`. Corrección: detectar enlaces antes de clasificar, no seguir ni escribir un fichero de instrucciones que sea un enlace y registrar `failed`; si `CLAUDE.md` apunta a `AGENTS.md`, tratarlo como importado y no tocarlo.

#### Ronda 2

Punta: d871c156a042b3dde8d8f571381dd38eeaf11c8f
Requisitos: 45f65f6386964bea322fa47bd8dc677fb05727a0
Resultado: PASS

### Lote 3

Tareas: T06, T07, T08
Base: d871c156a042b3dde8d8f571381dd38eeaf11c8f
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: c7f16506ead640f81591556af0fc2fd149547779
Requisitos: 45f65f6386964bea322fa47bd8dc677fb05727a0
Resultado: PASS

### Lote 4

Tareas: T09, T10, T11
Base: c7f16506ead640f81591556af0fc2fd149547779
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: 0a9c46db20189db5a79bf447d14529e2e2c32816
Requisitos: f54657ac52ae96ba367946c74da534618e4685d4
Resultado: in_progress
