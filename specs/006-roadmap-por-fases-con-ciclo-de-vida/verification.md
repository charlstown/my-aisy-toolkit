# Verificación 006/T08 · Roadmap por fases

Fecha 2026-12-10 · Primera revisión en `c91274e` · Revisión de correcciones D1–D5 **PASS** · Resultado **COMPLETED** en el alcance disponible

## Alcance y resultados iniciales

| Recorrido | Evidencia | Resultado |
|---|---|---|
| Promoción de fase y `constitution` | Un fixture tomó el roadmap migrado con fase 2 planificada, cambió el encabezado y la línea de estado al activar y comparó `Closed phases` byte a byte. El paso 3 de `constitution` selecciona el modo actualización si ya existe un roadmap. | El oráculo conservó el historial y dejó una sola fase activa. La creación incluye un ejemplo de fase 0 con vínculo al TechSpec. Su lectura desde `specify-feature` falla en D1. |
| Especificación | Una fila `F2.1` y un issue de prueba compartieron una URL canónica. El oráculo produjo un vínculo único, puso la URL seguida del ID en los requisitos y cambió solo su celda `Status`. Una segunda prueba añadió una fila sin issue y promovió la fase 2. | Los casos ordinarios coinciden con el contrato. La carrera en D2 deja sin resolver el vínculo al ítem efectivo. |
| Auditoría Git | Repositorio Git desechable sin remotos. Se confirmó un cambio a `src/storage.txt` fuera de `specs/` y se integró localmente en `main`. El oráculo preservó la carpeta y el estado si faltaba el SHA de entrega. | Git devolvió `A src/storage.txt` al consultar el diff de base y punta. La verificación de integración falla en D3 pese a que Git local acredita la entrega. |
| Cierre y estado | Revisión de `clean-feature` en los pasos 2, 4.5, 6.5 y 6.7. El oráculo comparó las celdas que no son `Status` al marcar una entrega. | Las instrucciones limitan el issue a fuentes explícitas, exigen trasladar el diseño antes de borrar, y preservan el estado si falla el cierre. La entrega a `roadmap` repite la decisión de cierre en D4. |
| Migración del toolkit | Comparación con `git show 4cc1c8b:specs/roadmap.md` y los commits de integración `15af53f` y `4cc1c8b`. | Se mantienen `F1.1–F1.6`, cierre `2026-08-09` y gate `Met`. `F1.7` y `F1.8` aparecen como entregadas después del cierre, con #68, #65 y PR #70. La fase 2 sigue planificada y vacía, sin reconstruir las carpetas históricas. |
| Distribución y espacios | `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` y `git diff --check f3da28b..HEAD`. | Salida 0. El primer comando comprobó los prefijos de las 14 skills del catálogo de 006. |

## Hallazgos de la primera revisión

1. **D1 · La fase 0 queda fuera del descubrimiento.** El ejemplo de `roadmap` define `## 🧪 Phase 0 — PoCs` con `P0.1` como `Planned`. `specify-feature` Step 1b enumera solo los prefijos 🟢, ⏳ y 🚀. Interpretar también la cabecera 🧪 y su línea de estado permite que la prueba de concepto sea candidata sin una fuente GitHub paralela.
2. **D2 · Una fila concurrente puede dejar un vínculo huérfano.** Reservar `F2.2` para un issue y añadir su URL bajo `F2.3` antes de Step 4a. Con la instrucción actual, la fila efectiva se actualiza a `Specified`, pero el requisito que ya se escribió conserva `Roadmap Item: F2.2`. La relectura debe reconciliar ese encabezado con el ID de la fila encontrada por URL inequívoca. Si hay ambigüedad, conservar las filas y registrar el gap.
3. **D3 · La entrega local sin issue no se acredita.** Step 6.7 exige `git fetch origin main` y la comparación con `origin/main`. En el fixture, `git remote get-url origin` dio 2, la comparación con `origin/main` dio 128 y `git merge-base --is-ancestor <head> refs/heads/main` pasó de 1 antes de integrar a 0 después. Si el repositorio solo usa una rama de integración local, emplear esa referencia verificada. Cuando sí exista una referencia remota de integración, conservar su verificación y no asumir que la rama local la sustituye.
4. **D4 · Se vuelve a solicitar la acción de cierre.** `clean-feature` Step 6.7 pide cerrar la última fase y delega con esa acción ya elegida. `roadmap` Update mode Step 2 manda preguntar otra vez por la acción. Saltar la selección de acción si el invocador ya la proporciona, manteniendo la revisión del cambio propuesto antes de escribir.

