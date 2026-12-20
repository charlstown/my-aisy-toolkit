---
aisy_plan: 1
id: 20261219-limpieza-de-copias-locales
title: 'f06-Limpieza de copias locales de planes retirados'
requirements: specs/20261219-limpieza-de-copias-locales/requirements.md
issue: 109
roadmap: F3.9
branch: 20261219-limpieza-de-copias-locales
depends_on: []
---

# Plan · f06-Limpieza de copias locales de planes retirados

Spec alignment: required
Batch review: required

### Decisiones de cobertura

| Requisitos o resultados | Evidencia actual | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001 a FR-003 y SC-001. Descubrir, acreditar y retirar residuos tras la integración | `ai-toolkit/skills/clean-feature/SKILL.md`, pasos 0 y 4, exige un plan elegible en el árbol integrado y prepara un checkout de mantenimiento. Las PR #102 y #108 acreditan retiradas versionadas. | Manual en T02 | El flujo actual se detiene aunque queden residuos locales. Comprobar la incorporación de una copia a la propuesta tras verificar identidad, ruta y contenido, incluso si ya faltan planes elegibles. |
| FR-003 a FR-006 y SC-002. Preservar el trabajo local y dar cuenta de cada resultado | `.github/scripts/verify-execution-record.ps1` comprueba que la excepción del registro no oculte otros archivos ignorados y que el registro desaparezca al retirar su worktree. El paso 6.8 de la skill ya revalida el inventario antes de retirar un worktree. | Reutilizar el control vigente en CI. Manual en T02 para la copia principal. | El control de worktrees no acredita la aprobación por archivo ni la revalidación de una copia residual. Comprobar también el resumen con el commit histórico y la integridad del índice y de los worktrees ajenos. |
| FR-006 y SC-003. Releer el plan en Aisy Tasker | El issue #109 documenta residuos tras las retiradas. La cobertura inspeccionada carece de una nueva lectura de Tasker después de retirar esos residuos. | Manual en T02 | Distinguir la desaparición de la última copia de la permanencia del plan por otra copia efectiva. |
| Review del lote 1 · T01 a T03 | Propuesta de limpieza y evidencias de la retirada y la relectura. | Review nativo de 4e | Contrastar la seguridad de la retirada y la alineación con las evidencias. |

### Alcance de validación

- T02 reutiliza el montaje de pruebas de retirada en un repositorio desechable y ejercita la skill real. Preparar en su remoto de prueba la historia de un plan completado y el commit integrado que lo retira. Usar la revisión candidata. Inspeccionar la propuesta en el checkout principal y conservar un ejemplo de cada comportamiento. Incluir una copia ordinaria aprobada, descartes individuales aprobados, elementos sin aprobación, un archivo que cambie entre la propuesta y la ejecución y un plan cuya retirada siga sin integrarse. Cotejar con el inventario previo los archivos y planes conservados, los worktrees ajenos y el índice. Verificar que el caso exclusivamente local termina con el resumen que cita el commit histórico y sin una publicación propia. Repetir la acción pertinente solo cuando cambie el estado de integración o la fuente disponible para Tasker.
- En T02 usar la lectura real de Aisy Tasker en el entorno de prueba antes y después de la retirada. Registrar en `verification.md` la versión, las fuentes observadas y el resultado con y sin una copia efectiva alternativa. Si Tasker está indisponible, documentar la comprobación pendiente y dejar SC-003 por verificar.
- Se mantiene el flujo `Verify` de `.github/workflows/verify.yml` al abrir la PR. Su comprobación del registro usa `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1`. Reutilizarla como control de regresión de worktrees. Ejecutarla localmente si se toca el contrato de sus guardas o si la verificación manual detecta una regresión allí. Los escenarios nuevos se comprueban en el flujo real de la skill y su lector. No hace falta ampliar la suite de fixtures del registro.
- La referencia de integración que usa la prueba es la del repositorio desechable. El plan puede completarse antes de abrir su PR. La validación no requiere el merge de otras features ni cambios en Tasker.
- Review · Lote 1 · Contrastar las autorizaciones, la revalidación por archivo, los límites de la retirada y ambas lecturas en Tasker con la evidencia de T01 a T03. Verificar la consistencia de las instrucciones y de las especificaciones afectadas.

## Lote 1 · Retirada local verificada y evidencia

- [x] T01 · @code-developer · Incorporar copias residuales a la limpieza: Adaptar los pasos 0, 4 y 6–8 de `aisy-clean-feature` para inventariar copias en el checkout principal y cotejarlas con el historial integrado. Incluir coincidencias verificadas tras las conversiones de Git, presentar discrepancias por separado y exigirles aprobación explícita por archivo. Revalidar ruta, pertenencia, contenido e integración antes de retirar. Preservar datos ajenos y resumir el resultado con el commit existente.
  - Check: La ruta exclusivamente local alcanza la propuesta con cero planes elegibles. Cada retirada queda limitada a archivos verificados de una retirada integrada y aprobados. Se conservan las guardas del flujo versionado y el caso exclusivamente local termina con su resumen.
  - Evidence: `git diff --check -- ai-toolkit/skills/clean-feature/SKILL.md` salió 0. `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` validó 15 skills. `python -` verificó YAML, catálogo, 13 controles locales y 5 bloques versionados intactos.
- [x] T02 · @tester · Validar la limpieza y la relectura de Tasker: Ejecutar los escenarios del alcance de validación con repositorios de prueba y la skill candidata. Usar las decisiones expresas del operador para los archivos descartados. Comparar el resultado con el inventario aprobado y documentar el historial, el resumen, la conservación y ambas relecturas en `verification.md`.
  - Check: La evidencia distingue los archivos retirados, retenidos y cambiados tras la aprobación. Identifica el commit de retirada, confirma la conservación del índice y de los worktrees ajenos y acredita qué fuente usa Tasker tras la limpieza.
  - Evidence: [Ensayo de limpieza y relectura de Tasker](verification.md#t02)
- [x] T03 · @code-developer · Alinear las especificaciones de entrega: En la rama de la feature y antes de publicar, contrastar el cambio y su verificación con `specs/product-spec.md`, `specs/tech-spec.md`, el ítem F3.9 de `specs/roadmap.md` y cualquier otra especificación afectada. Actualizar las que lo requieran. Documentar las que ya estén alineadas y registrar cualquier vínculo de roadmap ausente.
  - Check: La evidencia identifica las secciones contrastadas, las actualizaciones y las secciones ya alineadas. Identifica F3.9 o acredita la ausencia del vínculo si corresponde.
  - Evidence: [T03 · Alineación de las especificaciones y F3.9](verification.md#t03)
