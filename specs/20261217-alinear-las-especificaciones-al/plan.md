---
aisy_plan: 1
id: 20261217-alinear-las-especificaciones-al
title: 'f01-Alinear las especificaciones al final de cada feature y limpiar sus planes y worktrees'
requirements: specs/20261217-alinear-las-especificaciones-al/requirements.md
issue: 98
roadmap: F3.5
branch: 20261217-alinear-las-especificaciones-al
depends_on: []
---
# Plan · f01-Alinear las especificaciones al final de cada feature y limpiar sus planes y worktrees

Batch review: required

## Cobertura y alcance de validación

| Resultado | Evidencia actual | Decisión | Qué falta comprobar |
|---|---|---|---|
| FR-008 y FR-001. Selección de requisitos y última tarea | `ai-toolkit/skills/plan-feature/SKILL.md`, pasos 1 y 5a. La búsqueda sin ruta siempre pide elegir. El validador comprueba la estructura de los lotes. | Manual | Invocar con un único requisito, sin plan previo, y observar que pasa directamente a planificar. Leer la última tarea generada. Verificar por separado la selección con varios candidatos, la ruta explícita y el aviso con cero resultados. |
| FR-010. Selección del plan de implementación | `ai-toolkit/skills/implement-feature/SKILL.md`, paso 1, exige seleccionar incluso con un plan. | Manual | Probar cero, uno y varios planes ofrecidos y comprobar que la selección automática conserva los controles posteriores. |
| FR-009 y SC-005. Título visible por feature | El lector de aisy-tasker en `src/plans/parser.rs` extrae `title`. En `src/app/board.rs` el tablero usa ese texto para el grupo identificado por el ID del plan. El contrato v1 publicado exige igualdad literal con el título de los requisitos. | Manual | Abrir dos planes del ensayo en la vista Feature, comprobar sus nombres numerados y regenerar uno. Comprobar la lectura de un plan histórico y conservar su ID y sus tareas. |
| FR-001/002 y SC-002. Entrega y cierre de la issue | `ai-toolkit/skills/implement-feature/SKILL.md`, pasos 5a–5c, usa `Refs #N`, comprueba las referencias de cierre y contempla retirar el worktree al publicar. | Manual | En una entrega de ensayo comprobar el worktree durante la revisión, las tres especificaciones tras la fusión y el estado de la issue. Revisar la evidencia prevista para documentos ya alineados y features sin ítem. |
| FR-003/004. Estados integrados | `ai-toolkit/skills/clean-feature/SKILL.md`, paso 0, distingue tareas v1 y notas, interpreta v0 y normaliza `[X]`. En `tools/unattended/test_aisy_unattended.py`, los casos `UnverifiedDoneTests.test_pending_task`, `test_blocked_task` y `test_completion_not_committed` comprueban el rechazo de fin de ejecución por el runner. | Manual | Contrastar el inventario de la limpieza con la revisión integrada aunque el plan local discrepe. Incluir una nota pendiente en un plan terminado. Revisar la conservación de planes pendientes, vacíos, ilegibles y de versión desconocida. |
| FR-004/005/007 y SC-001/004. Decisión conjunta y publicación | `clean-feature/SKILL.md`, pasos 2–7, pide selección, reconstruye revisiones y trata el cierre de issues y fases. No se halló un ejecutor automatizado de este diálogo. | Manual | Observar el rechazo y la aceptación en el ensayo. En la aceptación comprobar preguntas, despachos, retirada directa y seguimiento elegido para tareas omitidas, motivos, cuerpo y diff de la única PR. Sin candidatos se espera terminar sin PR. |
| FR-006/007 y SC-003. Retirada local | El paso 5c de `implement-feature/SKILL.md` ya inspecciona el registro, la rama y el estado local. Falta observar esta operación después de fusionar. | Manual | Comparar el registro antes y después, distinguir el worktree limpio, el sucio, el principal y el ajeno. Probar el descarte autorizado solo sobre archivos desechables identificados. |
| Distribución y controles de PR | `.github/scripts/verify-aisy-install-matrix.ps1` comprueba presencia y hash por perfil y plataforma, incluido el pack utils. `.github/workflows/verify.yml` también ejecuta prefijos, observabilidad y registro. `.github/workflows/pr-title-check.yml` valida el título. | Reutilizar | La CI de la PR cubre estos contratos compartidos. Revisar en los lotes las instrucciones y referencias entre skills. |

