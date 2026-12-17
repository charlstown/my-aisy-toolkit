---
aisy_plan: 1
id: 20261217-registro-en-claude-code
title: 'f03-Registro en Claude Code'
requirements: specs/20261217-registro-en-claude-code/requirements.md
issue: 90
roadmap: F3.7
branch: 20261217-registro-en-claude-code
depends_on: []
---
# Plan · f03-Registro en Claude Code

Spec alignment: required
Batch review: required

## Cobertura y alcance de validación

La referencia de los requisitos es `ae483a8`. F3.5 ya se integró en la PR #101. F3.6 trata la planificación y F3.8 la identidad opcional del escritor en Codex. Ninguna requiere esperar a otra PR. En T02 conservar el inicio v1 sin `writer` y respetar el par opcional de F3.8 si ya está integrado. Limitar cualquier excepción de activación por sesión a Claude Code desatendido.

| Resultado | Evidencia inspeccionada | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001, activación entre sesiones | En `tools/unattended/test_aisy_unattended.py`, `SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter` comprueba ausencia y luego una sola señal en los prompts del runner real con runtimes simulados. | Ampliar | Falta comprobar que el runner retira la señal tras la baja. Una señal obsoleta mantendría la sesión siguiente suscrita. |
| FR-003, SC-002, bloqueo | En el mismo archivo, `ValidFinalResultTests.test_blocked_exits_3_reports_reason_and_stops` exige una invocación, motivo visible y código 3. | Reutilizar | La respuesta simulada deja sin verificar qué motivo genera Claude Code ante una denegación. |
| FR-001 a FR-003, SC-001 y SC-002, T15 de #86 | `615282cd:specs/20261215-exponer-la-ejecucion-de-tareas/verification.md` documenta dos ejecuciones suscritas sin eventos, una traza parcial y una escritura aislada correcta. | Manual | Identificar la operación fallida y observar el resultado, el silencio y ambos cierres reales. |
| FR-002 y FR-005, esquema y Git | `.github/scripts/verify-execution-record.ps1` comprueba ejemplos, campos de inicio y cierre, aislamiento, exclusión, archivos versionados y retirada con eventos de prueba. | Reutilizar | El emisor está simulado. Comprobar el ciclo de vida real dentro de T15 a T17. |
| FR-004 a FR-006, SC-003, T16 y T17 de #86 | `ai-toolkit/skills/implement-feature/SKILL.md`, pasos 4a a 4d, define cuándo emite cada escritor. Los ensayos interactivos de Claude quedaron aplazados en `615282cd`. | Manual | Observar permisos, espera, parada y aislamiento en paralelo con la skill instalada. |
| FR-006, SC-004, T07 de #92 | `f33430b:specs/20261217-planes-ejecutables/verification.md` recoge la recepción de los tres informes en Codex. | Manual | Falta observar despachos nativos y persistencia en Claude Code. Es un ensayo del producto en repositorios independientes. |
| Revisión de los lotes | Pasos 4 y 4e de la skill y contrato v1 de `ai-toolkit/README.md`. | Revisión | En la única revisión inicial de 4e, el juez nativo comprueba en el lote 1 la causa, el alcance y las salvaguardas. En el lote 2 contrasta las evidencias reales, el seguimiento separado y la alineación documental. |

T15 a T17 y el ensayo de #92 son las pruebas de extremo a extremo. Usar copias desechables independientes, con agentes nativos y la skill instalada desde la revisión ensayada. Recoger en `verification.md` versiones de Claude Code y Git, revisión del toolkit, hash instalado, comandos, trazas pertinentes sin datos sensibles, resultados y límites por escenario. Distinguir las tareas históricas de los identificadores de este plan. Si falta una sesión real, identificar el escenario sin verificar y conservarlo pendiente.

