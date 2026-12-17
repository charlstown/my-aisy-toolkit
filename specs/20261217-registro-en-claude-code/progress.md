# Progreso

Plan: 20261217-registro-en-claude-code

## Tareas

### T01

Estado: x
Resumen: Una traza nativa confirmó la denegación de Glob al consultar la suscripción fuera del worktree.
Evidencia: [Diagnóstico de T01](verification.md#t01--diagnóstico-de-la-sesión-suscrita)

### T02

Estado: x
Resumen: Claude Code desatendido conserva la señal de suscripción durante toda la sesión y omite fallos opcionales del resultado. Los cuatro controles de verify.yml pasaron y el catálogo mantiene sus rutas.
Evidencia: [T02 en el plan](plan.md#lote-1--diagnóstico-y-emisión-con-los-permisos-habituales)

### T03

Estado: x
Resumen: El caso Claude prueba ausencia, activación y baja del directorio real de suscripción con el runtime simulado. El caso Codex conserva sus dos sesiones.
Evidencia: [T03 en el plan](plan.md)

### T04

Estado: x
Resumen: Las dos pruebas enfocadas verificaron la retirada de la señal y el código 3 con el motivo controlado. La verificación distingue la sonda real de Claude y la prueba del runner con adaptadores simulados.
Evidencia: [Verificación enfocada de T04](verification.md#t04--señal-de-suscripción-y-parada-del-runner)

### T05

Estado: -
Resumen: Omitida por indicación expresa del usuario. Claude Code alcanzó el límite mensual y T15 queda aplazada en la issue #90.
Evidencia: [Seguimiento en la issue #90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7820971451)

### T06

Estado: -
Resumen: Omitida por indicación expresa del usuario el 2026-12-17. La comprobación humana se aplaza.
Evidencia: [Seguimiento en la issue #105](https://github.com/charlstown/my-aisy-toolkit/issues/105)

### T07

Estado: -
Resumen: El usuario aplazó T17 tras dos rechazos de Claude Code por el límite mensual.
Evidencia: [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)

### T08

Estado: -
Resumen: El usuario aplazó los tres ensayos del juez nativo en Claude Code.
Evidencia: [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)

### T09

Estado: -
Resumen: Se aplazó la publicación del resumen hasta contar con los resultados de T08.
Evidencia: [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)

### T10

Estado: x
Resumen: Se alinearon producto, técnica y el contrato del registro y se documentaron la ausencia de F3.7 y los ensayos aplazados en #105 y #106.
Evidencia: [Alineación de T10](verification.md#t10--alineación-de-las-especificaciones)

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04
Base: d131f512d2db9c9a5049391caf4b23920116d368
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: ef0d13f7cdf651531c14fb3ef113d04937edfef3
Requisitos: 40aa5cf9661f2a19e2ed6d198c7ba674dc9559f8
Resultado: PASS

### Lote 2

Tareas: T05, T06, T07, T08, T09, T10
Base: ef0d13f7cdf651531c14fb3ef113d04937edfef3
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: a2bf15ea4ebfaf49637cc24d4d1d038849b943cc
Requisitos: 40aa5cf9661f2a19e2ed6d198c7ba674dc9559f8
Resultado: PASS

Juez nativo: /root/f03_juez_r1

VERDICT: PASS

Las omisiones de T05–T09 están autorizadas y los ensayos pendientes tienen seguimiento en #105 y #106. La evidencia distingue el diagnóstico nativo, las pruebas con adaptadores simulados y los ensayos que el límite mensual impidió iniciar.

T10 alinea producto, especificación técnica y contrato v1 con el comportamiento del runner y la skill. Verifiqué la activación por sesión, la baja en la siguiente sesión, las guardas locales, el silencio de las incidencias opcionales y la conservación del motivo real en `reason`. F3.7 figura en la edición local del roadmap y su ausencia en los árboles versionados está documentada. `git diff --check` terminó con código 0.
