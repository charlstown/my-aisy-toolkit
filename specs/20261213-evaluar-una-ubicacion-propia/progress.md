# Progreso

Plan: 20261213-evaluar-una-ubicacion-propia

## Tareas

### T01

Estado: x
Resumen: El PoC en Claude Code muestra que post-checkout cubre git worktree add, pero no --no-checkout, core.hooksPath ni un hook ajeno sin moverlo.
Evidencia: [verification.md](verification.md#poc-de-herencia-en-claude-code-t01)

### T02

Estado: x
Resumen: PoC de Codex CLI montado, con pasos manuales para T03 y scripts copiados en poc-codex-tools. Ninguna sesión real ejecutada todavía.
Evidencia: [verification.md](verification.md#poc-de-herencia-en-codex-cli-t02-se-ejecuta-en-t03)

### T03

Estado: x
Resumen: Sesiones reales de Codex: usa los hooks del checkout principal, conserva la aprobación y un worktree nuevo solo registra si tiene carpeta .codex.
Evidencia: [verification.md](verification.md#resultado-t03)

### T04

Estado: x
Resumen: Diseño escrito: gancho post-checkout con acción Repair, marcas por worktree y seis decisiones D1 a D6 para la persona.
Evidencia: [design.md](design.md)

### T05

Estado: x
Resumen: Diseño aprobado con D1 a D6 según las recomendaciones. En carpetas sin Git se avisa y no se bloquea.
Evidencia: [design.md](design.md)

### T06

Estado: x
Resumen: El escritor respeta la clave runtimes y la marca off.<runtime> del worktree sin lanzar git.
Evidencia: [plan.md](plan.md) T06

### T07

Estado: x
Resumen: Enable, Disable y Remove actúan en todo el clon, con Disable -Worktree y aviso fuera de Git. Si se salta algún runtime o worktree, sale con 1.
Evidencia: [plan.md](plan.md) T07

### T08

Estado: x
Resumen: La acción Status muestra rutas, estado del clon y del worktree y motivo por runtime sin escribir nada.
Evidencia: [plan.md](plan.md) T08

### T09

Estado: x
Resumen: Enable instala un gancho post-checkout que prepara los worktrees nuevos con Repair. El camino de Git 2.54 o posterior está sin verificar.
Evidencia: [plan.md](plan.md) T09

### T11

Estado: x
Resumen: README de observability, setup-observability.md y los README raíz describen el alcance, Status, la herencia y la ubicación de los datos.
Evidencia: [plan.md](plan.md) T11

### T10

Estado: x
Resumen: Las pruebas cubren alcance global, herencia, exclusión por worktree, Status, ganchos ajenos, rollback y las dos regresiones de la revisión.
Evidencia: [plan.md](plan.md) T10

### T12

Estado: x
Resumen: ADR-010 y las specs confirman la ubicación, el alcance por clon y worktree, el ciclo de vida de los datos y los límites; el camino Git 2.54+ consta como sin verificar.
Evidencia: [plan.md](plan.md) T12

### T13

Estado: x
Resumen: verify-observability.ps1 completo pasa tras el último cambio; resultado anotado en verification.md.
Evidencia: [plan.md](plan.md) T13

### T14

Estado: x
Resumen: La herencia en worktrees nuevos se confirma en sesiones reales de Claude Code y Codex CLI.
Evidencia: [plan.md](plan.md) T14

### T15

Estado: x
Resumen: La entrega cumple requirements.md y design.md según el judge.
Evidencia: [plan.md](plan.md) T15

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04, T05
Base: dd7c9a6796234728d0103f2cecb1d385c5885311
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 5f0dbf94c859ccfc4b4521df4f1668a10231bf85
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: CHANGES_REQUESTED

- Hallazgo 1 (T04). Dónde: design.md §3 y §4. Problema: en una instalación sin la clave `runtimes` las reglas de Enable y Disable son ambiguas y pueden activar o apagar un runtime no pedido. Corrección: inicializar `runtimes` desde los hooks presentes en el clon antes de unir o restar, y añadir solo runtimes con algún destino escrito.
- Hallazgo 2 (T04). Dónde: design.md §4, Repair y Disable -Worktree. Problema: con `enabled: false` un worktree nuevo no se prepara nunca y la exclusión por worktree se descarta. Corrección: preparar hooks y crear la marca según `runtimes`, sea cual sea `enabled`, y ajustar Status.

#### Ronda 2

Punta: 2c984313de33b37c277e768224f3c9804d289da5
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: PASS

### Lote 2

Tareas: T06, T07, T08
Base: 2c984313de33b37c277e768224f3c9804d289da5
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: f0358dff97fa64356ca23b45739a4d0e03546b1a
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: CHANGES_REQUESTED

- Hallazgo 1 (T07, T08). Dónde: Set-Observability.ps1, Disable-Worktree, Disable-Observability y Show-Status. Problema: en una instalación anterior el Observe.ps1 instalado no aplica la marca ni `runtimes`, pero Disable y Status dicen que la captura está apagada. Corrección: Disable y Remove, cuando conservan el escritor, lo actualizan si difiere; Status avisa de que falta o está desactualizado en vez de decir excluded, off o capturing.

#### Ronda 2

Punta: c9fc323b4df9105c5767e34f9860434277acb228
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: PASS

### Lote 3

Tareas: T09
Base: c9fc323b4df9105c5767e34f9860434277acb228
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: 36de90d45dc8887da15275b6d91cb7a77acbaf89
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: CHANGES_REQUESTED

- Hallazgo 1 (T09). Dónde: Set-Observability.ps1, Install-InheritanceHook y Get-InheritanceState. Problema: con Git anterior a 2.54, Enable escribe `post-checkout` aunque exista `post-checkout.exe` del usuario, que deja de ejecutarse sin aviso. Corrección: tratar el sitio como ocupado si existe el `.exe`, no escribir nada y dar el motivo también en Status.

#### Ronda 2

Punta: 0784eb263274318b34997e81bc51102498596b77
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: PASS

### Lote 4

Tareas: T10, T11, T12
Base: 0784eb263274318b34997e81bc51102498596b77
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: a1fc9836fa1105d1bebf7392cfb15e9ad96a0a7f
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: CHANGES_REQUESTED

- Hallazgo 1 (T10). Dónde: verify-observability.ps1, casos de worktrees. Problema: faltan casos que exige design.md §10 (runtimes en instalaciones antiguas, pausa, --no-checkout, core.hooksPath, .git relativo, git worktree remove). Corrección: un caso por regla.
- Hallazgo 2 (T12). Dónde: tech-spec.md y product-spec.md. Problema: dicen que Enable borra todas las exclusiones; solo borra las de los runtimes indicados. Corrección: ajustar el texto.
- Hallazgo 3 (T11). Dónde: README.md y README-ES.md frente a ui-spec.md. Problema: ui-spec describe contenido que los README no tienen. Corrección: añadirlo a ambos README.

#### Ronda 2

Punta: 1bc76bc76d31296b37cd485d786b0be2b00d9504
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: PASS

### Lote 5

Tareas: T13, T14, T15
Base: 1bc76bc76d31296b37cd485d786b0be2b00d9504
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: dadc9135a82185622d2c27de30805573c01c30c5
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: in_progress
