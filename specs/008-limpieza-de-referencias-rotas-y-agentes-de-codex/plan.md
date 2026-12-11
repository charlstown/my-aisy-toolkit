---
aisy_plan: 1
id: 20261210-limpieza-referencias-codex
title: 'Limpieza de referencias rotas y agentes de Codex'
requirements: specs/008-limpieza-de-referencias-rotas-y-agentes-de-codex/requirements.md
issue: null
roadmap: null
branch: 008-limpieza-de-referencias-rotas-y-agentes-de-codex
depends_on: []
---

# Plan 008 · Limpieza de referencias rotas y agentes de Codex

Rama: `008-limpieza-de-referencias-rotas-y-agentes-de-codex`

Depende de: 007 integrada, después de 004–006.

Fuente: [requirements.md](requirements.md).

## Contexto de ejecución

Actualizar la base de este worktree con las entregas integradas y la PR #71 antes de modificar las skills. Conservar el directorio y la rama numerados. Migrar explícitamente este borrador al formato v1 según 004, preservando las referencias Txx y el estado. En `plan-feature`, `implement-feature` y `clean-feature`, cotejar el comportamiento que dejaron los planes anteriores y cambiar las referencias o instrucciones que sigan pendientes. El contrato de planes, la auditoría del diff, el cierre y el juez ya tienen sus planes de entrega.

El catálogo seguirá distribuyendo una sola copia de cada skill. La selección de agentes usa el runtime activo y sus capacidades verificables. La publicación y las plantillas de issue usan la política de integración del repositorio anfitrión.

## Cobertura y validación

| Requisitos y resultados | Evidencia actual | Decisión | Riesgo que se verifica |
|---|---|---|---|
| FR-001–002, SC-001 | `plan-feature/SKILL.md` solo lee `.claude/agents/*.md` e invoca `planner`. Se verificaron `name` y `description` en los artefactos nativos Markdown y TOML de `ai-toolkit/agents/`. | Manual en T06 | Se atribuye una tarea a un agente que la sesión no puede invocar, se usa la descripción de otro runtime o la planificación se detiene por faltar `planner`. |
| FR-003–004, SC-002 | `implement-feature/SKILL.md` y `clean-feature/SKILL.md` nombran `implementation-agent`. La sección referida de `CLAUDE.md` y `agentic-loop` no existen en la distribución. | Manual en T06 | La delegación falla en instalación estándar o la ejecución se salta una intervención humana. |
| FR-005–007, SC-002 | Hay referencias a `dev` en las tres skills, una atribución fija en `clean-feature` y parada por puerto en `implement-feature`. `.github/workflows/pr-title-check.yml` valida el prefijo del título. | Manual en T06 y reusar el control de PR | Se propone una rama incorrecta, se omite la PR requerida, se atribuye sin evidencia o se termina un proceso ajeno. |
| FR-008–009, SC-003 | `catalog.yaml` contiene 14 paths únicos en la base inspeccionada. Los badges indican 15 y las dos tablas omiten roadmap en `constitution`. | Revisión en T07 | Una integración paralela cambia el catálogo y el recuento vuelve a quedar obsoleto o la secuencia difiere entre idiomas. |
| Regresión de distribución | `.github/scripts/verify-aisy-prefix.ps1` comprueba prefijos y destinos. `verify-aisy-install-matrix.ps1` simula la copia de skills y comprueba destino, hash y conservación de instalaciones anteriores. | Reusar controles de CI | Los checks protegen el paquete, y el descubrimiento y la delegación se comprueban en la ejecución de la skill. |

Al finalizar los cambios, ejecutar una vez `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1`. Reusar la matriz local si cambian rutas o metadatos de distribución. Mantener los checks de la PR. Las pruebas manuales de agentes emplean instalaciones desechables de los runtimes correspondientes. Los casos de rama se pueden reproducir con repositorios Git locales y un remoto local. Para operaciones externas se comprueba la acción propuesta antes de publicar, sin abrir ni cerrar PR o issues del proyecto durante el ensayo.

## Lote 1 · Descubrimiento y delegación nativos

- [x] T01 · @code-developer · Resolver agentes activos al planificar: leer Markdown y TOML de las carpetas nativas, usar el nombre y la descripción que corresponden al cliente y etiquetar solo con agentes invocables. Resolver los homónimos por runtime activo, dejar la tarea sin agente si no puede verificarse una asignación y recurrir a una alternativa genérica disponible cuando falte `planner`.
  - Evidence: verify-aisy-prefix.ps1 exit 0, verify-aisy-install-matrix.ps1 exit 0 y git diff --check limpio. Escenarios de ejecución pendientes de T06.
- [x] T02 · @code-developer · Reparar delegaciones y referencias: resolver un agente disponible para el worker paralelo y la actualización de specs donde aún aparezca `implementation-agent`. Retirar las referencias rotas a `agentic-loop` y a la sección inexistente de `CLAUDE.md`, preservando la pausa y la intervención exclusiva de la persona en `@human`.
  - Evidence: git grep de implementation-agent, agentic-loop, Production data safety y CLAUDE.md en ai-toolkit sin coincidencias; verify-aisy-prefix.ps1 exit 0.

## Lote 2 · Integración y finalización

- [x] T03 · @code-developer · Resolver la rama de integración en las tres skills: aplicar la rama declarada por el repositorio, después la rama por defecto verificable del remoto y finalmente una pregunta. Llevar el resultado a bases de PR, plantillas y enlaces aplicables de `implement-feature`, `new-issue` y `clean-feature`. En el toolkit, la limpieza hacia `main` se propone mediante PR `chore:`.
  - Evidence: Búsqueda de dev como rama en ai-toolkit/skills sin coincidencias; verify-aisy-prefix.ps1 exit 0 y git diff --check limpio. Recorridos pendientes de T06.
- [x] T04 · @code-developer · Corregir atribución y limpieza de procesos: quitar la coautoría fija de `clean-feature` y emitirla solo si la sesión aporta evidencia permitida por el repositorio. Quitar el cierre por puerto de `implement-feature` y conservar sus demás pasos de finalización.
  - Evidence: git grep co-authored solo halla la regla condicional; implement-feature sin cierre por puerto (ya resuelto antes); verify-aisy-prefix.ps1 exit 0.
- [x] T05 · @code-developer · Alinear los README bilingües: calcular el total sobre rutas únicas declaradas en el catálogo integrado, aplicar el mismo valor en badge y texto y completar la secuencia de la tabla de `constitution` en ambos idiomas.
  - Evidence: catalog.yaml declara 15 rutas de skill únicas, igual que badge, texto y 15 filas de tabla en ambos README; fila de constitution completada.

## Lote 3 · Comprobación integrada

- [x] T06 · @tester · Verificar los recorridos afectados: ejecutar planificación en ambos runtimes con agentes nativos, homónimos y sin `planner`. Comprobar delegación y pausa humana, las tres reglas de rama en repos locales, la PR `chore:` propuesta hacia `main` y que un proceso de ensayo siga activo tras finalizar.
  - Evidence: [Recorridos en Claude Code y Codex CLI, reglas de rama, PR propuesta y proceso activo](verification.md)
- [x] T07 · @judge · Revisar referencias y documentación: comprobar que el diff preserva los contratos ya integrados, usa atribución condicionada y evita rutas de publicación fijas. Cotejar el badge, el texto y las tablas bilingües con el catálogo y la secuencia de `constitution`.
  - Evidence: Juez sobre 4b6340f..12a9f5b: PASS sin bloqueantes; FR-001 a FR-009 cumplidos, README iguales al catálogo (15), plan v1 válido y ambos verificadores exit 0.
