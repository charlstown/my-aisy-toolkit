# Verificación

## T03

Se usaron repositorios Git desechables en Windows, con la skill compartida de `389b54f8af311adbcff857e99401b6b24d31a4c1`. Blob de Git `17ce201d4f01517447f6334b6fb7af0275ef7b69`. SHA-256 de las copias instaladas en `.agents/skills/aisy-plan-feature/SKILL.md` y `.claude/skills/aisy-plan-feature/SKILL.md` en los repositorios respectivos `f78f5ba98234d3f3243b6905e31402efb26d84f0080a9417a1c5d2896d77a158`.

### Codex CLI 0.178.0

- **Una carpeta sin plan.** Se ejecutó `codex exec --trust --ephemeral --sandbox workspace-write --json` con `$aisy-plan-feature. Planifica la funcionalidad pendiente.`, sin ruta. El cliente anunció «La única funcionalidad sin plan es Notas cinco» con el enlace a `specs/20261217-cinco/requirements.md`. El registro muestra cero preguntas de selección o confirmación. De un estado Git limpio se pasó a una sola entrada en `git status --porcelain=v1 -uall`, `?? specs/20261217-cinco/plan.md`. Se conservaron los hashes de los tres planes pendientes y del plan completado. Codex releyó el plan creado y cerró en español con el enlace, un lote y cuatro tareas, el criterio de cobertura y una sola recomendación de `$aisy-implement-feature` para ejecutar el plan, alinear las especificaciones y abrir la PR. No apareció menú A/B, sugerencia de aclaración ni llamada de implementación. El proceso terminó con código 0. La delegación interna del planificador dio un error de almacenamiento de sesión («no rollout found») con `--ephemeral`. El cliente continuó en el turno principal y terminó la planificación.
- **Cinco carpetas planificadas.** Se repitió el comando con `$aisy-plan-feature` y «Planifica las funcionalidades.» en la línea siguiente, sin ruta. Codex explicó que las cinco tenían plan, indicó que uno, dos, tres y cinco eran regenerables y dio el ejemplo `$aisy-plan-feature specs/20261217-uno/requirements.md`. Señaló que cuatro estaba protegida por la tarea completada e indicó `$aisy-clarify` para esa carpeta al detenerse. El proceso terminó con código 0, sin pregunta ni cierre de éxito. Las llamadas registradas fueron de lectura. El estado Git, HEAD y los cinco hashes coincidieron antes y después. Las fechas de última escritura de los cinco planes precedían a la segunda ejecución.

| Plan en `specs/20261217-*/plan.md` | SHA-256 después del primer turno y sin variación en el segundo |
|---|---|
| uno | `57184c28be45e7e1371a9d0981f66545719d61c2e11025fbfe3b7d6698ac787a` |
| dos | `b2b282fd06c89dba9ab31730cfb0d6053c0a2ec0e7ff745cc88ccd9b61ef710d` |
| tres | `1b4d516c00d93bcffa8cce37aa85d9e81944be6ca25ffe0d7d8daebc987f9b0c` |
| cuatro | `da39b65c7ac5b80c0ef4844b584fe69111da0ac513eeb7d6491ba698aa664d79` |
| cinco | `359bffd9d9ac13ebb4cf1613391f6e137efd57a7392ba77b682044312c6504a0` |

### Claude Code 2.1.348

Se abrió una sesión interactiva con `claude --permission-mode acceptEdits --ax-screen-reader --setting-sources project --strict-mcp-config --mcp-config <json-sin-servidores>` y se aceptó la confianza del repositorio desechable. El caso preparado tenía dos carpetas sin plan, `tres` y `cuatro`, una regenerable, `uno`, y una protegida por progreso, `dos`. Se introdujo `/aisy-plan-feature` sin ruta. Antes de cualquier pregunta, Sonnet 5.5 respondió «You've hit your monthly spend limit · your weekly limit resets Dec 20, 5pm (Europe/Madrid)». Se repitió la invocación con Haiku 5.5 y devolvió el mismo aviso. Se restableció Sonnet 5.5 y se cerró la sesión sin cambiar el límite de gasto ni la cuenta.

El registro de la sesión contiene ambos avisos y cero llamadas a `AskUserQuestion`. `git status --porcelain=v1 -uall` quedó vacío antes y después, con los mismos SHA-256 en los planes existentes. Para `uno`, `57184c28be45e7e1371a9d0981f66545719d61c2e11025fbfe3b7d6698ac787a`. Para `dos`, `88b347ff983a672b5b557876eaa7374b9b7f321602a9348d84adadcb7c427cd3`.

Queda pendiente repetir el caso en Claude Code con cuota disponible. Observar el orden y las etiquetas de las cuatro rutas en la pregunta nativa, responder en español que se planifiquen juntas `tres` y `cuatro` y comprobar que el resumen de ambos planes termina con una sola recomendación de `/aisy-implement-feature`, sin menú ni ejecución automática. El bloqueo observado es del acceso del cliente al modelo.

Los registros locales de Codex están en `%TEMP%/aisy-t03-codex-run.jsonl` y `%TEMP%/aisy-t03-codex-all.jsonl`. El ID de sesión de Claude Code es `30581604-81e6-4551-995f-65b9d300c379`.
