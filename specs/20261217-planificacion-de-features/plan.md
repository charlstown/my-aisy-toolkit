---
aisy_plan: 1
id: 20261217-planificacion-de-features
title: 'f02-Planificación de features'
requirements: specs/20261217-planificacion-de-features/requirements.md
issue: 89
roadmap: F3.6
branch: 20261217-planificacion-de-features
depends_on: []
---
# Plan · f02-Planificación de features

Spec alignment: required
Batch review: required

## Cobertura y alcance de validación

| Resultado | Evidencia inspeccionada | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001 a FR-003, SC-001 y SC-002. Descubrimiento | En `ae483a8`, el paso 1 de `ai-toolkit/skills/plan-feature/SKILL.md` cuenta requisitos. La sección «Selección y generación» de `specs/20261217-alinear-las-especificaciones-al/verification.md` en la rama de F3.5 comprobó la cantidad de archivos. Las sesiones quedaron limitadas por permisos y autenticación. | Manual, T03 | Ampliar el ensayo de `specs/tech-spec.md` con carpetas mixtas y planes existentes. Observar las preguntas y los archivos en sesiones reales. |
| FR-004. Regeneración y copias | El paso 1 protege el progreso y la rama. «Reading precedence» de `ai-toolkit/README.md` determina la copia efectiva. La prueba histórica de ruta comprobó que existía el archivo. | Manual, T04 | Una clasificación incorrecta podría ofrecer un plan protegido o preferir una copia obsoleta. |
| FR-005, FR-006 y SC-003. Cierre | El paso 5a valida cada plan y el 6 muestra el menú A/B. No se hallaron pruebas de conversación en `.github/` ni `tools/`. | Manual, T03 y T04 | Observar el cierre para uno y varios planes, la espera de iniciativa y la parada por validación fallida. |
| Distribución y controles de PR | `.github/scripts/verify-aisy-install-matrix.ps1` comprueba destinos y SHA-256 en los dos instaladores para `default`, `ui-ux` y `utils`. `verify-aisy-prefix.ps1` comprueba nombres y comandos públicos. | Reutilizar | La CI protege la distribución del artefacto compartido. El diálogo requiere pruebas de extremo a extremo con los clientes. |
| Coherencia del flujo | Pasos 1, 5a y 6 de la skill compartida y secciones de impacto de los requisitos. | Revisión | En la única revisión inicial del paso 4e de cada lote, el juez nativo comprueba en el lote 1 las protecciones, los mecanismos nativos y el cierre condicionado, y en el lote 2 la evidencia de cambios y paradas y su reflejo en las especificaciones. |

F3.5 ya se integró en la PR #101. Partir del comportamiento integrado y conservar la numeración y la alineación final. F3.7 y F3.8 pueden coincidir en las especificaciones. Mantener sus cambios al integrar sin condicionar esta entrega a sus PR.

En repositorios Git desechables, cargar la revisión de la skill que se va a entregar. Anotar en `verification.md` versiones, revisión, invocaciones, preguntas, resumen, cambios y limitaciones. Comparar `git status --porcelain=v1 -uall` y los hashes de los planes antes y después. Si falta acceso a un cliente, dejar explícita la comprobación pendiente. Los ensayos de T03 y T04 cubren el diálogo sin automatizar comparaciones de prosa ni multiplicar todas las variantes por cliente.

Conservar en cada PR `.github/workflows/pr-title-check.yml` y los cuatro controles de `.github/workflows/verify.yml`. Este último usa `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/<script>.ps1` con `verify-aisy-install-matrix`, `verify-aisy-prefix`, `verify-observability` y `verify-execution-record`. Ninguno ejecuta sesiones de extremo a extremo. Reservar la ejecución completa para la CI obligatoria y repetir localmente solo los controles afectados por un fallo o cambio posterior. El ejecutor desatendido queda fuera de este cambio.

## Lote 1 · Selección de requisitos y cierre de la planificación

