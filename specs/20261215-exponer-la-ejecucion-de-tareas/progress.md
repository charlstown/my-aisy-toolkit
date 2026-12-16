# Progreso

Plan: 20261215-exponer-la-ejecucion-de-tareas

## Tareas

### T01

Estado: x
Resumen: Se documentó la decisión y el contrato del registro en el ADR-019.
Evidencia: [T01](plan.md)

### T02

Estado: x
Resumen: Se publicó el contrato del registro v1 con ejemplos y reglas de lectura.
Evidencia: [T02](plan.md)

### T03

Estado: x
Resumen: Se documentó la activación del registro, el marcador autoignorado y la reserva del ordinal.
Evidencia: [T03](plan.md)

### T04

Estado: x
Resumen: Se conectaron inicio y cierre con el despacho, la espera humana y el resultado verificado.
Evidencia: [T04](plan.md)

### T05

Estado: x
Resumen: Se conectó la activación por modo y se limitó la exención de retirada a los registros ignorados.
Evidencia: [T05](plan.md)

### T06

Estado: x
Resumen: Se añadió la comprobación por sesión y la línea opcional de activación en ambos adaptadores.
Evidencia: [T06](plan.md)

### T07

Estado: x
Resumen: La prueba existente verifica activación al aparecer el directorio entre sesiones.
Evidencia: [T07](plan.md)

### T08

Estado: x
Resumen: Se añadieron fixtures del contrato v1 y verificaciones sobre repositorios Git desechables.
Evidencia: [T08](plan.md)

### T09

Estado: x
Resumen: Se incorporó el script de contrato al job Windows de verify.yml.
Evidencia: [T09](plan.md)

### T10

Estado: x
Resumen: Pasaron el script de contrato y las 38 pruebas del runner.
Evidencia: [T10](plan.md)

### T11

Estado: x
Resumen: Se alinearon los ADR-013 a ADR-017 con la decisión del registro.
Evidencia: [T11](plan.md)

### T12

Estado: x
Resumen: Se documentaron cobertura, verificaciones pendientes y limitaciones del registro.
Evidencia: [T12](plan.md)

### T13

Estado: x
Resumen: Se documentó cómo la suscripción comparte el directorio Git común y se activa de forma independiente.
Evidencia: [T13](plan.md)

### T14

Estado: x
Resumen: Se preparó un entorno desechable y se documentaron las versiones y los casos de sesión real.
Evidencia: [T14](plan.md)

### T18

Estado: x
Resumen: Se acepta para esta entrega la verificación interactiva registrada de Codex CLI 0.177.4, limitada al inicio y al estado del directorio Git.
Evidencia: [T18](plan.md)

### T19

Estado: x
Resumen: Se ejecutaron los cuatro scripts de CI y la suite de 38 pruebas del runner.
Evidencia: [T19](plan.md)

### T20

Estado: x
Resumen: La revisión independiente aprobó la primera entrega y su alcance de validación explícito.
Evidencia: [T20](plan.md)

## Lotes

### Lote 1
Tareas: T01, T02
Base: b86535ca2ee865a55415ed700437e73dfac8b8d4
Ciclo: 1
Estado: approved

#### Ronda 1
Punta: da889579d0eee56a851bb6452503862f29fb2f2b
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: CHANGES_REQUESTED
- Hallazgo 1 (D3/D8, specs/tech-spec.md y ai-toolkit/README.md): el ordinal no resuelve dos inicios sin cierre de base vigente. Fijar orden y declarar conflicto cuando ambos sigan vigentes.
- Hallazgo 2 (D1, specs/tech-spec.md y ai-toolkit/README.md): un cierre puede emparejarse con un inicio de otra procedencia. Exigir la misma serie de origen, conservar procedencias y documentar el descarte de una serie retirada.

#### Ronda 2
Punta: a47a9f91d2061965687a0ef7c446e2f0eda7b3a1
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: PASS

### Lote 2
Tareas: T03, T04, T05, T06
Base: a47a9f91d2061965687a0ef7c446e2f0eda7b3a1
Ciclo: 1
Estado: approved

#### Ronda 1
Punta: 28c126edf2604c7e766307fdf0b401a6fe1c2dc3
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: CHANGES_REQUESTED
- Hallazgo 1 (T05, ai-toolkit/skills/implement-feature/SKILL.md:315): el estado desactivado del Worker prompt impide detectar una suscripción creada entre tareas. Tratarlo como instantánea y revalidar en cada punto de emisión; conservar la condición del runner en desatendido.

#### Ronda 2
Punta: 6eba54f758c6e777299b19cce6045afb184ada19
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: PASS

### Lote 3
Tareas: T07, T08, T09, T10
Base: 6eba54f758c6e777299b19cce6045afb184ada19
Ciclo: 1
Estado: approved

#### Ronda 1
Punta: 08973c28d4afacc520893d2cbfeb8d55456c3626
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: CHANGES_REQUESTED
- Hallazgo 1 (T08, .github/scripts/verify-execution-record.ps1:39): Test-Record acepta Aisy_Execution en lugar de aisy_execution. Validar nombres exactos de las claves obligatorias comunes y específicas. Añadir una mutación representativa y conservar tolerancia a campos desconocidos.

#### Ronda 2
Punta: 8fbf96680048e9e412e9df18f9c4c0cd9f8d3c7f
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: PASS

### Lote 4
Tareas: T11, T12, T13
Base: 8fbf96680048e9e412e9df18f9c4c0cd9f8d3c7f
Ciclo: 1
Estado: approved

#### Ronda 1
Punta: 9fefd35c1e75f475a3a520f6c7971146018ca3e0
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: PASS

### Lote 5
Tareas: T14, T15, T16, T17, T18, T19, T20
Base: 9fefd35c1e75f475a3a520f6c7971146018ca3e0
Ciclo: 1
Estado: pending

#### Ronda 1
Punta: 700be65688a30e5177143e9a32ed4f5403237102
Requisitos: 057137e827cff71c410ba6771db24ea28a49facb
Resultado: in_progress
