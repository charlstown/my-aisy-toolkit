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

## Lotes

### Lote 1

Tareas: T01, T02, T03, T04, T05
Base: dd7c9a6796234728d0103f2cecb1d385c5885311
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: 5f0dbf94c859ccfc4b4521df4f1668a10231bf85
Requisitos: a1ab487479f7406e6918a4b850c441366845ef17
Resultado: in_progress