Para T15, desde el worktree vinculado en la rama del plan, usar `py -3 tools/unattended/aisy_unattended.py --plan <plan> --runtime claude --max-sessions 4`, sustituyendo `<plan>` por la ruta relativa al plan v1. Mantener `acceptEdits` y los permisos habituales del runner. Preparar una tarea resoluble, otra bloqueable por un archivo ausente y una humana pendiente. Comparar series en `.aisy/execution/<plan-id>/` con `git log` y `git show`. Antes de retirar, registrar `git status --porcelain`, `git ls-files -- .aisy` y la integridad de archivos previos y de la suscripción. Desde el principal, usar `git worktree remove <ruta>` sin forzar y comprobar la desaparición de los registros y la conservación de los commits.

La suite Python y la CI carecen de sesiones reales. Conservar en la PR los cuatro controles de `.github/workflows/verify.yml` con `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/<script>` para `verify-execution-record.ps1`, `verify-aisy-install-matrix.ps1`, `verify-aisy-prefix.ps1` y `verify-observability.ps1`, además de `pr-title-check.yml`. La matriz comprueba hashes de ambos instaladores, perfiles y utils. Repetir un ensayo solo tras cambios relevantes, incidencias pendientes o controles obligatorios.

## Lote 1 · Diagnóstico y emisión con los permisos habituales

