# Verificación · observabilidad local por hooks (#65)

Plan → [plan.md](plan.md) · Diseño → [design.md](design.md)

## Lote 3 · Validación focalizada

**Resultado:** el runner pasa (18 de 18) en ejecución aislada. No se han encontrado defectos en `Observe.ps1` en lo comprobado. El runner tiene un defecto de aislamiento: falla si se ejecutan varias instancias a la vez.

**Entorno:** 2026-12-08, commit `cf65c50`, Windows 11, Windows PowerShell 5.1.26100.9818, Git 2.52.0.windows.1, política `CurrentUser = RemoteSigned`. `TEMP` y `TMP` redirigidos a una carpeta temporal de la sesión.

### Runner

| Ejecución | Comando | Resultado |
|---|---|---|
| Literal del plan | `powershell -NoProfile -File .github/scripts/verify-observability.ps1` | código 0, 18/18 |
| Variante de design.md §13 | la anterior con `-ExecutionPolicy Bypass` | código 0, 18/18 |
| 8 repeticiones en serie | literal del plan | 8 de 8 con 18/18 |
| 4 instancias en paralelo | literal del plan | **4 de 4 fallan** (ver el hallazgo) |

Salida de la ejecución literal del plan:

```
PASS: capture is off without a config and unless enabled is the boolean true
PASS: Claude Agent result: provided data is copied, omitted or invalid data is not filled in
PASS: a minimal event yields only the envelope and the IDs it brought
PASS: payload with BOM, empty and case-colliding keys and over 2 MB is still recorded
PASS: Claude skill is recorded only on the event that proves it
PASS: Codex model request: turn_id and native tokens, nothing derived
PASS: Codex tool event: no skill, outcome, duration or tokens
PASS: events outside the runtime list and unreadable input write nothing
PASS: basic level: no error object and no sensitive content or unsafe labels
PASS: diagnostic level: adds only the fixed error classification, never the message
PASS: diagnostic level: StopFailure keeps only listed codes; Codex failure keeps only the type
PASS: a truncated previous line is not glued to the next record
PASS: rotation closes the active file intact and then removes expired closed files
PASS: SessionStart removes expired closed files and keeps recent and foreign ones (default 7 days)
PASS: configured retentionDays replaces the default
PASS: a writer holding its mutex keeps its expired active file, and no second writer enters
PASS: overlapping writers of one session rotate without losing, duplicating or deleting records
PASS: an unwritable log destination ends silently with exit code 0
OK: 18 observability checks passed against ai-toolkit/observability/Observe.ps1.
```

### Sensibilidad del runner

Se introdujo un defecto cada vez en una copia temporal de `Observe.ps1`. El runner terminó con código 1 en los seis casos.

| Defecto introducido | Prueba que lo detecta |
|---|---|
| La limpieza ignora el mutex | archivo en uso |
| La limpieza ignora la antigüedad | rotación, retención (dos pruebas) y escritores solapados |
| `basic` incluye `error` | nivel `basic` |
| Se copia el mensaje de error | nivel `diagnostic` |
| Se escribe sin obtener el mutex | archivo en uso |
| Sin protección de línea truncada | línea truncada |

### Comprobación independiente en temporales

Un script aparte ejecutó el `Observe.ps1` real con los argumentos del hook (`-ExecutionPolicy RemoteSigned`) y datos sintéticos con el marcador `SENSITIVE` en campos sensibles. Ninguna invocación escribió en stdout o stderr ni terminó con código distinto de 0.

**JSONL legible.** La consulta estricta del plan (`Get-Content -Encoding UTF8` y `ConvertFrom-Json -ErrorAction Stop` por línea) leyó 12 registros de 12 eventos en cada nivel, repartidos en 2 archivos (una sesión por runtime). El marcador no apareció en ningún archivo.

**Campos y niveles.** Además de `schema_version`, `observed_at`, `runtime`, `level` y `event`:

| Runtime y evento | Campos | `error` en `diagnostic` (ausente en `basic`) |
|---|---|---|
| Claude `SessionStart` | `session_id` | |
| Claude `UserPromptSubmit`, `Stop` | `session_id`, `execution_id` | |
| Claude `PostToolUse` (`Read`) | `session_id`, `execution_id`, `tool`, `tool_call_id`, `outcome`, `duration_ms` | |
| Claude `PostToolUseFailure` | `session_id`, `execution_id`, `tool`, `tool_call_id`, `outcome` | `{"type":"tool_failure","interrupted":false}` |
| Claude `SubagentStart`, `SubagentStop` | `session_id`, `execution_id`, `agent_id`, `agent_type` | |
| Claude `StopFailure` | `session_id`, `execution_id`, `outcome` | `{"type":"stop_failure","code":"server_error"}` |
| Codex `SessionStart` | `session_id` | |
| Codex `UserPromptSubmit`, `Stop` | `session_id`, `execution_id` | |
| Codex `PostModelRequest` (fallido, sin tokens) | `session_id`, `execution_id`, `model`, `outcome` | `{"type":"model_request"}` |