Usar un único recorrido de entrega y limpieza en un repositorio de ensayo autorizado, con una issue y una PR propias. Usar copias desechables para las decisiones incompatibles. Registrar en `verification.md` comandos, revisiones, resultados y enlaces reales. Si falta un remoto de ensayo, ejecutar las comprobaciones locales, identificar la parte de GitHub pendiente y conservar una referencia duradera para retomarla. No se prevén archivos nuevos de pruebas automatizadas. La suite del ejecutor desatendido solo entra en el alcance si se modifica su contrato.

## Lote 1 · Planificación y entrega de la feature

- [x] T01 · @code-developer · Seleccionar requisitos y planes y generar la tarea final: En plan-feature, priorizar la ruta indicada, usar el único requirements.md, preguntar con varios y terminar con cero. Exigir y validar como última tarea la alineación con producto, técnica, roadmap vinculado y otras especificaciones, dejando evidencia si ya están alineadas o falta el vínculo. En implement-feature, seleccionar el único plan ofrecido sin preguntar en modo interactivo, mantener la selección con varios e informar con cero.
  - Check: Comprobar la selección interactiva con cero, uno y varios planes ofrecidos, incluido un plan único de recuperación o finalización, y que sigue aplicándose el control de dependencias.
  - Evidence: git diff --check -- ai-toolkit/skills/plan-feature/SKILL.md ai-toolkit/skills/implement-feature/SKILL.md: código de salida 0.
- [x] T02 · @code-developer · Numerar el título visible de cada feature: En plan-feature asignar f01, f02 y sucesivos según FR-009. Escribir el título numerado en el YAML y el encabezado del plan, conservando el número al regenerarlo. Verificar el número libre antes de escribir y validar el nombre y sus comillas al releer el YAML. Ajustar el contrato publicado y la validación compartida con clarify para aceptar títulos históricos. Conservar id, rama, carpeta y dependencias.
  - Evidence: git diff --check -- ai-toolkit/skills/plan-feature/SKILL.md ai-toolkit/skills/clarify/SKILL.md ai-toolkit/README.md: código de salida 0.
- [x] T03 · @code-developer · Entregar las especificaciones y conservar el worktree: Actualizar implement-feature para ejecutar la alineación en la rama de feature antes de abrir la PR, mantener las revisiones de lote y conservar el worktree durante la revisión. Adaptar creación, reutilización y verificación de la PR y sus resúmenes para vincular el cierre al fusionar con la issue canónica cuando exista. Mantener en la PR referencias consultables a la entrega y los seguimientos aplazados.
  - Evidence: git diff --check 2ea7be3 HEAD -- ai-toolkit/skills/implement-feature/SKILL.md: código de salida 0.

## Lote 2 · Limpieza conjunta después de integrar

- [x] T04 · @code-developer · Clasificar los planes en la revisión integrada: En clean-feature actualizar la referencia de integración y fijar su commit para descubrir los planes y leer sus tareas una vez por carpeta. Reutilizar las reglas v1 y v0 del paso 0, conservar los planes vacíos, pendientes, bloqueados o ilegibles y registrar el motivo. Sustituir selección individual, auditorías y reconstrucción de rondas por esta clasificación, sin despachos auxiliares.
  - Evidence: git diff --check -- ai-toolkit/skills/clean-feature/SKILL.md: código de salida 0.