- [x] T01 · @tester · Localizar la omisión en una sesión suscrita: Reproducir el caso activo de T15 antes de modificar la skill. Contrastar la señal del runner, las llamadas y respuestas nativas, el primer fallo y el motivo devuelto. Obtener una traza completa del tramo afectado conservando los permisos y separando las sondas del resultado estándar.
  - Check: En verification.md identificar la operación que impide emitir y si es la consulta repetida del directorio Git común. Una explicación de la sesión o un Write aislado son insuficientes para atribuir la causa.
  - Evidence: [Diagnóstico de T01](verification.md#t01--diagnóstico-de-la-sesión-suscrita)
- [x] T02 · @code-developer · Corregir la emisión y preservar el resultado de la tarea: En ai-toolkit/skills/implement-feature/SKILL.md corregir la causa demostrada en T01. Solo si la segunda consulta bloquea la emisión, usar en Claude desatendido la señal del runner para toda la sesión y aplicar la baja en la siguiente. Mantener la comprobación interactiva por escritura. Ante un fallo opcional desactivar el registro en silencio hasta terminar la sesión, sin contaminar reason ni alterar resultado, permisos o reintentos.
  - Check: Conservar el emisor nativo único, las guardas de rutas, marcador y archivos versionados y los puntos de emisión v1. Cerrar solo inicios confirmados en esa sesión. Dejar abierto un inicio si pudo crearse un commit aún sin verificar. Comprobar las rutas en catalog.yaml.
  - Evidence: git diff --check: código 0. Los cuatro controles de verify.yml pasaron y la suite desatendida pasó 38 pruebas.
- [x] T03 · @test-developer · Cubrir la retirada de la señal en el runner: Ampliar test_each_session_receives_the_plan_through_its_runtime_adapter en tools/unattended/test_aisy_unattended.py. Retirar la suscripción real tras el lanzamiento activo de Claude y observar que el siguiente prompt del runner omite la línea de activación. Reutilizar la secuencia existente.
  - Evidence: py -3 -B tools/unattended/test_aisy_unattended.py SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter -v: pasó.
- [x] T04 · @tester · Verificar la señal y el bloqueo del runner: Desde la raíz ejecutar `py -3 -m unittest discover -s tools/unattended -p "test_*.py" -k test_each_session_receives -k test_blocked_exits_3`. Si cambia el código compartido del runner, ejecutar en su lugar el descubrimiento completo sin filtros para cubrir ambos adaptadores.
  - Check: Verificar la transición de la señal al cambiar la suscripción y la parada con código 3 y motivo real. Registrar selección y resultado.
  - Evidence: [Verificación enfocada de T04](verification.md#t04--señal-de-suscripción-y-parada-del-runner)

## Lote 2 · Sesiones reales y trazabilidad de la entrega

- [-] T05 · @tester · Comprobar T15 tras la corrección: Ejecutar T15 con suscripción, sin ella, con .aisy versionado y con denegación opcional. En el caso activo cotejar plan, task y exec de cada par, baseline y commit de completed y blocked. Si rige la activación por sesión, retirar la suscripción tras un inicio en una copia adicional y comprobar el cierre en curso y la ausencia de eventos en la siguiente sesión.
  - Check: Sin suscripción o con .aisy versionado, cero marcadores y eventos nuevos. Comparar con el control sin registro los reintentos, el resultado y el código 3. La salida solo explica el bloqueo real. Documentar la limpieza y la retirada.
  - Reason: Omitida por indicación expresa del usuario. Claude Code alcanzó el límite mensual y T15 queda aplazada en la issue #90. [Seguimiento en la issue #90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7820971451)
- [-] T06 · @human · Observar T16 y denegar una escritura opcional: En Claude Code secuencial con default y acceptEdits observar el inicio antes de la petición humana y una parada para revisión sin commit con cierre stopped. Denegar una escritura opcional y comprobar que la tarea continúa sin reintentar el registro. Sin suscripción comprobar que no aparecen solicitudes adicionales. Aportar las evidencias por modo.
  - Check: Confirmar expresamente los resultados, incluido stopped sin campo commit, la comprobación de suscripción antes de escribir y la continuidad de la tarea tras la denegación.
  - Reason: Omitida por indicación expresa del usuario el 2026-12-17. La comprobación humana no puede realizarse ahora. [Seguimiento en la issue #105](https://github.com/charlstown/my-aisy-toolkit/issues/105)
- [-] T07 · @tester · Contrastar T17 y reunir las evidencias interactivas: Ejecutar dos planes suscritos en paralelo en Claude Code interactivo en worktrees separados. Cotejar cada serie con su plan y su trabajador, verificar que el coordinador solo resume y documentar T16 y T17 en verification.md. Comprobar estado y retirada según el procedimiento común.
  - Check: Dos series independientes y cero eventos del coordinador. En copias aparte con marcador incompatible o ruta insegura verificar la preservación de archivos y la suspensión silenciosa del registro. Contrastar la integridad del directorio Git común salvo los cambios propios de Git.
  - Reason: Omitida por indicación expresa del usuario. El límite mensual de Claude Code impidió iniciar T17 en dos intentos. [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)
- [-] T08 · @tester · Reproducir por separado T07 de la issue 92: En tres repositorios desechables de Claude Code ejecutar el paso 4e real sobre un lote mínimo. Contrastar los despachos nativos con los commits y progress.md. Introducir el informe incompleto al recibir el veredicto. Preparar un resumen separado para la issue 90 con versiones, revisión y pruebas por escenario.
  - Check: PASS aprueba con un solo despacho inicial. Tras un CHANGES_REQUESTED accionable y su corrección, la segunda ronda revisa el lote completo. Detener el ensayo del informe incompleto antes de la segunda ronda y comprobar invalid con el lote pending.
  - Reason: Omitida por indicación expresa del usuario. Los tres ensayos del juez requieren sesiones reales de Claude Code. [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)
- [-] T09 · @human · Registrar los resultados del juez en la issue 90: Publicar en #90 el resumen específico de T08 con la versión de Claude Code, la revisión del toolkit y las evidencias de los tres escenarios, separado de T15 a T17.
  - Check: Confirmar la publicación con el enlace al comentario de seguimiento de T07 de #92.
  - Reason: Omitida por indicación expresa del usuario. La publicación se aplaza junto con los ensayos de T08 que aportan sus resultados. [Seguimiento en la issue #106](https://github.com/charlstown/my-aisy-toolkit/issues/106)
- [x] T10 · @code-developer · Alinear las especificaciones con la entrega: En la rama de la feature antes de publicar, contrastar los cambios reales con specs/product-spec.md, specs/tech-spec.md, F3.7 de specs/roadmap.md y las demás especificaciones afectadas. Actualizar la ejecución desatendida, ADR-019, la estrategia de pruebas, el contrato de ai-toolkit/README.md y la fila vinculada según lo entregado.
  - Check: Dejar evidencia de las secciones modificadas, los documentos ya alineados y las limitaciones verificadas. Identificar el vínculo de roadmap o dejar constancia de su ausencia si falta.
  - Evidence: [Alineación de T10](verification.md#t10--alineación-de-las-especificaciones)