Coincide con design.md §5 y §6 para estas entradas. Los campos de skill, subagente de `Agent` y tokens los cubre el runner.

**Limpieza.** Con `retentionDays: 0` y `rotationBytes: "x"` (inválidos):

- Se borraron un segmento cerrado y un `.current` de 8 días.
- Se conservaron un `.current` de 6 días y el de la sesión viva, que siguió recibiendo líneas sin rotar. Se aplicaron los valores por defecto.
- Al envejecer a 8 días el `.current` de la sesión viva, sin mutex tomado, la limpieza lo borró. Es lo que define design.md §7: una sesión inactiva durante todo el periodo de retención cuenta como cerrada. «Activo» significa con escrituras recientes o con el mutex tomado, no «sesión todavía abierta».

**Otros casos.** Dos eventos sin `session_id` produjeron 2 archivos y ningún `session_id`. Con `logs` convertido en una unión de directorios no se escribió nada a través de ella.

### Hallazgo: el runner no admite ejecuciones simultáneas

- **Defecto en:** `.github/scripts/verify-observability.ps1`. No en `Observe.ps1`.
- **Síntoma:** en paralelo fallan, según la instancia, entre una y tres de estas pruebas:

  ```
  FAIL: rotation closes the active file intact and then removes expired closed files -- rotation must trigger cleanup
  FAIL: SessionStart removes expired closed files and keeps recent and foreign ones (default 7 days) -- expired segment must be removed
  FAIL: configured retentionDays replaces the default -- 31-day file must be removed
  ```

- **Causa:** los archivos envejecidos usan claves fijas (`'a' * 64`, `'b' * 64`...). El mutex se llama `AIsyObservability-<clave>` y lo comparten los procesos de la misma sesión de Windows. Cuando una instancia lo tiene, la limpieza de otra omite el archivo, que es el comportamiento correcto del escritor. En producción la clave incluye el directorio de logs, así que dos repositorios no chocan así.
- **Reproducción:** lanzar cuatro instancias a la vez. De forma determinista: tomar desde otro proceso los mutex `AIsyObservability-` seguido de 64 `a` y de 64 `b`, y ejecutar el runner una vez (fallan 4 de 18, incluida la de escritores solapados).
- **Confirmación:** una copia temporal del runner con claves únicas por ejecución pasó 18/18 en 12 de 12 instancias (3 rondas de 4 en paralelo).
- **Acción recomendada (@test-developer):** hacer únicas por ejecución las claves de los archivos sintéticos. No está corregido.

### Interfaces de instalación

`git diff --name-status origin/main...HEAD` no incluye `setup-ai.md`, `catalog.yaml`, skills ni agentes. **Ninguna interfaz de instalación alterada**: no hay aportación para la comprobación conjunta de #68. `README.md` y `README-ES.md` añaden una sección propia y una línea en el árbol del proyecto.

### Limitaciones

- Todo se probó con datos sintéticos. No se ejecutó ninguna sesión de Claude Code ni de Codex: corresponde a la segunda tarea del Lote 3. El soporte de Codex sigue sin verificar.
- No se ejercitó `setup-observability.md` (alta, fusión de hooks, exclusiones de Git, desactivación y retirada).
- La rotación se probó con umbral reducido, no con 10 MB reales.
- No se probaron una directiva impuesta por GPO ni un script con marca de descarga.
- La espera del mutex es de 1 s y después se descarta el registro. No se observaron pérdidas en la prueba de 6 escritores, pero no se midió con más carga.

## Lote 3 · Validación de ambos runtimes en repositorios de prueba

**Resultado:** Claude Code 2.1.339 verificado en modo no interactivo (`claude -p`). Codex CLI 0.174.0 verificado en un cliente interactivo con proveedor local simulado y confianza nativa en un perfil temporal. Ambos clientes ejecutaron sus hooks reales y escribieron JSONL. La prueba de Codex cubre el adaptador y los eventos observados. Una sesión con proveedor autenticado y los eventos de subagente de Codex quedan pendientes de validación.