- [x] T05 · @code-developer · Resolver la retirada conjunta de carpetas y worktrees: Cruzar la rama declarada con el registro de Git, proteger la copia principal y las ajenas, listar rutas y cambios locales antes de decidir. Reunir en como máximo una confirmación el seguimiento de tareas omitidas y el descarte expreso de archivos mostrados. Al rechazar, conservar todo. Al aceptar, crear las issues elegidas antes de retirar. Revalidar identidad y estado, retirar los worktrees limpios asociados y conservar los sucios salvo autorización expresa para los cambios mostrados.
  - Evidence: git diff --check -- ai-toolkit/skills/clean-feature/SKILL.md: código de salida 0.
- [x] T06 · @code-developer · Publicar solo eliminaciones en una PR de mantenimiento: En la rama de limpieza retirar las carpetas elegibles y verificar el diff contra la integración. Crear o reutilizar una sola PR chore: con carpetas retiradas, omitidas, motivos y referencias de seguimiento. Conservar el trabajo local ajeno y evitar duplicar issues o PR al reintentar tras un fallo parcial. Si no hay eliminaciones, terminar sin PR. Quitar de este flujo cambios de especificaciones, marcado del roadmap y cierre de fase.
  - Evidence: git diff --check -- ai-toolkit/skills/clean-feature/SKILL.md: código de salida 0.
- [x] T07 · @code-developer · Actualizar los consumidores del flujo: Corregir las responsabilidades antiguas en las skills roadmap, specify-feature y constitution, las descripciones y sugerencias de las skills afectadas, README.md y ai-toolkit/README.md. Reasignar Spec impact y la fila vinculada a la entrega. Conservar el catálogo compartido y comprobar las rutas distribuidas en catalog.yaml para ambos instaladores.
  - Evidence: powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1: 59 instalaciones verificadas, código de salida 0.

## Lote 3 · Comprobación del flujo y alineación de las especificaciones

- [x] T08 · @tester · Verificar la selección y la entrega en el repositorio de ensayo: Invocar plan-feature con un único requirements.md y sin plan.md. Observar selección silenciosa y tarea final. Comprobar varios candidatos, ruta explícita y cero candidatos por separado. Ejecutar el plan de ensayo con cambios de producto, técnica y roadmap. Antes de fusionar comprobar el worktree y la referencia de cierre en la PR. Después comprobar las tres especificaciones integradas y la issue con gh issue view.
  - Check: En el mismo ensayo, abrir un tablero nuevo de aisy-tasker en la vista Feature. Verificar f01-Acceso y f02-Informes con sus tareas, regenerar Acceso y volver a abrir el tablero. Comprobar que conserva f01 y que un plan histórico sigue siendo legible.
  - Evidence: [verification.md](verification.md#t08)
- [x] T09 · @tester · Verificar la limpieza y las decisiones que protegen el trabajo local: Usar esa entrega y planes integrados completado, mixto, omitido y bloqueado, cuatro en total. Incluir [X], una nota pendiente y discrepancia local. Ensayar rechazo y luego aceptación. Elegir seguimiento para un plan omitido y retirada directa para otro. Comprobar tres carpetas retiradas, la bloqueada conservada, cero agentes, hasta una pregunta y una sola PR chore:. Cubrir el conjunto sin elegibles y ambas opciones del worktree sucio en copias desechables.
  - Check: Comparar git worktree list --porcelain y git diff --name-status --no-renames <base>...<rama-limpieza>. Solo se esperan entradas D en carpetas retiradas. Verificar con gh pr view el destino, carpetas y motivos, y con gh issue view el seguimiento elegido. Registrar resultados y limitaciones.
  - Evidence: [verification.md](verification.md#t09)
- [x] T10 · @code-developer · Alinear las especificaciones con la entrega implementada: Antes de abrir la PR de esta feature, contrastar el diff final con specs/product-spec.md, specs/tech-spec.md, la fila F3.5 de specs/roadmap.md y cualquier otra especificación afectada. Actualizar las secciones de Spec impact y marcar la entrega en su fila. Documentar lo ya alineado y el seguimiento de comprobaciones aplazadas. Incluir estos cambios en la misma rama y PR de funcionalidad.
  - Evidence: [verification.md](verification.md#t10)
