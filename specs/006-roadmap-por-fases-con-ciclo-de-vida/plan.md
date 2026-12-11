# Plan 006 · Roadmap por fases con ciclo de vida

Rama: `006-roadmap-por-fases-con-ciclo-de-vida`

Depende de: 004 integrada.

Fuente: [requirements.md](requirements.md).

## Contexto de ejecución

004 aporta la identidad del ítem, la gramática del plan y la precedencia de los vínculos. Antes de ejecutar, actualizar la base de este worktree con la rama de integración que incorpore 004 y la PR #71. Conservar la rama y el directorio numerados de esta feature. Para la ejecución con el contrato nuevo, migrar explícitamente este borrador al formato v1 según 004, preservando las referencias Txx y el estado. Coordinar cambios con 005, 007 y 008 donde coincidan en las skills de implementación y limpieza.

El roadmap queda como un único Markdown. Su modelo de fases orienta a los consumidores. `specify-feature` escribe el vínculo y el estado de especificación. `clean-feature` determina la entrega tras auditarla y modifica la celda de estado. La migración del roadmap del toolkit parte de las entregas ya integradas.

## Cobertura y validación

| Requisitos y resultados | Evidencia actual | Decisión | Riesgo que se verifica |
|---|---|---|---|
| FR-001–004 y FR-009, SC-001 | `roadmap/SKILL.md` lee el archivo previo, pero conserva secciones globales. `constitution/SKILL.md` vuelve a invocar la generación completa. | Manual en T08 | Una segunda ejecución reescribe el historial, renumera ítems o activa dos fases. |
| FR-005–006 y FR-010 para especificación, SC-002 | `specify-feature/SKILL.md` recurre a issues si falta el roadmap y termina al crear requisitos. | Manual en T08 | Una misma feature entra dos veces o pierde su vínculo, estado o inventario de impacto. |
| FR-007–008 y FR-010 para limpieza, SC-003 | `clean-feature/SKILL.md` examina el log de la carpeta y busca coincidencias numéricas. La PR #71 aporta evidencia histórica de una limpieza real con cambios fuera de las carpetas. | Manual en T08 | La auditoría usa un diff parcial, borra evidencia o marca entregado el ítem equivocado. |
| FR-011–012, SC-004 | `git show 4cc1c8b:specs/roadmap.md` contiene F1.7/F1.8 y la PR #70 está en Git. | Revisión en T09 | La migración pierde IDs, reabre entregas históricas o altera la fecha del cierre original. |
| Regresión de distribución | `.github/scripts/verify-aisy-prefix.ps1` comprueba prefijos de rutas e invocaciones. `verify-aisy-install-matrix.ps1` comprueba que las copias simuladas respetan destino, hash e instalaciones históricas. | Reusar el control de prefijos y los checks obligatorios de CI | Los cambios se distribuyen en las mismas rutas. Los scripts de CI no ejercitan las decisiones de las skills. |

Tras el último cambio a las skills, ejecutar una vez `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1`. Reusar la matriz local si cambian rutas o metadatos de distribución y conservar el workflow completo de la PR. Las situaciones con cambios de Git se ejercitan en copias desechables. Si hay un repositorio remoto de pruebas autorizado, usar un issue de prueba para observar el estado antes y después del cierre. Si no está disponible, revisar la operación propuesta y registrar la verificación remota como pendiente. La cobertura se concentra en las operaciones observables de las skills en los clientes soportados.

## Lote 1 · Estructura y actualización de fases

- [x] @code-developer · T01 Definir el roadmap de fases: actualizar `ai-toolkit/skills/roadmap/SKILL.md` con metadata, estados, tablas y condiciones de fase. Definir PoCs, historial condensado, apertura, cierre y replanificación con IDs estables y un máximo de una fase activa.
- [x] @code-developer · T02 Conservar el roadmap desde constitution: cambiar `ai-toolkit/skills/constitution/SKILL.md` para usar la actualización de T01 ante `Regenerate all` si ya existe un roadmap, manteniendo el camino de creación inicial.

## Lote 2 · Especificación y limpieza

- [x] @code-developer · T03 Unificar el descubrimiento de candidatas: hacer que `specify-feature` reúna issues abiertos y filas elegibles, incluida `Specified` sin carpeta. Deduplicar por URL canónica e IDs de requisitos existentes y conservar el descubrimiento local si falta GitHub.
- [x] @code-developer · T04 Vincular los requisitos al roadmap: asignar el ID y escribir `Source Issue:`, `Roadmap Item:` y `Spec impact` cuando apliquen. Tras generar los requisitos, el orquestador actualiza o añade una sola fila. Si no hay fase activa, promueve la primera planificada o crea la siguiente, y avisa al superar 15 filas.
- [x] @code-developer · T05 Auditar el diff de entrega: obtener el diff de la PR o las referencias reproducibles de base y punta, revisar archivos fuera de `specs/` con `Spec impact` como contexto y trasladar las decisiones de diseño al TechSpec antes de borrar su fuente. Mantener la carpeta si falta evidencia de la revisión.
- [x] @code-developer · T06 Registrar el cierre en su fila: resolver el issue por URL declarada o por la fila vinculada sin inferir por números del plan. Exigir plan completo y auditoría aprobada. Confirmar el cierre del issue abierto o la integración si ya estaba cerrado o no existe. Editar solo `Status` al marcar `Done` y preguntar una vez por el cierre de fase cuando corresponda.

## Lote 3 · Migración y comprobación

- [x] @code-developer · T07 Migrar el roadmap del toolkit: cotejar en la base integrada las PR #70 y #71, preservar el cierre y el gate originales de la fase 1, identificar F1.7/F1.8 como entregas posteriores bajo sus IDs y enlazar #70. Reservar la fase 2 para trabajo nuevo y conservar el historial sin reconstruir carpetas ni issues.
- [x] @tester · T08 Verificar los flujos en repositorios desechables: comprobar un recorrido de creación y actualización con PoCs, otro de especificación con candidatos duplicados y transición de fase, y otro de limpieza con Git local. Cubrir pérdida de referencias, estado de bloqueo y verificación de entrega sin issue en casos representativos. Revisar la selección y cierre externo sin actuar sobre issues del proyecto.
  - Evidence: [verification.md](verification.md) registra D1–D5 corregidos y verificados con fixtures y Git real. Prefijos y diff correctos; no hay E2E de ambas CLI.
- [x] @judge · T09 Revisar la integridad del cambio: cotejar el diff de T07 con la base y comprobar la trazabilidad de los requisitos, la conservación de cambios ajenos, el orden de auditoría y borrado, la cobertura de T08 y el uso de los checks de CI.
  - Evidence: Juez PASS tras corregir retención y reintento de limpieza, deduplicación offline y cierre de fase; git diff --check correcto. Revisión estática.
