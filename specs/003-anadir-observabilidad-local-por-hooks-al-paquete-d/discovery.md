# Descubrimiento · capacidades de hooks por runtime (#65)

Plan → [plan.md](plan.md) · Requisitos → [requirements.md](requirements.md) · Tarea: Lote 1, «Inventariar capacidades por runtime».

Esta nota recoge evidencia; no fija diseño, rutas ni versión mínima. Las decisiones quedan para la tarea «Fijar diseño y rutas de entrega».

## Entorno y método

| Dato | Valor |
|---|---|
| `Get-Date -Format yyyy-MM-dd` | `2026-12-08` |
| `claude --version` | `2.1.339 (Claude Code)` |
| `codex --version` | `codex-cli 0.174.0` |
| Sistema | Windows 11 Home 10.0.26300 · Windows PowerShell 5.1.26100 (sin `pwsh`) · Git 2.52.0.windows.1 |
| Política de ejecución | `CurrentUser = RemoteSigned`, resto `Undefined` |

**Repositorios de prueba.** Dos repos `git init` temporales, fuera del worktree, uno por runtime. Cada uno contiene una skill sintética `aisy.obs-test`, con el mismo prefijo que instala `setup-ai.md` (`.claude/skills/aisy.<name>/` y `.agents/skills/aisy.<name>/`), y un fichero de datos sintético. La skill lee el fichero, intenta leer uno inexistente y responde `OBS-OK`.

**Sonda.** Un script de Windows PowerShell 5.1 registrado en todos los eventos. Lee stdin como bytes UTF-8 y escribe un archivo por invocación, sin contención entre procesos. Solo guarda:

- el nombre del evento;
- los nombres y tipos JSON de los campos;
- los valores de una lista blanca de IDs, enums y números;
- la longitud del texto libre.

No copia prompts, respuestas, `tool_input`/`tool_response`, rutas ni errores en texto libre. Una entrada sintética con un secreto de prueba dio 0 coincidencias en la salida.

**Claude Code.** Se hicieron cinco sesiones `claude -p` con:

- `--model haiku`;
- `--setting-sources project,local`, que aísla los hooks y plugins de ámbito usuario del equipo;
- `--permission-prompts none`, que deniega lo que pediría aprobación;
- `--max-budget-usd 0.5`;
- `--no-session-persistence`, salvo la corrida 3;
- `--output-format stream-json --verbose --include-hook-events` y `--debug-file`.

No se usaron `--dangerously-skip-permissions`, `bypassPermissions` ni equivalentes. El coste reportado por el runtime fue menor de 0,02 USD en total.

