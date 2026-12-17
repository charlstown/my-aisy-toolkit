# Progreso

Plan: 20261217-eventos-de-codex-en-worktrees

## Tareas

### T01

Estado: x
Resumen: El perfil default sustituyó la copia antigua. Una sesión nueva cargó el protocolo y el SHA-256 final coincidió con main.
Evidencia: [Verificación de T01](verification.md#t01--actualización-de-la-copia-efectiva-de-codex)

### T02

Estado: x
Resumen: README.md describe el procedimiento verificado en T01 y la identificación de la ruta efectiva. La prueba conservó el motor del instalador.
Evidencia: [T02](plan.md)

### T03

Estado: x
Resumen: Consulta local de solo lectura y procedimiento para el escritor. El ensayo con repositorios desechables y snapshots simulados verificó atribución y fallos.
Evidencia: [Verificación de T03](verification.md#t03--consulta-local-de-identidad-del-escritor)

### T04

Estado: x
Resumen: El inicio v1 incorpora el par verificado si la consulta configurada tiene éxito. Se preservan la emisión nativa, el cierre y los inicios históricos.
Evidencia: [T04](plan.md)

### T05

Estado: x
Resumen: El verificador aceptó registros v1 y rechazó inicios publicados con un solo identificador. Suite con UTF-8: salida 0.
Evidencia: [Evidencia de T05](verification.md#t05--validación-de-la-identidad-en-los-ejemplos-publicados)

### T06

Estado: x
Resumen: Los dos verificadores pasaron con UTF-8. La matriz cubrió 59 comprobaciones y 56 copias simuladas con SHA-256 coincidente.
Evidencia: [Verificación de T06](verification.md#t06--contrato-v1-y-matriz-de-instalación)

### T07

Estado: x
Resumen: Codex emitió el par vinculado a Git. El tablero de Tasker mostró la tarea activa y actualizó el resultado sin reabrirse.
Evidencia: [Verificación de T07](verification.md#t07--tarea-real-entre-el-checkout-principal-y-el-worktree)

### T08

Estado: x
Resumen: Se verificaron los controles de atribución, emisión opcional y revisión. La consulta fallida omitió writer y cerró como stopped tras una denegación de Git.
Evidencia: [Reanudación de T08](verification.md#reanudación-de-t08)

### T09

Estado: x
Resumen: Se alinearon producto y técnica con las pruebas de Codex y se documentó la ausencia de F3.8 en el roadmap versionado de la rama.
Evidencia: [Alineación de T09](verification.md#t09--alineación-de-las-especificaciones)

## Lotes

### Lote 1

Tareas: T01, T02
Base: f8edc008b0f82da6801bb20148bf5f7b0544e3d1
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 89e01530e162427c7750885fe5e3e142d28897b2
Requisitos: 3ae1254a6c6a8c18ed489496c46558fffb508504
Resultado: PASS

Juez nativo: 01a2859a-00b4-7992-bbb3-9d5d5ebb40ed

VERDICT: PASS

T01 acredita que `$aisy-setup-ai` sustituyó la copia antigua. Verifiqué el SHA-256 del archivo histórico, la igualdad entre la descarga de `main` y la copia actualizada, y los bloques nativos de ambas sesiones. Codex resolvió la misma ruta del proyecto en las dos sesiones, y la nueva cargó el protocolo de registro.

T02 documenta cómo comparar los bytes, actualizar el proyecto y comprobar la ruta efectiva en una sesión nueva. El instalador conserva su motor. El fragmento de PowerShell se analiza sin errores y `git diff --check` pasa.

### Lote 2

Tareas: T03, T04, T05
Base: 89e01530e162427c7750885fe5e3e142d28897b2
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 248d5688c3fbe119b086c51cb89b8ee0500a5390
Requisitos: 3ae1254a6c6a8c18ed489496c46558fffb508504
Resultado: PASS

Juez nativo: 01a285a6-ce2e-74b1-bbb2-10b80d730e61

VERDICT: PASS

T03, T04 y T05 cumplen los criterios del lote. La consulta seleccionó al escritor frente al coordinador con un solo snapshot simulado y omitió la identidad ante un panel ausente, duplicado, inactivo, de otro clon o sin terminal. La prueba usó un worktree vinculado desechable y no creó `.aisy`.

`verify-execution-record.ps1` pasó con HOME temporal y consola UTF-8. `git diff --check` pasó. La emisión sigue a cargo del escritor mediante la herramienta nativa, y la validación conserva los inicios v1 históricos, el cierre y el ciclo de limpieza. Las rutas de `default`, `ui-ux` y `utils` siguen intactas. La actividad real en Herdr y la actualización del tablero quedan pendientes de T07 y T08.

### Lote 3

Tareas: T06, T07, T08, T09
Base: 248d5688c3fbe119b086c51cb89b8ee0500a5390
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: c9669fd701aea5da11368f42bcaa7c3fb4d3d5c2
Requisitos: 3ae1254a6c6a8c18ed489496c46558fffb508504
Resultado: PASS

Juez nativo: /root/f04_juez_r1

VERDICT: PASS

T06–T09 cumplen los criterios del lote. Confirmé los hashes de los verificadores y que el instalador conserva el mismo blob. En los artefactos de T07 cotejé los eventos con la base y el commit de Git, la exclusión de `.aisy` y la transición del mismo tablero de `IN PROGRESS` a `COMPLETED`. Las capturas de T08 muestran que un panel ajeno o un terminal sustituido dejan la tarea en `BACKLOG`.

Las especificaciones distinguen los ensayos reales de las entradas de prueba. Verifiqué que F3.8 falta en el roadmap del candidato y que la evidencia documenta esa ausencia. El cierre `completed` tras una consulta fallida queda pendiente. El ensayo sí acreditó el inicio sin `writer`, seguido de `stopped` tras una denegación posterior de Git. `git diff --check` terminó con código 0.