**Entorno:** 2026-12-08, commit `cf65c50`, `claude` 2.1.339, `codex-cli` 0.174.0, Windows 11 10.0.26300, Windows PowerShell 5.1, Git 2.52.0.windows.1, política `CurrentUser = RemoteSigned`. SHA-256 de `Observe.ps1`: `8924263b…99cc`.

**Montaje:** dos repositorios `git init` temporales, uno por runtime, con una skill sintética `aisy.obs-test` (lee un archivo, intenta leer uno inexistente y responde `OBS-OK`) y configuración previa propia con hooks marcadores. En Claude: `.claude/settings.json` versionado (`PreToolUse`) y `.claude/settings.local.json` (`env`, `PostToolUse`, `UserPromptSubmit`). En Codex: `.codex/hooks.json` (`description`, `UserPromptSubmit`).

### Activación

Se siguieron los pasos de `setup-observability.md` con un script auxiliar que toma del propio documento la configuración, los eventos, los handlers y la prueba de humo. `Observe.ps1` se copió del árbol local, porque la URL de `main` no existe hasta el merge.

| Comprobación | Claude | Codex |
|---|---|---|
| Copia byte a byte del script | sí | sí |
| `git check-ignore -q` de configuración, registro y archivo de hooks | código 0 en los tres | código 0 en los tres |
| Regla que aplica según `git check-ignore -v` | `.git/info/exclude` | `.git/info/exclude` |
| Entradas previas intactas y en primer lugar | sí | sí |
| Segunda ejecución del alta | mismos bytes | mismos bytes |
| Prueba de humo (bloque literal del documento) | `exit=0 stdout=0 records=1 runtime=claude` | `exit=0 stdout=0 records=1 runtime=codex` |

`git status --porcelain` quedó vacío tras el alta. Con un registro real presente tampoco aparecieron `.aisy/` ni `.claude/`. Este equipo ya ignora `.claude/settings.local.json` con una regla global de Git; la regla de `info/exclude` prevalece en la salida de `-v`.

La prueba de humo de Codex solo demuestra que el comando registrado funciona a través de `cmd.exe` con un evento sintético. **No es evidencia de que Codex dispare el hook.**

### Claude Code

Invocación: `claude -p … --model haiku --setting-sources project,local --permission-prompts none --max-budget-usd 0.5 --no-session-persistence --output-format stream-json --verbose --include-hook-events`. No se usó ningún flag que salte permisos. **`-p` omite el diálogo de confianza del workspace**, así que ese diálogo no está probado.

Las seis sesiones terminaron con `OBS-OK`, código 0 y sin denegaciones.

| Sesión | Estado de la captura | Registros |
|---|---|---|
| 0 · línea base | sin dar de alta | no existe `.aisy/` |
| 1 · `/aisy.obs-test` | activada, `basic` | 5 |
| 2 · herramienta `Skill` y un subagente | activada, `basic` | 7 |
| 3 · `/aisy.obs-test` | activada, `diagnostic` | 5 |
| 4 · `/aisy.obs-test`, `logs` no escribible | activada | 0 |
| 5 · `/aisy.obs-test` | `enabled: false`, hooks registrados | 0 |

**Configuración previa.** Los tres hooks marcadores se siguieron ejecutando en las sesiones con el toolkit dado de alta.

**Consulta local.** La consulta estricta (`Get-Content -Encoding UTF8` y `ConvertFrom-Json -ErrorAction Stop` por línea) leyó todas las líneas sin errores. Cada sesión produjo un archivo, un `session_id` y un `execution_id`. Salida resumida, sin IDs; todos los registros llevan además `schema_version`, `observed_at`, `runtime`, `level` y `session_id`, y todos salvo `SessionStart`, `execution_id`:

```
sesión 1 (basic)
  SessionStart
  UserPromptSubmit
  UserPromptExpansion   skill=aisy.obs-test
  PostToolUse           tool=Read tool_call_id outcome=completed duration_ms=7
  PostToolUseFailure    tool=Read tool_call_id outcome=failed duration_ms=1
sesión 2 (basic)
  SessionStart
  UserPromptSubmit
  PostToolUse           tool=Skill tool_call_id skill=aisy.obs-test outcome=completed duration_ms=2
  SubagentStart         agent_id agent_type=general-purpose
  PostToolUse           tool=Read tool_call_id agent_id agent_type outcome=completed duration_ms=4
  SubagentStop          agent_id agent_type=general-purpose
  PostToolUse           tool=Agent tool_call_id agent_id model=claude-haiku-5-5 outcome=completed duration_ms=3461
                        tokens={input_tokens:2, output_tokens:251, cache_creation_input_tokens:2809, cache_read_input_tokens:19772}
sesión 3 (diagnostic)
  los cinco eventos de la sesión 1; PostToolUseFailure añade error={type:tool_failure, interrupted:false}
```