- [x] T01 · @code-developer · Clasificar las carpetas antes de ofrecer una selección: En el paso 1 de ai-toolkit/skills/plan-feature/SKILL.md, dar prioridad a la ruta explícita. Sin ruta, buscar los requisitos y clasificar cada plan efectivo con sus protecciones. Mantener el aviso si faltan requisitos. Anunciar y elegir la única carpeta sin plan. Con varias, preguntar por todas en el mecanismo nativo, primero las que necesitan plan e indicando cuáles admiten regeneración. Si todas tienen plan, explicar la ruta para regenerar y detenerse.
  - Check: Aplicar la precedencia de worktree, rama y copia principal con sus requisitos. Informar de la copia preferente inválida antes de actuar. Conservar los controles de versión, progreso, rama y pérdida de tareas al seleccionar por cualquier vía.
  - Evidence: git diff --check -- ai-toolkit/skills/plan-feature/SKILL.md: código 0; revisión del paso 1 y de la precedencia publicada.
- [x] T02 · @code-developer · Condicionar una única recomendación a la validación: En el paso 6 conservar el resumen de cada plan escrito y validado en 5a. Sustituir el menú por una sola sugerencia de aisy-implement-feature para ejecutar el conjunto y abrir las PR en el idioma y la sintaxis del entorno. Esperar la iniciativa del usuario. Mantener la derivación a aisy-clarify para editar planes protegidos y suprimir el cierre de éxito si no hay plan válido.
  - Check: Revisar que el texto de la skill conserva las preguntas propias de cada entorno y que las rutas de catalog.yaml siguen apuntando al mismo artefacto en ambos perfiles. Evitar introducir un nuevo modo de generación múltiple.
  - Evidence: rg verificó AskUserQuestion/ask_user_question, cierre tras 5a y una recomendación; rg --crlf -n plan-feature/SKILL.md catalog.yaml devolvió la misma ruta en default y ui-ux, código 0.

## Lote 2 · Comprobación en los dos clientes y alineación documental

- [x] T03 · @tester · Observar la selección y el cierre en sesiones reales: Invocar $aisy-plan-feature sin ruta en Codex con tres planes pendientes, uno completado y una carpeta sin plan. Verificar anuncio, cero preguntas de selección y solo un plan nuevo. Volver a invocar con las cinco planificadas. En Claude Code, invocar /aisy-plan-feature con varias pendientes de plan y otras protegidas y regenerables. Observar orden, etiquetas y pregunta nativa. Solicitar juntos los planes que faltan y observar el cierre del conjunto.
  - Check: Al estar todas planificadas, exigir explicación por ruta y cero escrituras. Tras cada éxito, comprobar resumen, idioma y una sola sugerencia de $aisy-implement-feature en Codex o /aisy-implement-feature en Claude Code, sin menú, sugerencia de aclaración ni ejecución automática.
  - Evidence: [Verificación de T03](verification.md#t03)
- [x] T04 · @tester · Contrastar rutas explícitas y paradas sin escritura indebida: Probar sin ruta cero requisitos y un solo plan pendiente. Con otra carpeta sin plan, indicar la ruta de requisitos de un plan regenerable. En la vista Feature del tablero comprobar que conserva su número y sigue visible un plan histórico sin prefijo. En copias separadas probar progreso v1, v0 marcado, versión futura, rama discordante y riesgo de perder tareas. Invalidar la copia preferente en un worktree con copia principal válida. Provocar un fallo de 5a sin corregir en otro ensayo.
  - Check: Cotejar el aviso de ausencia, la conservación del plan único y la regeneración exclusiva del solicitado. Verificar las derivaciones a aclaración, advertencias o reconciliación según el caso, sin sustituir copias protegidas. Ante fallo de validación exigir diagnóstico y cero cierres de éxito.
  - Evidence: [Verificación de T04](verification.md#t04)
- [x] T05 · @code-developer · Alinear las especificaciones con la entrega: En la rama de la feature y antes de publicar, comparar lo implementado con el perfil default de specs/product-spec.md, el catálogo compartido y la estrategia de pruebas de specs/tech-spec.md, F3.6 de specs/roadmap.md y cualquier otra especificación afectada. Actualizar lo necesario para reflejar selección, regeneración y cierre y dejar evidencia de los documentos ya alineados y de la ausencia de vínculo al roadmap si procede.
  - Check: Contrastar la entrega de #89 y #100 con las evidencias de los dos clientes. Mantener #89 como issue de origen y distinguir las comprobaciones realizadas de las pendientes.
  - Evidence: [Verificación de T05](verification.md#t05)
