---
aisy_plan: 1
id: 20261217-ejecucion-sin-git-o-worktrees
title: 'Ejecutar planes sin Git o sin un worktree adicional'
requirements: specs/20261217-ejecucion-sin-git-o-worktrees/requirements.md
issue: 81
roadmap: F3.3
branch: 20261217-ejecucion-sin-git-o-worktrees
depends_on: []
---
# Plan · Ejecutar planes sin Git o sin un worktree adicional

## Cobertura y alcance

| Grupo | Evidencia actual | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001, FR-002, SC-001 | `ai-toolkit/skills/implement-feature/SKILL.md` 0a detiene la ejecución ante cualquier fallo de worktrees. | Manual | Distinguir entorno local, instalación ausente y consulta fallida. Observar aviso y orden de despacho. |
| FR-003, FR-006 | Los pasos 1 y 4 usan commits para acreditar dependencias y revisiones. Falta cobertura interactiva identificada. | Manual | Contrastar evidencias locales al reanudar y detectar dictámenes caducados antes de avanzar. |
| FR-004, SC-002 y SC-003 | Los pasos 2 y 5c preparan y retiran worktrees aislados. No se encontró una prueba de la copia actual. | Manual | Comprobar la rama y preservar archivos, índice y carpeta ante cambios de entorno. |
| FR-005 | `tools/unattended/test_aisy_unattended.py`, `InvalidInvocationTests.test_plan_in_main_checkout_or_outside_git_is_rejected`, exige el rechazo de ambas ubicaciones. | Reuse | Conservar el límite del ejecutor desatendido. |
| Contrato compartido | La skill y los ADR-013 a ADR-016 documentan el aislamiento y las evidencias. | Review | El juez nativo del lote cotejará las excepciones con las instrucciones de cada modo, los avisos y la entrega. |

Ejercitar la skill modificada en un entorno desechable con un agente real. Usar un plan v1 de dos tareas que generen archivos distinguibles, un lote revisable y un segundo plan dependiente. Observar los despachos, el contenido y el historial. Las pruebas del ejecutor Python cubren su propia interfaz. Las decisiones interactivas pertenecen a la skill compartida y se comprueban directamente, sin congelar su redacción en pruebas.

Mantener los controles de `.github/workflows/verify.yml` para observabilidad, matriz de instalación y prefijos. Si cambia el ejecutor desatendido, sustituir el selector de T05 por `python -m unittest discover -s tools/unattended -p test_aisy_unattended.py` para cubrir el contrato común. Repetir comprobaciones solo ante fallos, cambios relevantes o controles obligatorios.

Batch review: required

## Lote 1 · Ejecución interactiva según el entorno

- [x] T01 · @code-developer · Seleccionar el entorno antes de descubrir planes: En ai-toolkit/skills/implement-feature/SKILL.md, adaptar el inicio, los pasos 0 a 3 y las notas finales. Mantener el requisito desatendido. Distinguir repositorio, carpeta local y error. Si falta Git, inspeccionar directorio y ancestros, incluidos archivos .git. Detenerse ante indicios sin verificar o permisos insuficientes. Reservar la preparación de worktrees al modo aislado y limitar las otras rutas a un plan a la vez.
  - Check: El aviso local precede al despacho y explica la pérdida de observabilidad y paralelismo. Un fallo de worktree conserva el diagnóstico y detiene la ruta aislada.
  - Evidence: python - verificó el formato y la detección en carpeta temporal fuera de repositorio, sin Git y con archivo .git ancestral. Aviso y secuencia revisados estáticamente.
- [x] T02 · @code-developer · Acreditar resultados locales y revisiones sin Git: Adaptar los pasos 1 y 4 a 6 para que un escritor registre estados en plan.md y cambios, evidencias y revisiones en progress.md. Conservar una referencia verificable del contenido inicial del lote y vincular cada dictamen al contenido revisado. Al reanudar, contrastar registros y archivos antes de despachar. Conservar discrepancias para revisión. Aplicar FR-006 al cierre y a las dependencias locales por ID.
  - Check: Se informa del resultado y sus evidencias sin rama, commits ni PR. Un plan vacío, bloqueado, con descartes injustificados o sin aprobación vigente no acredita una dependencia. Los IDs ausentes, ambiguos y cíclicos impiden avanzar.
  - Evidence: python - verificó YAML, bloques Markdown equilibrados, pasos 0–6 únicos y ausencia de conflictos en SKILL.md. Validación interactiva en T05.
- [blocked] T03 · @code-developer · Preparar y conservar la copia actual con Git: En la misma skill, ante petición expresa, avisar de la pérdida de aislamiento y verificar copia, índice, base y disponibilidad de la rama antes de cambiarla o crearla. Admitir solo artefactos de importación o recuperación verificados, evitando copiar la carpeta sobre sí misma. Verificar la rama antes del despacho. Conservar registro validado, revisión y entrega por PR. Excluir esa carpeta de la retirada de worktrees.
  - Check: Con la rama declarada activa se reutiliza la copia. Los cambios ajenos, una rama ocupada o una base incierta detienen la preparación sin modificar el trabajo previo.
  - Reason: La rama existente sin carpeta del plan pierde el plan registrado al cambiar de rama. Extender la restauración desde la instantánea a ese caso y comprobar en T06 conservación, padre correcto y cero worktrees adicionales.
- [x] T04 · @code-developer · Alinear los contratos de ejecución y entrega: Actualizar Interfaces de specs/product-spec.md y Module Design, Error Handling, Dependencies y ADR-013 a ADR-016 de specs/tech-spec.md. Precisar las condiciones de entrada, el registro y la vigencia de evidencias, las dependencias y el cierre en cada entorno. Mantener la configuración de captura fuera de este cambio.
  - Check: La documentación permite deducir dónde se ejecuta un plan, qué acredita su finalización y qué ocurre si la comprobación del entorno falla.
  - Evidence: rg y Get-Content -Raw -Encoding utf8 confirmaron las secciones y los ADR-013 a ADR-016, UTF-8 y bloques Markdown equilibrados.
- [x] T05 · @tester · Verificar la ejecución local y el límite desatendido: Ejecutar python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_plan_in_main_checkout_or_outside_git_is_rejected. En una carpeta sin repositorio, observar el aviso y las dos tareas secuenciales. Reanudar tras la primera y comprobar el cierre y desbloqueo del dependiente. Alterar después un resultado y reanudar. Probar también sin Git en PATH con carpeta libre y con un ancestro .git.
  - Check: El ejecutor rechaza ambas ubicaciones. La ejecución local válida conserva el avance. Ante divergencia exige revisión y evita repetir trabajo o liberar dependientes. Sin Git disponible, solo continúa si puede descartar un repositorio.
  - Evidence: [Verificación local y desatendida](verification.md#t05)
- [x] T06 · @tester · Contrastar la copia actual con el aislamiento predeterminado: En un repositorio desechable solicitar la copia actual desde otra rama limpia. Observar el aviso, la preparación de rama y el resultado con git status y git worktree list antes y después. Repetir la entrada con cambios ajenos y con rama ocupada. Sin petición expresa comprobar el aislamiento y provocar por separado un fallo de creación del worktree.
  - Check: La opción expresa conserva la carpeta y registra el resultado en la rama prevista sin nuevo worktree. Los rechazos conservan rama, archivos e índice. El modo predeterminado usa un worktree y nunca deriva a la copia principal por error.
  - Evidence: [Cinco escenarios con Git y dos dictámenes PASS](verification.md#t06)