| Dato | Observado |
|---|---|
| Sesión y ejecución | sí |
| Skill | sí, solo en su registro (por barra y por la herramienta `Skill`) |
| Herramienta, ID de llamada, duración y resultado | sí |
| Subagente | sí, incluido `agent_id` en una herramienta ejecutada **dentro** del subagente |
| Modelo y tokens | solo en el `PostToolUse` de `Agent`; ausentes en la sesión principal |
| Coste | ausente |
| `Stop` | no llegó: el runtime lo marcó `cancelled` en las cinco sesiones con hooks del toolkit, como describe design.md §9 |

**Privacidad.** Se pusieron centinelas en el prompt y en el archivo leído. En los registros de las sesiones 1 a 3 no aparecen los centinelas, los nombres de los archivos leídos, la ruta del repositorio, la respuesta ni el texto del error.

**Destino no escribible.** Se denegó la escritura en `logs` con `icacls` y se confirmó con un intento directo (`UnauthorizedAccessException`). La sesión 4 terminó con `OBS-OK`, código 0, sin salida de error y sin archivos. Los hooks que completaron lo hicieron con código 0 y sin stdout ni stderr; `Stop` quedó `cancelled`, como en las demás sesiones.

**Retirada.** Tras la sección «Remove», `.claude/settings.local.json` quedó idéntico byte a byte al previo y se conservó `.aisy/observability/`.

### Codex CLI: primer intento sin confianza

`codex exec --ephemeral -s read-only --json '$aisy.obs-test'`, sin `--trust` ni `--dangerously-bypass-hook-trust`, en el repositorio ya dado de alta:

- La skill se ejecutó y terminó con `OBS-OK`, código 0.
- Aviso: `Untrusted project-local configuration is disabled.`
- No se disparó el hook marcador previo ni ninguno del toolkit: 0 registros.
- `~/.codex/config.toml` y `~/.codex/hooks.json` conservan el mismo hash.


En este intento, la falta de confianza impidió verificar FR-001, FR-002 y SC-001 para Codex. La prueba siguiente conserva los dos controles de confianza y los ejerce con el estado local aislado.

### Codex CLI: prueba interactiva con perfil temporal

**Entorno:** 2026-12-08, Windows 11 `10.0.26300`, Codex CLI `0.174.0`, revisión `9bf25a8`. `CODEX_HOME` temporal, pseudoterminal de Windows y `codex --no-daemon` con el sandbox de solo lectura y su modo de Windows sin privilegios de administrador. El proveedor Responses de prueba daba respuestas programadas en loopback con una clave ficticia. El cliente real expandió la skill `$obs-test`, ejecutó dos llamadas `exec_command` para leer un archivo sintético y otro inexistente, y mostró `OBS-OK`. El historial temporal del runtime registró la lectura correcta y `ItemNotFoundException` para el archivo inexistente. Los eventos nacieron del cliente y sus hooks, con datos de respuesta del proveedor simulado.