## Revisión de las correcciones

| Caso | Resultado |
|---|---|
| D1 | La cabecera 🧪 de la fase 0 es reconocida por `specify-feature`. Su estado se lee de `Status`. La promoción conserva la cabecera y el ID `P0.1`, y `clean-feature` tiene en cuenta esa fase para detectar la última entrega. |
| D2 | Una coincidencia inequívoca de la URL bajo `F2.3` prevalece sobre la reserva `F2.2`. Se reconcilia el encabezado si el requisito conserva la reserva y la fuente de origen, antes de cambiar la fila a `Specified`. Una edición concurrente en el requisito impide la escritura. |
| D3 | `git rev-parse --verify "refs/heads/main^{commit}"` y la comparación de ascendencia sobre esa punta devolvieron 0 tras integrar. La comparación con la punta previa devolvió 1. La referencia inexistente falló. La instrucción distingue el caso local del remoto y rechaza una referencia de seguimiento desactualizada si falla el fetch. |
| D4 | `clean-feature` pasa la acción elegida y el número de fase. `roadmap` valida que siga siendo aplicable y omite la selección duplicada. Si la fase ya cambió, el archivo queda intacto. La confirmación del diff propuesto se mantiene. |

`git diff --check` pasó en la revisión corregida. La comprobación de prefijos se reutiliza de la ejecución del implementador para esa revisión.

**D5 · La fase de PoCs admite por error trabajo ordinario.** Si la fase 0 está activa, la fase 1 está planificada y se especifica un issue ordinario sin fila previa, Step 3 de `specify-feature` asigna `P0.n` y Step 4a añade una fila con un título plano. La plantilla reserva esos IDs a PoCs explícitas y exige vínculos al TechSpec. El trabajo ordinario debe añadirse a la fase de features correspondiente, sin activar una segunda fase ni convertirlo en una PoC.

### Retest D5

Se cotejaron las instrucciones corregidas de `specify-feature` y `roadmap` y se aplicaron sus reglas a tres fixtures Markdown con la fase 0 activa:

1. Con la fase 1 ya planificada, el issue nuevo recibe `F1.2` en esa fase, cuyo estado permanece `Planned`.
2. Sin fase ordinaria abierta y con la fase 2 en el historial, el issue recibe `F3.1` en una fase 3 nueva, también `Planned`. El resumen de fases cerradas se conserva íntegro.
3. Al especificar la PoC existente `P0.1`, solo su celda `Status` pasa a `Specified`. Su ID y su enlace al TechSpec permanecen intactos.

Los tres escenarios conservan la fase 0 como única activa. La lectura final confirmó que las reglas corregidas de D1–D4 siguen presentes en las tres skills. `git diff --check` devolvió 0 tras el retest.

## Límites

Las skills son instrucciones. El oráculo de Python aplicó ejemplos al Markdown e inspeccionó sus reglas explícitas. Las comprobaciones de Git sí se ejecutaron sobre repositorios desechables. La ejecución con Claude Code quedó sin verificar tras el límite de uso comunicado. Codex CLI 0.175.0 pudo iniciar una sesión de solo lectura, pero denegó su lectura del repositorio de pruebas por la política de aprobación no interactiva. La revisión automática impidió enviar los textos completos a otro proceso, por lo que se conservó la verificación local. Queda pendiente el cierre real de un issue en una instancia de pruebas.
