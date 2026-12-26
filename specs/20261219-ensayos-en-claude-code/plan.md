---
aisy_plan: 1
id: 20261219-ensayos-en-claude-code
title: 'f05-Ensayos del registro y del juez en Claude Code'
requirements: specs/20261219-ensayos-en-claude-code/requirements.md
issue: 106
roadmap: F3.7
branch: 20261219-ensayos-en-claude-code
depends_on: []
---

# Plan · f05-Ensayos del registro y del juez en Claude Code

Spec alignment: required
Batch review: required

### Alcance de validación

Verificar en Claude Code la corrección integrada en la PR #107. La carpeta histórica de F3.7 retirada en la PR #108 sirve como referencia de sus ensayos T05 a T09. Las PR #103 y #104 no condicionan estas pruebas ni la entrega. Los escenarios pendientes son los de #105 y #106.

| Resultados y tareas | Evidencia existente | Decisión | Cobertura pendiente |
|---|---|---|---|
| FR-001, FR-002 y SC-001 · T01 | `test_aisy_unattended.py`, `SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter` comprueba la activación cuando aparece la suscripción y su baja en la siguiente sesión. `ValidFinalResultTests.test_blocked_exits_3_reports_reason_and_stops` verifica motivo, código 3 y un despacho. | Reutilizar el control acotado y ejecutar T15 con Claude Code real | Los adaptadores simulados cubren al runner. Faltan la emisión real, su correlación con Git y el efecto de los controles sobre la sesión y la tarea. |
| FR-001, FR-003 y SC-002 · T02 | `verify-execution-record.ps1` valida un cierre `stopped` y rechaza el campo `commit` en ese estado con datos de prueba. | Claude Code secuencial con operador automatizado autorizado | Orden de suscripción, inicio y petición humana, y respuesta a la denegación real en el cliente. |
| FR-001, FR-004, FR-008 y SC-003 · T03 | `verify-execution-record.ps1` distingue series por worktree y protege otros archivos ignorados al comprobar la retirada. | Corregir la guarda y verificar en Claude Code | Emisión de cada trabajador, silencio del coordinador, preservación ante guardas incompatibles e integridad de Git común en ejecución real. |
| FR-005 y SC-004 · T04 y T05 | La verificación anterior del registro deja pendientes los ensayos del juez de #92 en Claude Code. La evidencia de Codex sirve de referencia para cotejar los despachos. | Manual en tres repositorios de ensayo y confirmación de publicación | Despachos y estados persistidos del paso 4e en Claude Code, más seguimiento separado en #90 y #106. |
| FR-006 y alineación de la entrega · T01 a T06 | El diagnóstico del plan histórico aporta la revisión y las limitaciones de las sesiones anteriores. | Revisión del lote 1 | Cotejar versiones, huella de la skill instalada y trazas por escenario, más referencias y cambios documentales. |

Ejecutar el control del runner una vez con `py -3 -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_each_session_receives_the_plan_through_its_runtime_adapter -k test_blocked_exits_3_reports_reason_and_stops`. Para T15, desde la raíz de la copia de ensayo que contiene el plan, usar `py -3 -B tools/unattended/aisy_unattended.py --plan <ruta-relativa> --runtime claude --max-sessions <n> --session-timeout <segundos>`. Anotar los límites elegidos. La primera sesión real prevista comprueba la disponibilidad de Claude Code. Si la cuota impide el despacho, documentar el impedimento y aplazar los ensayos afectados hasta contar con una sesión real.

Preparar repositorios desechables con la skill candidata instalada y registrar en `verification.md` la versión de Claude Code, la revisión del toolkit y el SHA-256 de la skill. Identificar las comprobaciones por escenario y los modos de permisos en T16. Reutilizar la preparación y el cotejo, con cada control aislado en la modalidad donde corresponde. Las pruebas reales aportan evidencia en el límite entre el cliente, la skill y Git. La cobertura existente mantiene su función de contrato y no requiere ampliación para esta entrega de verificación.

El flujo Verify de la PR mantiene los controles de Windows. Si un hallazgo requiere modificar producción, llevarlo al escritor para ajustar el plan y acotar la regresión al comportamiento afectado antes de repetir los ensayos pertinentes. Los delegados devuelven evidencias y pueden registrarlas en `verification.md`. El escritor actualiza los registros del plan, crea los commits verificados y gestiona la entrega de la rama. La persona autorizó expresamente reasignar T05 y publicar ambos comentarios en los issues existentes #90 y #106. Mantener el estado de cada issue.

La persona autorizó ampliar T01 para corregir la fuente distribuible de `aisy-implement-feature` y verificar la regresión de T15 en Claude Code. La corrección debe asegurar que la ejecución desatendida suscrita intenta registrar el inicio y, tras verificar el commit, su cierre con el ID completo de Git, también en la salida por bloqueo. Repetir el caso suscrito y los controles afectados en copias desechables, y conservar las evidencias anteriores y la regla de silencio ante fallos opcionales.