**Montaje y confianza:** se inicializó un repositorio Git temporal con una skill de prueba y un hook previo síncrono de `UserPromptSubmit` que escribe un marcador. Primero se aceptó la confianza del proyecto temporal y se revisó el comando del hook previo en la TUI. Luego se aplicaron los pasos 6 a 9 de `setup-observability.md` copiando `Observe.ps1` desde el worktree candidato, con SHA-256 `8924263bd90d8cc82dcd0605b36f5ae43ae1efe7ea07e027a701cc2a04ab99cc`. El alta conservó el comando previo en su primera posición y fue idempotente. Codex encontró siete hooks nuevos. Tras verificar los siete comandos locales y el hash de su script, se aceptaron mediante la pantalla de revisión. La interfaz mostró `Trusted`, modo `Async` y límite de 30 s para el hook de `PostToolUse`. Codex guardó el estado del proyecto y los ocho hashes en el perfil temporal. La sesión de prueba se abrió después de confiar los hooks. La configuración y la autenticación de la cuenta del usuario quedaron fuera del montaje. Se retiró el archivo de confianza del perfil temporal al terminar. [Configuración local y CODEX_HOME](https://learn.chatgpt.com/docs/config-file/config-advanced). [Revisión de hooks nativa](https://learn.chatgpt.com/docs/hooks).

| Estado de la captura | Resultado del cliente | Nuevos JSONL | Hook previo |
|---|---|---:|---|
| Antes del alta, con el hook previo confiado | `OBS-OK` | 0, sin directorio de registros | Ejecutado |
| `enabled: true`, con los siete hooks confiados | `OBS-OK` | 8 | Ejecutado |
| `enabled: true`, con escritura denegada en `logs` | `OBS-OK` | 0 | Ejecutado |
| `enabled: false`, con los hooks registrados | `OBS-OK` | 0 | Ejecutado |

Se aplicó la denegación de escritura en el directorio temporal con `icacls`. Un intento directo con `[IO.File]::WriteAllText` produjo `UnauthorizedAccessException`. Se retiró la ACL de prueba al terminar. En las dos últimas ejecuciones el SHA-256 del archivo existente y el total de ocho líneas se mantuvieron. `git check-ignore -v` confirmó la regla de `.git/info/exclude` para la configuración, el archivo JSONL real y `.codex/hooks.json`. `git status --porcelain` quedó vacío.

La consulta `Get-Content -Encoding UTF8` y `ConvertFrom-Json -ErrorAction Stop` por línea leyó ocho registros de esquema 1 en un archivo. Apareció un identificador de sesión y un identificador de ejecución común a los eventos del turno. Salida resumida, sin imprimir los valores de los identificadores:

| Evento | Registros | Campos adicionales al esquema común |
|---|---:|---|
| `SessionStart` | 1 | `session_id`, `model` |
| `UserPromptSubmit` | 1 | `session_id`, `execution_id`, `model` |
| `PostModelRequest` | 3 | `session_id`, `execution_id`, `model`, `outcome`, `tokens` |
| `PostToolUse` | 2 | `session_id`, `execution_id`, `tool`, `tool_call_id`, `model` |
| `Stop` | 1 | `session_id`, `execution_id`, `model` |

En los tres `PostModelRequest`, el resultado fue `completed`. Codex trasladó al hook los valores previstos para el proveedor de prueba (`input_tokens: 31`, `cached_input_tokens: 3`, `output_tokens: 7`, `reasoning_output_tokens: 2`, `total_tokens: 38`) y también emitió `cache_write_input_tokens: 0`. La copia en JSONL conservó esos valores nativos. No se incluyeron el nombre de la skill, los nombres o el contenido de los archivos de prueba, la respuesta `OBS-OK` ni la ruta del repositorio. Duración, coste y resultado o error de herramienta no aparecieron en los registros. `Stop` se observó en una sesión que dejó finalizar el turno antes de `/quit`.

**Alcance de la comprobación:** la ejecución nativa y la captura local observadas aportan evidencia para FR-001, FR-002 y SC-001. Quedan fuera el proveedor autenticado, los eventos de subagente de Codex, la recarga de configuración y el cierre abrupto. El valor de `Stop` no permite estimar la duración ni cuántas veces llega al cerrar. La expansión de la skill sintética de nombre sin punto acredita el recorrido del cliente de prueba. El registro no atribuye eventos a skills en Codex.

**Documentación a alinear con esta evidencia:** los README raíz (`README.md:137` y `README-ES.md:133`), la nota de soporte, el paso de confianza, la matriz y las limitaciones de `ai-toolkit/observability/README.md` (8, 30, 127–149), y las notas de `ai-toolkit/observability/setup-observability.md` (11, 45, 144, 217) aún dicen que Codex carece de verificación. `Observe.ps1:10` repite esa afirmación. `design.md` D8, §3 y §10 deben reflejar la ejecución interactiva aislada y conservar los límites de la prueba.

### Límites de esta prueba

- Solo `claude -p`. Sin probar: diálogo de confianza, sesión interactiva, recarga de hooks a mitad de sesión, `Stop` al salir y `StopFailure` real.
- El alta la ejecutó el agente de pruebas con respuestas fijadas de antemano; no se probaron las preguntas del documento, la descarga desde la URL, la acción «Disable» como flujo de agente (solo su efecto, `enabled: false`) ni la retirada en Codex.
- La idempotencia comprobada es la de esta aplicación de las reglas del documento; otro agente podría editar el JSON de otra forma.

### Documentación desactualizada (para @code-developer)

`ai-toolkit/observability/README.md` dice que el adaptador de Claude Code «solo se ha ejecutado con eventos sintéticos» y que los hooks dentro de un subagente están sin verificar. Con la evidencia anterior, ambos puntos están verificados en `claude -p`; las sesiones interactivas siguen sin verificar. No se ha modificado.