Nota: `-p` omite por diseño el diálogo de confianza del workspace, según su ayuda y la [guía de hooks](https://code.claude.com/docs/en/hooks#workspace-trust). Es el único modo no interactivo y los hooks probados eran propios del repo temporal. La confianza interactiva queda sin verificar.

| Corrida | Invocación | Propósito |
|---|---|---|
| 1 | `/aisy.obs-test` desde Git Bash | Descartada como prueba de skill: MSYS convirtió `/aisy.obs-test` en una ruta. Sirvió para observar herramientas denegadas. |
| 2 | `/aisy.obs-test` con `MSYS_NO_PATHCONV=1` | Skill por comando de barra, éxito y fallo de herramienta. |
| 3 | Prompt que pide usar la herramienta `Skill` y lanzar un subagente | Skill invocada por el modelo, subagente y transcripción persistida (solo nombres de claves). |
| 4 | Como la 2, con un `Stop` síncrono añadido | Comportamiento de `Stop` síncrono frente a asíncrono al cerrar. |
| 5 | Como la 2, con un hook en `.claude/settings.json` además de `settings.local.json` | Fusión de hooks de proyecto y locales. |

**Codex.** `codex exec --ephemeral -s read-only --json '$aisy.obs-test'` sin `--trust` ni `--dangerously-bypass-hook-trust`. Para comprobar efectos secundarios se tomaron hashes de `~/.codex/config.toml` y `~/.codex/hooks.json` antes y después; no cambiaron.

Como apoyo, se leyeron los esquemas JSON generados de entrada de hooks y el código de `openai/codex` en el tag `rust-v0.174.0` (commit `1aa9d8b4`), que corresponde a la versión instalada:

- `codex-rs/hooks/schema/generated/*.command.input.schema.json`;
- `codex-rs/hooks/src/engine/{command_runner,discovery,dispatcher}.rs`;
- `codex-rs/core/src/skills.rs`.

**Leyenda.**

| Marca | Significado |
|---|---|
| **V** | Verificado en ejecución en este equipo. |
| **F** | Verificado en el código fuente o esquema de la versión instalada, sin ejecutar. |
| **D** | Solo documentación oficial ([Claude Code](https://code.claude.com/docs/en/hooks) · [Codex](https://learn.chatgpt.com/docs/hooks)). |
| **A** | Ausente: el campo no aparece en el payload observado ni en el esquema. |
| **SV** | Sin verificar, con el motivo indicado. |

## 1. Carga, confianza y ejecución

| Capacidad | Claude Code 2.1.339 | Codex 0.174.0 |
|---|---|---|
| Hooks locales por repositorio | `.claude/settings.local.json` **V**. Se fusiona con `.claude/settings.json`: ambos `PreToolUse` se ejecutaron en la corrida 5 **V**. Claude solo añade el archivo a gitignore cuando lo guarda él mismo **D**, así que la exclusión de Git queda a cargo del toolkit. | `.codex/hooks.json` o `[hooks]` en `.codex/config.toml` del proyecto **D/F**. No hay variante local no versionada documentada; la exclusión de Git queda a cargo del toolkit. Los hooks de usuario y sistema se cargan también en proyectos no confiables **D**. |
| Confianza requerida | Sesión interactiva: retiene los hooks de todos los archivos de settings hasta aceptar el diálogo de confianza del workspace **D**. Con `-p`/SDK la carpeta se trata como confiable y los hooks corrieron sin paso previo **V**. No hay confianza por hook **D**. | Doble requisito. (1) Proyecto confiable **V**: el aviso fue «Untrusted project-local configuration is disabled. Run `codex exec --trust`…», y la confianza de un directorio padre no se extendió al repo hijo. (2) Confianza por hash de cada handler no gestionado, revisada con `/hooks` **D/F**. Se persiste en `~/.codex/config.toml` como `[hooks.state.'<archivo>:<evento>:<grupo>:<handler>'] trusted_hash`, comprobado leyendo solo las claves de la configuración local **V**. Cualquier cambio del comando invalida la confianza **D**. |
| Shell en Windows | Git Bash si existe; `"shell": "powershell"` opcional **D**. La forma exec `command` + `args` con `${CLAUDE_PROJECT_DIR}` funcionó con `powershell.exe` **V**. La variable `CLAUDE_PROJECT_DIR` está disponible en el hook **V**. | `%COMSPEC%` (`cmd.exe`) `/C "<command>"`, o el override `commandWindows` **F**. Directorio de trabajo: el `cwd` de la sesión **D**. No se identificó una variable con la raíz del proyecto (**SV**: no se ejecutaron hooks). |
| `cwd` del hook | Igual a la raíz del repo cuando la sesión arranca en ella **V**. | Igual al `cwd` de la sesión **D**. |
| Trabajo asíncrono | `"async": true` en hooks `command`. Se observó «moved to the background» en 10–20 ms en `SessionStart`, `UserPromptSubmit`, `UserPromptExpansion`, `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `SubagentStart`, `SubagentStop`, `Stop` y `SessionEnd` **V**. No se aplica `timeout` a los asíncronos **D**. | `async: true` por handler, con un máximo de 8 en paralelo por sesión **D**. `SessionEnd` se ejecuta siempre síncrono, aunque se declare `async` **F**. **SV** en ejecución. |
| Coste por invocación (PowerShell 5.1) | Unos 0,55 s de arranque más 0,33 s de cuerpo de la sonda (mediana; n = 35; máximo 0,38 s) **V**. En segundo plano no bloquea. | **SV** (no se ejecutaron hooks). |
| Cierre de sesión | `-p` cancela al terminar los asíncronos pendientes (`outcome: cancelled`) **V/D**. Ningún `Stop` asíncrono completó en las corridas 1–3; los procesos de 8 s (`Stop`) y 5 s (`SessionEnd`) nunca escribieron su fase final **V**. Un asíncrono que acaba antes del teardown puede escribir aunque se marque `cancelled`: en la corrida 3 ocurrió con `SubagentStop` y `PostToolUse:Agent` **V**. Es una carrera y no es fiable. Un `Stop` síncrono completó en 957 ms y retrasó el cierre del turno **V**. Un `SessionEnd` síncrono con `timeout: 10` completó **V**. El presupuesto por defecto de `SessionEnd` es 1,5 s **D**, ajustado para PowerShell 5.1 (**SV** con ese valor). En sesión interactiva, **SV**: no se puede manejar la TUI desde el agente. | Los asíncronos sin terminar se cancelan al cerrar la sesión y su salida se descarta **D**. `kill_on_drop(true)` en Windows **F**. `SessionEnd` tiene timeout de 1 s por defecto y máximo de 3 s **D/F**; no se dispara para subagentes **D**. **SV** en ejecución. |
| Herramienta denegada | Dispara `PreToolUse`, pero no `PostToolUse` ni `PostToolUseFailure` (corrida 1) **V**. | **SV**. |

## 2. Eventos y campos

### Claude Code (observados, **V**)

Campos comunes presentes en todos los eventos: `session_id`, `transcript_path`, `cwd` y `hook_event_name`.

| Evento | Campos adicionales observados | Notas |
|---|---|---|
| `SessionStart` | `source` (`startup`) | Sin `prompt_id`. `model` no apareció en ninguna de las cinco corridas, aunque la documentación lo prevé de forma opcional. |
| `UserPromptSubmit` | `prompt_id`, `permission_mode`, `prompt` (texto libre) | |
| `UserPromptExpansion` | `prompt_id`, `permission_mode`, `expansion_type` (`slash_command`), `command_name` (`aisy.obs-test`), `command_source` (`projectSettings`), `command_args`, `prompt` | Solo con invocación por barra. |
| `PreToolUse` | `prompt_id`, `permission_mode`, `effort.level`, `tool_name`, `tool_use_id`, `tool_input` | |
| `PostToolUse` | Los de `PreToolUse` más `tool_response` y `duration_ms` | Con `Skill`, `tool_input.skill` y `tool_response.{success, commandName}`. Con `Agent`, ver la sección 4. |
| `PostToolUseFailure` | Los de `PreToolUse` más `error` (texto libre de 147 caracteres que puede contener rutas), `is_interrupt` y `duration_ms` | |
| `PostToolBatch` | `prompt_id`, `permission_mode`, `effort`, `tool_calls` (array) | |
| `SubagentStart` | `prompt_id`, `agent_id`, `agent_type` | |
| `SubagentStop` | `prompt_id`, `agent_id`, `agent_type`, `agent_transcript_path`, `last_assistant_message`, `stop_hook_active`, `background_tasks`, `session_crons`, `permission_mode`, `effort` | |
| `Stop` | `prompt_id`, `permission_mode`, `effort`, `stop_hook_active`, `last_assistant_message`, `background_tasks`, `session_crons` | Solo se capturó con el hook síncrono (corrida 4). |
| `SessionEnd` | `prompt_id`, `reason` (`other` en `-p`) | |
| `StopFailure` | Según **D**: `error` (enum: `rate_limit`, `authentication_failed`, `server_error`, …), `error_details` y `last_assistant_message` | **SV**: no se provocó un error de API. |

Hay más eventos documentados que no se probaron (`PermissionDenied`, `Pre/PostModelSwitch`, `TaskCreated/Completed`, etc.).

### Codex (esquemas de la versión instalada, **F**; ninguno ejecutado)

Campos comunes: `session_id`, `transcript_path` (puede ser nulo), `cwd` y `hook_event_name`. `model` está en todos los eventos salvo `SessionEnd`.

| Evento | Campos adicionales |
|---|---|
| `SessionStart` | `model`, `permission_mode`, `source` (`startup`, `resume`, `clear`, `compact`, `fork`) |
| `UserPromptSubmit` | `turn_id`, `model`, `permission_mode`, `prompt`, `agent_id?`, `agent_type?` |
| `PreToolUse` | `turn_id`, `model`, `permission_mode`, `tool_name`, `tool_use_id`, `tool_input`, `agent_id?`, `agent_type?` |
| `PostToolUse` | Los de `PreToolUse` más `tool_response` (forma libre) |
| `PermissionRequest` | `turn_id`, `model`, `permission_mode`, `tool_name`, `tool_input`, `agent_id?`, `agent_type?`. No incluye `tool_use_id`. |
| `PreModelRequest` | `turn_id`, `model`, `request_id`, `attempt_number`, `kind` (`sampling`, `foreground_compaction`, `background_compaction`), `thread_id`, `agent_id?`, `agent_type?` |
| `PostModelRequest` | Los de `PreModelRequest` más `status` (`completed`, `failed`, `cancelled`), `error` (cadena o nulo), `response_id` (cadena o nulo) y `token_usage` (objeto o nulo) |
| `SubagentStart` | `turn_id`, `model`, `permission_mode`, `agent_id`, `agent_type` |
| `SubagentStop` | Los de `SubagentStart` más `agent_transcript_path`, `last_assistant_message` y `stop_hook_active` |
| `Stop` | `turn_id`, `model`, `permission_mode`, `stop_hook_active`, `last_assistant_message` (puede ser nulo) |
| `Pre/PostCompact` | `turn_id`, `model`, `trigger` (`manual`, `auto`), `agent_id?`, `agent_type?` |
| `Interrupt` | `turn_id`, `model`, `permission_mode` |
| `SessionEnd` | `reason` (siempre `other`). Sin `turn_id` ni `model`. |

## 3. Correlación e identidad

| Dimensión | Claude Code | Codex |
|---|---|---|
| Sesión | `session_id` en todos los eventos; un único valor por corrida **V**. | `session_id` en todos los eventos **F**. `thread_id` adicional en las peticiones al modelo **F**. |
| Ejecución | `prompt_id` (UUID del prompt de usuario) en todos los eventos posteriores a la primera entrada; un único valor por corrida **V**. Ausente en `SessionStart` **V**. No existe `turn_id` **A**. | `turn_id` en los eventos de turno **F**. Ausente en `SessionStart` y `SessionEnd` **F**. Las peticiones al modelo llevan además `request_id` y `attempt_number` **F**. |
| Skill | Dos vías excluyentes **V**: (a) barra → `UserPromptExpansion.command_name` con `command_source` y `expansion_type`, sin evento de la herramienta `Skill` (corrida 2); (b) modelo → `Pre/PostToolUse` con `tool_name: Skill`, `tool_input.skill` y `tool_response.commandName`, sin `UserPromptExpansion` (corrida 3). Las herramientas que ejecuta la skill no llevan ningún campo de skill **A**; solo comparten `prompt_id` con todo lo demás del mismo prompt. En la corrida 3 la skill, sus `Read` y un `Agent` ajeno a la skill tuvieron el mismo `prompt_id` **V**. Por tanto, atribuir eventos posteriores a la skill no es seguro con los datos del hook. | Ningún hook lleva un campo de skill **A/F**. El núcleo emite la invocación (explícita por `$nombre` o implícita al detectar la lectura de `SKILL.md` en un comando shell) solo hacia OTel, analítica y API de extensiones (`core/src/skills.rs`) **F**. En los hooks solo quedan señales textuales: `$aisy.<name>` dentro de `UserPromptSubmit.prompt` (texto libre) o un comando shell de `PreToolUse` que lea `.../skills/<name>/SKILL.md` (heurística equivalente a la detección implícita interna). Las dos están **SV** en ejecución, y el plan no acepta texto libre como vínculo. |
| Herramienta | `tool_name` y `tool_use_id` (`toolu_…`) en `Pre/PostToolUse` y `PostToolUseFailure` **V**. | `tool_name` y `tool_use_id` en `Pre/PostToolUse` **F**. |
| Subagente | `SubagentStart`/`SubagentStop` con `agent_id` y `agent_type` **V**. El `agent_id` coincide con `tool_response.agentId` del `PostToolUse` de `Agent` **V**. Los hooks que se disparan dentro de un subagente llevan `agent_id`/`agent_type` según **D**; queda **SV** porque el subagente de prueba no usó herramientas. | `SubagentStart`/`SubagentStop` con `agent_id`, `agent_type` y `turn_id` **F**. `agent_id?` y `agent_type?` en eventos de turno y de modelo **F**. |

## 4. Métricas

| Métrica | Claude Code | Codex |
|---|---|---|
| Duración | `duration_ms` en `PostToolUse` y `PostToolUseFailure` **V**: tiempo de ejecución de la herramienta, sin prompts de permiso **D**. `tool_response.totalDurationMs` en `PostToolUse` de `Agent` **V**. No hay duración de turno, skill ni sesión **A**; solo podría derivarse de marcas de tiempo propias. | Ningún campo de duración **A/F**; solo podría derivarse de marcas propias. |
| Resultado / error | `PostToolUseFailure.error` (texto libre) e `is_interrupt` **V**. `tool_response.success` de `Skill` y `tool_response.status` de `Agent` (`completed`) **V**. `StopFailure.error` es un enum y `error_details` es texto libre (**D**; **SV**). Una herramienta denegada no genera evento posterior **V**. | `PostModelRequest.status` (enum) y `error` (cadena o nulo) **F**. No hay evento de fallo de herramienta; `PostToolUse.tool_response` es de forma libre **F**. |
| Herramientas | `tool_name` y `tool_use_id`; `PostToolBatch.tool_calls` **V**. | `tool_name` y `tool_use_id` **F**. |
| Subagentes | Ver la sección 3. `tool_response.totalToolUseCount` de `Agent` **V**. | Ver la sección 3 **F**. |
| Tokens | Ningún hook de la sesión principal los expone **A**. Para subagentes, `PostToolUse` de `Agent` incluye `tool_response.usage` (`input_tokens`, `output_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens`, `cache_creation.*`, `server_tool_use.*`, …) y `totalTokens` **V**. Fuera del payload, la transcripción (`transcript_path`) tiene `message.usage` por mensaje del asistente **V**, pero es un formato interno no documentado. | `PostModelRequest.token_usage` por intento: `input_tokens`, `cached_input_tokens`, `cache_write_input_tokens?`, `output_tokens`, `reasoning_output_tokens`, `total_tokens`, o nulo **F**. **SV** en ejecución. |
| Modelo | `SessionStart.model` ausente en las cinco corridas **V**, aunque es opcional según **D**. `tool_response.resolvedModel` de `Agent` **V**. `Pre/PostModelSwitch.{from_model, to_model}` **D**. La transcripción tiene `message.model` **V**, con formato interno. | `model` en todos los eventos salvo `SessionEnd` **F**. |
| Coste | No aparece en ningún payload de hook **A**. Existe fuera de los hooks: la entrada `cost-state` de la transcripción (`totalCostUSD` y `modelUsage.<modelo>.costUSD`) **V**, con formato interno y sin verificar cuándo se escribe respecto a los hooks; y el mensaje `result` de `-p` (`total_cost_usd`) **V**, que no es un hook. | No aparece en payloads ni en la documentación **A/F**. |

## 5. Discrepancias con el borrador `ai-toolkit/observability/Observe.ps1`

No se modificó el borrador. Comparado con la evidencia anterior:

1. **Eventos de Codex.** Los seis que asume el borrador existen en 0.174.0 **D/F**: `SessionStart`, `PostToolUse`, `PostModelRequest`, `SubagentStart`, `SubagentStop` y `Stop`. Codex no tiene `PostToolUseFailure`, `StopFailure` ni `UserPromptExpansion`, y el borrador ya los limita a Claude. No se ha verificado en ejecución que se disparen.
2. **`execution_id = turn_id` en Claude.** Claude no envía `turn_id` **A**, así que `execution_id` nunca se rellena. El identificador equivalente observado es `prompt_id` **V**. En Codex, `turn_id` es correcto **F**.
3. **`model`.** En Claude no llegó en ningún payload observado **V**; el borrador tampoco lee `tool_response.resolvedModel` de `Agent`. En Codex llega en casi todos los eventos **F**.
4. **`total_cost_usd`.** No existe en ningún payload de hook de ninguno de los dos runtimes **A**. Ese bloque nunca escribe nada.
5. **`token_usage`.** Las claves que usa el borrador coinciden con el esquema de Codex **F**, aunque omite `cache_write_input_tokens` (opcional). Claude no tiene `token_usage`; los tokens de subagente están en `tool_response.usage`, con otros nombres, y el borrador no los lee.
6. **`error_code`.** No existe en ninguno de los dos runtimes **A**. En `StopFailure` el tipo de error viene como enum en `error` **D**, pero el borrador solo compara `error` con cuatro mensajes fijos y pierde el enum (por ejemplo `rate_limit`). En Codex, `PostModelRequest.error` es una cadena libre **F**.
7. **Detección de skill por barra.** Los campos son los correctos **V**. Sin embargo, la ruta de la skill se resuelve con `Split-Path -Parent $PSScriptRoot`, que depende de dónde se instale el script. Ubicado en `ai-toolkit/observability/`, apunta a `ai-toolkit/.claude/skills/…` y la skill no se registraría. `CLAUDE_PROJECT_DIR` **V**, `cwd` **V** y `command_source` **V** están disponibles como alternativas. La rama de la herramienta `Skill` (`tool_input.skill`) coincide con lo observado **V**.
8. **Configuración y registros bajo `$PSScriptRoot`.** Su ubicación depende de la ruta de instalación, pendiente de la siguiente tarea.
9. **Lectura de stdin.** `[Console]::In.ReadToEnd()` en Windows PowerShell 5.1 decodifica con la codificación de entrada de la consola, que no tiene por qué ser UTF-8; los valores no ASCII podrían corromperse (**SV** en el borrador). La sonda leyó bytes crudos y los decodificó como UTF-8 sin problemas **V**.
10. **Configuración asíncrona.** El borrador no la define. Con `-p`, `Stop`, `SubagentStop` y `PostToolUse` asíncronos pueden perderse al cerrar **V**.
11. **Repo de sondeo `.obs-probe-*` dentro del worktree.** No acredita ninguna sesión real: su `events.jsonl` contiene un único evento sintético. Es coherente con este descubrimiento, porque en Codex los hooks de proyecto no cargan sin confianza. Tiene rutas absolutas locales, está sin seguimiento en Git y no debería entrar en un commit. No se ha borrado.

## 6. Otros hallazgos útiles para el diseño (sin decidir)

- **Lanzar `claude -p "/skill"` desde Git Bash.** MSYS reescribe el argumento como una ruta. Hay que usar `MSYS_NO_PATHCONV=1` o PowerShell. Afecta a la verificación del Lote 3.
- **Política de ejecución de PowerShell.** En este equipo `CurrentUser` es `RemoteSigned`, pero el valor por defecto de Windows cliente es `Restricted`, y con él `powershell.exe -File` fallaría sin `-ExecutionPolicy` en el comando del hook. Sin verificar en otro equipo.
- **Hooks de usuario.** El equipo de prueba tiene hooks y plugins de ámbito usuario en ambos runtimes. Claude los fusiona con los de proyecto **D**, y la fusión proyecto/local se verificó **V**. Codex carga los de usuario incluso en proyectos no confiables **D**.
- **Efecto secundario.** La corrida 3 dejó su transcripción en el directorio de proyectos del usuario de Claude Code. Son datos de sesión, no configuración. No se modificó `~/.claude/settings.json`, y los hashes de `~/.codex/config.toml` y `~/.codex/hooks.json` siguen iguales.
- **Fuera de alcance v1.** Ambos runtimes tienen OpenTelemetry. Codex emite por OTel los eventos de invocación de skill **F**. Los requisitos dejan OTel para una fase posterior.

## 7. Pendiente para completar la matriz

| Hueco | Motivo | Cómo obtener la evidencia |
|---|---|---|
| Codex: disparo real de hooks, campos efectivos, asíncrono y cierre | Bloqueado por los límites de la tarea. Cargar hooks de proyecto exige confiar el proyecto (`--trust` o diálogo) y confiar cada hook en `/hooks`. Las dos cosas escriben en `~/.codex/config.toml`, y la alternativa `--dangerously-bypass-hook-trust` está excluida. Además, la cuenta alcanzó su límite de uso durante la prueba (aviso de reintento a las 18:20 hora local del 2026-12-08). | Que la persona usuaria, de forma interactiva, confíe un repo temporal y sus hooks en `/hooks`. Después, repetir la sonda (`$aisy.obs-test`, un subagente, un fallo de herramienta y el cierre) y retirar la confianza al terminar. |
| Codex: identificación de skill | No hay campo en los hooks **F**. | En la misma prueba, comprobar si la mención `$name` inyecta la skill sin un comando shell que lea `SKILL.md` y si existe alguna señal no textual. |
| Claude: sesión interactiva (diálogo de confianza y asíncronos al salir con `/exit` o Ctrl+C) | El agente no puede manejar la TUI. | Prueba manual con la sonda en un repo temporal. |
| Claude: `StopFailure` real | No se provocó un error de API. | Forzar un error controlado (por ejemplo, un modelo inexistente) con la sonda en `StopFailure`. |
| Claude: hooks dentro de un subagente que usa herramientas | El subagente de prueba no usó herramientas. | Pedir al subagente una lectura y comprobar `agent_id` en `Pre/PostToolUse`. |
| Claude: `SessionEnd` con el presupuesto por defecto de 1,5 s y PowerShell 5.1 | Solo se probó con `timeout: 10`. | Repetir sin `timeout` explícito. |