Para desbloquear T03, corregir la comprobación de rutas en la fuente distribuible de `aisy-implement-feature`. Conservar la emisión nativa y las reglas de suscripción y permisos. Reutilizar la evidencia del cotejo paralelo y de la retirada ordinaria. En Claude Code real, repetir el control de redirección y contrastarlo con una ruta ordinaria. Verificar el marcador incompatible si cambia su comprobación.

- Review · Lote 1 · Contrastar T01 a T03 con los resultados, trazas y commits exigidos. Comprobar la versión de Claude Code, la revisión del toolkit, la huella de la skill instalada y los límites de la evidencia.
- Review · Lote 1 · Verificar que T04 y T05 mantienen separados los dictámenes de los lotes de prueba, el seguimiento en GitHub y la aprobación de este lote. Contrastar el resumen enlazado y las evidencias del registro.
- Review · Lote 1 · Verificar la alineación de T06 en la rama de la feature y la trazabilidad de los documentos afectados, incluidos los que ya reflejaban la entrega.

## Lote 1 · Ensayos reales y evidencias de Claude Code

- [x] T01 · @tester · Verificar el registro desatendido T15: Ejecutar los controles del runner y ensayar en Claude Code los casos suscrito, sin suscripción, con .aisy versionado, con escritura opcional denegada y con retirada de suscripción después de un inicio. Cotejar plan, task, exec, baseline y commit de completed y blocked con Git. Registrar efectos sobre eventos, reintentos, resultado, limpieza y código de salida.
  - Check: El bloqueo deliberado devuelve 3 con su motivo real. Sin suscripción o con .aisy versionado hay cero marcadores y eventos nuevos. La denegación desactiva el registro en la sesión. Al retirar la suscripción, la sesión activa cierra y la siguiente carece de eventos nuevos.
  - Evidence: [Regresión de T15 tras la corrección](verification.md#t01--regresión-de-t15-tras-la-corrección)
- [x] T02 · @tester · Observar el registro secuencial T16: En copias desechables con Claude Code secuencial, observar el inicio antes de la petición humana en default y acceptEdits. Detener para revisión antes del commit, denegar una escritura opcional y contrastar el caso sin suscripción. La persona autorizó que un operador automatizado responda a los diálogos de prueba. Documentar sus acciones y las evidencias por modo de permisos.
  - Check: El cierre correlacionado es stopped y carece de commit. La denegación deja que la tarea continúe y no provoca otro intento de escritura. Sin suscripción hay cero eventos y cero peticiones adicionales atribuibles al registro.
  - Evidence: [Ensayo T16 por modo de permisos](verification.md#t02--registro-secuencial-t16)
- [x] T03 · @code-developer · Cotejar las series de ejecución paralela T17: Ejecutar dos planes suscritos en Claude Code interactivo con worktrees separados. Cotejar cada serie con su plan y su trabajador, verificar la retirada ordinaria de los worktrees y probar en copias desechables separadas las guardas ante un marcador incompatible y una ruta no admisible. Corregir la guarda de FR-008 y verificar la regresión con Claude Code en una ruta redirigida y otra válida.
  - Check: Dos series independientes y cero emisiones del coordinador. Cada guarda suspende el registro en silencio y preserva los archivos. El cotejo del directorio Git común solo muestra cambios propios de Git.
  - Evidence: [Regresión de la guarda T17 y límites observados](verification.md#regresión-de-la-guarda-t17)
- [x] T04 · @tester · Verificar el comportamiento del juez en lotes de prueba: Ejercitar el paso 4e en tres repositorios desechables independientes de Claude Code. Cotejar los despachos nativos, los commits y progress.md para un PASS, un CHANGES_REQUESTED accionable seguido de corrección y un informe incompleto. Preparar el resumen de cada escenario con su evidencia.
  - Check: PASS aprueba con un solo despacho inicial. Tras corregir CHANGES_REQUESTED, el segundo despacho revisa todo el lote. El informe incompleto deja la primera ronda invalid y el lote pending antes de la segunda.
  - Evidence: [T04 · Juez nativo en Claude Code](verification.md#t04--juez-nativo-en-claude-code)
- [x] T05 · @code-developer · Registrar las evidencias del juez en los issues de seguimiento: Publicar en #90 el resumen de T04 con versión de Claude Code, revisión del toolkit y evidencia por escenario. Enlazar ese comentario desde #106 y mantener las evidencias de T15 a T17 en su apartado separado.
  - Check: Aportar los enlaces a ambos comentarios y confirmar que el resumen identifica los tres escenarios y sus evidencias.
  - Evidence: [Publicación y verificación de los comentarios en #90 y #106](verification.md#t05--publicación-de-las-evidencias-del-juez)
- [x] T06 · @code-developer · Alinear las especificaciones con la evidencia de entrega: En la rama de la feature y antes de publicar, contrastar lo entregado con specs/product-spec.md, specs/tech-spec.md, el ítem F3.7 de specs/roadmap.md y las demás especificaciones afectadas. Actualizar las que lo requieran según los resultados y registrar en verification.md las limitaciones observadas.
  - Check: La evidencia identifica las secciones actualizadas, los documentos ya alineados y el vínculo de roadmap o su ausencia si corresponde.
  - Evidence: [Alineación de las especificaciones](verification.md#t06--alineación-de-las-especificaciones)
