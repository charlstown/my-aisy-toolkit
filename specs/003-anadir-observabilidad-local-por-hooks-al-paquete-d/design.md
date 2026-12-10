# Diseño técnico · observabilidad local por hooks (#65)

Plan → [plan.md](plan.md) · Requisitos → [requirements.md](requirements.md) · Evidencia → [discovery.md](discovery.md) · Tarea: Lote 1, «Fijar diseño y rutas de entrega».

> **Cambios tras la revisión de la PR #70 (2026-12-10).** La activación la ejecuta `Set-Observability.ps1`; `setup-observability.md` solo pregunta, descarga verificando SHA-256, ejecuta e informa (sustituye a la alternativa (c) descartada en D1). Script, configuración y registros pasan de `.aisy/observability/` a `aisy/observability/` bajo `git rev-parse --git-common-dir`, compartidos por los worktrees; los hooks siguen siendo por árbol de trabajo (D2, §2, §4). `Disable` retira los hooks y `Remove` además borra script y configuración cuando ningún worktree los usa. El resto del diseño y la verificación existente describen la versión anterior.

Las marcas **V**, **F**, **D**, **A** y **SV** tienen el significado de [discovery.md](discovery.md#entorno-y-método). La evidencia de ejecución de Codex en el Lote 3 procede de la prueba interactiva con un perfil temporal. [Verificación](verification.md#codex-cli-prueba-interactiva-con-perfil-temporal).

El diseño del adaptador de Codex se basó en el código del tag `rust-v0.174.0` de la versión instalada.

- `codex-rs/hooks/src/engine/{command_runner,discovery,dispatcher}.rs`;
- `codex-rs/protocol/src/hooks.rs`;
- `codex-rs/config/src/hook_config.rs`.

Las de Claude Code proceden de la [guía de hooks](https://code.claude.com/docs/en/hooks) consultada el 2026-12-08.

## 0. Decisiones en una tabla

| # | Decisión | Alternativas descartadas | Por qué |
|---|---|---|---|
| D1 | Activación con un documento de instrucciones propio, `ai-toolkit/observability/setup-observability.md`, que el agente obtiene y sigue igual que `setup-ai.md`. | (a) Paso nuevo en `setup-ai.md`. (b) Entrada en `catalog.yaml` o skill `aisy.observability`. (c) Script de activación ejecutable. | Encaja con ADR-001: instrucciones en texto interpretadas por el agente. No toca los dos archivos que cambia #68 ni añade una cuarta decisión al onboarding. (b) rompe una premisa: el instalador solo copia `SKILL.md`, así que una skill no puede llevar el script. Además, el flujo «Otros» de #68 evaluaría cualquier recurso nuevo del catálogo. (c) exige ejecutar un descargable antes de tener el ejecutor validado. |
| D2 | En el repo destino, todo lo de observabilidad vive en `.aisy/observability/`: script, configuración y registros. | Carpetas por runtime (`.claude/…`, `.codex/…`) o `.agents/…`. | Un único escritor y un único directorio de registros sirven a ambos runtimes. `$PSScriptRoot` ya resuelve configuración y registros sin depender del `cwd`. `.agents/` es de Codex y aparecería en instalaciones solo de Claude. |
| D3 | La exclusión de Git se hace en `$(git rev-parse --git-path info/exclude)`, que es local, y se verifica con `git check-ignore`. | Editar `.gitignore`. | `.gitignore` está versionado: tocarlo comparte la activación con el equipo y deja un diff en su repo. `info/exclude` es por clon, como pide el requisito de activación local y voluntaria. |
| D4 | Ejecutor de la v1: `powershell.exe` (Windows PowerShell 5.1) en Windows. Si no hay ejecutor compatible verificado, no se activa nada. | `pwsh` en macOS/Linux, `sh`+`jq`, Python o Node. | Es el único ejecutor nativo verificado (**V**). En macOS/Linux, `pwsh`, `jq`, Python y Node son dependencias externas, contrarias a FR-007. |
| D5 | Todos los hooks se registran como asíncronos. No se registra `SessionEnd` y `Stop` se trata como registro *best-effort*. | `Stop` síncrono. `SessionEnd` síncrono. Lanzador desacoplado. | Prioriza FR-006: no se añade latencia al turno ni al cierre. Ver §9. |
| D6 | Esquema común v1 con IDs nativos: `execution_id` = `prompt_id` en Claude y `turn_id` en Codex. No se genera ningún ID. | Generar IDs de ejecución o propagar la skill a eventos de la misma ejecución. | Ningún vínculo adicional es demostrable (**V**, corrida 3). Ver §5. |
| D7 | El coste no se registra en la v1. Los tokens solo vienen de `PostModelRequest` en Codex y del `PostToolUse` de `Agent` en Claude, con nombres nativos. | Leer `transcript_path` o el `result` de `-p`. Normalizar nombres de tokens. | El coste está ausente en todos los payloads (**A**). La transcripción tiene formato interno y contiene prompts y respuestas. Normalizar nombres induce a error: `input_tokens` no mide lo mismo en ambos proveedores. |
| D8 | Documentar la captura de Codex verificada en una sesión interactiva con un proveedor local simulado y los límites de esa prueba. | Dar por verificados todos los eventos o retirar el adaptador de la v1. | La prueba del Lote 3 ejerció la confianza nativa y produjo registros JSONL en Codex CLI 0.174.0. Ver §10. |
| D9 | El runner de verificación es `.github/scripts/verify-observability.ps1` y ejecuta el script real en una carpeta temporal. | Pester u otro framework. | Sigue el patrón de `verify-aisy-*.ps1` y no añade dependencias. |

## 1. Punto de activación y flujo

El usuario pega en su agente:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

El documento se escribe en inglés, como `setup-ai.md`. Respeta las reglas de preguntas de `AGENTS.md`: en Codex, una pregunta pendiente por turno con opciones indexadas. Su contrato es el siguiente.

1. **Precondiciones.** Exige un árbol de trabajo Git (`git rev-parse --show-toplevel`) y opera solo en esa raíz. Fuera de Git se detiene sin escribir, porque la exclusión de Git forma parte del contrato.
2. **Acción.** Pregunta una de tres opciones:
   - `enable`;
   - `disable`, que solo pone `enabled: false`;
   - `remove`, que quita los hooks propios y conserva configuración, registros y exclusiones.
3. **Runtime.** Solo para `enable` y `remove`. Opciones: Claude Code, Codex CLI o ambos, solo si se piden de forma explícita. Nunca se infiere de las carpetas existentes (ADR-004). Al elegir Codex, indica que se ha probado con un proveedor local simulado (D8).
4. **Ejecutor.** Comprueba el ejecutor (§3). Si falta, se detiene sin escribir nada e informa de que la plataforma no tiene un ejecutor compatible.
5. **Archivos versionados.** Comprueba con `git ls-files --error-unmatch` que no están versionados ni `.aisy/observability/**` ni el archivo de hooks del runtime elegido (§2). Si alguno lo está, omite ese runtime y explica el motivo: modificarlo compartiría la activación con el equipo.
6. **Script.** Hace GET de la URL exacta `…/main/ai-toolkit/observability/Observe.ps1` y lo escribe en `.aisy/observability/Observe.ps1`. Lo crea si falta y lo sobrescribe solo si los bytes difieren. Después relee y compara los bytes. Rechaza que algún componente de `.aisy/observability` sea un punto de reanálisis (enlace o unión).
7. **Configuración.** Si `config.local.json` no existe, lo crea con los valores por defecto (§2) y `enabled: true`. Si existe, solo cambia `enabled`.
8. **Exclusiones.** Añade a `info/exclude` las líneas que falten y verifica con `git check-ignore -v`.
9. **Hooks.** Los registra según §4. Los grupos propios se añaden al final de cada lista de evento y se reconocen por el literal `.aisy/observability/Observe.ps1` junto con `-Runtime <rt>`, leyendo `\` como `/` e ignorando comillas (el comando de Codex usa barras invertidas). La operación es idempotente: el resto del archivo no cambia. El JSON se valida antes y después. Si el archivo existente no se puede analizar, se omite ese runtime sin sobrescribirlo.
10. **Prueba de humo.** Ejecuta el comando exacto del hook con un `SessionStart` sintético (`session_id` = `aisy-activation-check`). Comprueba que se escribe una línea JSONL válida y que la salida estándar queda vacía. Después borra solo el archivo de esa sesión sintética.
11. **Informe.** Recoge:
    - las rutas escritas y las exclusiones verificadas;
    - el ejecutor;
    - los pasos manuales pendientes:
      - Claude: aceptar la confianza del workspace en sesión interactiva y abrir una sesión nueva (**SV**: no se comprobó si los hooks se recargan a mitad de sesión);
      - Codex: confiar en el proyecto y revisar los hooks en `/hooks`. El agente nunca escribe `~/.codex/config.toml`.
    - cómo desactivar, eliminar y consultar los registros.

Al obtener el script se usa la regla mínima de transporte: URL exacta, sin cachés ni rutas sustitutas. Si falla, se informa del método y la causa y no se registran hooks. Si #67 cambia el contrato de transporte, la redacción se alinea en la integración (§12).

## 2. Rutas exactas

**En este repositorio (fuente):**

| Ruta | Contenido |
|---|---|
| `ai-toolkit/observability/Observe.ps1` | Escritor y normalizador. Fuente única: no se duplica por runtime. |
| `ai-toolkit/observability/setup-observability.md` | Instrucciones para el agente (§1), en inglés. |
| `ai-toolkit/observability/README.md` | Documentación para personas: esquema v1, matriz por runtime (§5), cómo habilitar, deshabilitar y eliminar, cómo comprobar exclusiones, cómo consultar y limitaciones. En inglés. |
| `.github/scripts/verify-observability.ps1` | Verificación focalizada (§13). |

`catalog.yaml` no referencia nada de `ai-toolkit/observability/`. Así, `setup-ai.md` no lo instala y el flujo «Otros» de #68 no lo evalúa.

**En el repo destino** (todo excluido de Git salvo lo que ya estuviera excluido):

| Ruta | Contenido | Exclusión en `info/exclude` |
|---|---|---|
| `.aisy/observability/Observe.ps1` | Copia byte a byte de la fuente. | `/.aisy/observability/` |
| `.aisy/observability/config.local.json` | `{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7}`. Si el archivo falta o `enabled` no es exactamente `true`, la captura queda desactivada. | (cubierta) |
| `.aisy/observability/logs/<clave>.current.jsonl` | Archivo activo de un escritor. | (cubierta) |
| `.aisy/observability/logs/<clave>.<guid32>.jsonl` | Segmento cerrado por rotación. | (cubierta) |
| `.claude/settings.local.json` | Hooks de Claude fusionados (§4). | `/.claude/settings.local.json` |
| `.codex/hooks.json` | Hooks de Codex fusionados (§4). | `/.codex/hooks.json` |

`<clave>` = SHA-256 en hexadecimal de `<directorio de logs>|<runtime>|<session_id>`. El nombre de archivo no expone IDs ni rutas.

La activación es por árbol de trabajo. Un worktree nuevo no hereda `.aisy/` ni `settings.local.json`, porque son archivos ignorados. `info/exclude` sí es común a los worktrees del mismo repositorio.

## 3. Ejecutor y comandos nativos

| Uso | Comando | Estado |
|---|---|---|
| Ejecutor de los hooks | `powershell.exe` (5.1, incluido en Windows 10/11) con `-NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File <script> -Runtime <rt>` | **V** en Claude con `Bypass` (discovery). Con `RemoteSigned`, **V** al lanzar el proceso directamente y en las sesiones de Claude y Codex del Lote 3. Ajuste del orquestador, **pendiente de confirmación** (§16.5). `-ExecutionPolicy` solo afecta al proceso y prevalece sobre `Restricted`. Comprobado el 2026-12-08: un script local sin marca de descarga se ejecuta, también con `Restricted` heredada del proceso padre; con `Zone.Identifier` (`ZoneId=3`) falla con código 1. Una directiva impuesta por GPO prevalece; la activación la comprueba y la prueba de humo detecta ambos fallos. |
| Script | APIs de .NET Framework: `IO.File`, `Threading.Mutex` con nombre, `Security.Cryptography.SHA256`, `Text.UTF8Encoding` y `Console.OpenStandardInput` | Sin módulos externos. |
| Activación | `git rev-parse --show-toplevel`, `git rev-parse --git-path info/exclude`, `git ls-files --error-unmatch`, `git check-ignore -v`, `ConvertFrom-Json` / `ConvertTo-Json`, `Get-FileHash` | Nativos del sistema y de Git. |
| Consulta | `Get-ChildItem .aisy/observability/logs -Filter *.jsonl` → `Get-Content -Encoding UTF8` → `ConvertFrom-Json` por línea, omitiendo las inválidas, más `Group-Object` / `Measure-Object` | La documentación de uso debe dar la variante tolerante. La consulta estricta del plan (`-ErrorAction Stop`) solo vale para la validación controlada (§8, cierre abrupto). |

Ejecutores alternativos: `pwsh` en macOS/Linux queda fuera de la v1 (D4). El script evita, cuando sea barato, construcciones exclusivas de Windows para no cerrar esa vía. Sin un ejecutor compatible, la activación se detiene antes de escribir. Si el ejecutor desaparece después, el hook asíncrono falla al arrancar sin bloquear ninguno de los dos runtimes y no se escribe ningún registro.

## 4. Registro de hooks por runtime

Todos los handlers son `type: "command"` y `async: true`, sin `matcher`, de modo que cubren todas las herramientas. Un evento admitido sin capturar se registra como **SV**.

**Claude Code** (`.claude/settings.local.json`, en forma exec, **V**):

```json
{ "type": "command", "command": "powershell.exe",
  "args": ["-NoLogo","-NoProfile","-NonInteractive","-ExecutionPolicy","RemoteSigned",
           "-File","${CLAUDE_PROJECT_DIR}/.aisy/observability/Observe.ps1","-Runtime","claude"],
  "async": true }
```

`${CLAUDE_PROJECT_DIR}` es la raíz donde empezó la sesión y no cambia al entrar en un worktree (**D**). Claude no aplica `timeout` a los hooks asíncronos (**D**), así que el propio script acota su duración: no hace llamadas de red y espera el mutex como máximo 1 s.

| Evento | Estado | Para qué |
|---|---|---|
| `SessionStart` | **V** | Inicio de sesión y disparo de la limpieza. |
| `UserPromptSubmit` | **V** | Marca de inicio de ejecución con `prompt_id`. Es nuevo respecto al borrador; ver la decisión 9 de §16. |
| `UserPromptExpansion` | **V** | Skill invocada por barra. |
| `PostToolUse` | **V** | Herramienta, duración, skill de `Skill` y subagente, modelo y tokens de `Agent`. |
| `PostToolUseFailure` | **V** | Fallo de herramienta. |
| `SubagentStart` / `SubagentStop` | **V** | Subagentes. `SubagentStop` es *best-effort* en `-p`. |
| `Stop` | **V** solo en modo síncrono | *Best-effort* (§9). |
| `StopFailure` | **D/SV** | *Best-effort*, al final del turno como `Stop`. |

Se excluyen estos eventos:

- `PreToolUse`: no tiene resultado y duplica eventos.
- `PostToolBatch`: es redundante.
- `SessionEnd`: ver §9.
- Los eventos no probados.

**Codex CLI** (`.codex/hooks.json`, formato basado en el código **F** y ejercitado en el Lote 3 **V**):

```json
{ "hooks": { "<Evento>": [ { "hooks": [ { "type": "command",
  "command": "powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File \"<RAÍZ_ABSOLUTA>\\.aisy\\observability\\Observe.ps1\" -Runtime codex",
  "async": true, "timeout": 30 } ] } ] } }
```

Hechos del código que fijan esta forma (**F**):

- **Ejecución en Windows.** Se usa `%COMSPEC% /C "<command>"` con `raw_arg`. `cmd` quita las comillas exteriores y conserva las de la ruta. La activación rechaza raíces que contengan `"` o `%`.
- **Sin variable de raíz.** Los hooks de proyecto no reciben ninguna variable con la raíz (`env: HashMap::new()`) y se ejecutan en el `cwd` de la sesión. De ahí la ruta absoluta.
- **Formato de `hooks.json`.** El nivel superior es `deny_unknown_fields`: solo admite `description` y `hooks`. No existe la forma exec con `args`. Las claves del handler son `command`, `commandWindows`, `timeout`, `async` y `statusMessage`.
- **Confianza.** La clave de confianza es `<ruta absoluta del archivo>:<evento>:<índice de grupo>:<índice de handler>`, con un hash de la configuración normalizada del handler. Por eso los grupos propios se añaden **al final** y la eliminación solo quita grupos propios: así no se desplazan los índices ni se invalida la confianza de hooks ajenos. Cambiar `command`, `timeout` o `async` obliga a volver a confiar; el contenido de `Observe.ps1` no entra en el hash (§15).
- **Fusión de fuentes.** Si el proyecto ya tiene `[hooks]` en `.codex/config.toml`, también se carga `hooks.json`, con un aviso de doble fuente. Se acepta y se documenta.
- **Timeout de asíncronos.** Codex aplica `timeout` también a los asíncronos (600 s por defecto). Se fija en 30 s para acotar procesos colgados.

| Evento | Estado | Para qué |
|---|---|---|
| `SessionStart` | **V** | Inicio de sesión y limpieza. |
| `UserPromptSubmit` | **V** | Inicio de ejecución con `turn_id`. |
| `PostToolUse` | **V** | Herramienta. |
| `PostModelRequest` | **V** | Modelo, estado y tokens del proveedor simulado. |
| `SubagentStart` / `SubagentStop` | **F/SV** | Subagentes. |
| `Stop` | **V** al terminar un turno | *Best-effort*. |

Se excluyen estos eventos:

- `SessionEnd`: Codex lo ejecuta siempre en modo síncrono, con 1 s por defecto y un máximo de 3 s, y PowerShell 5.1 tarda unos 0,9 s.
- `PreModelRequest`: no aporta métricas.
- `PreToolUse`, `PermissionRequest`, `Pre/PostCompact` e `Interrupt`.

## 5. Esquema v1 y reglas de correlación

Cada línea es un objeto JSON UTF-8 sin BOM. Un campo sin dato válido **se omite**: nunca se escribe `null`, un valor por defecto ni una estimación.

| Campo | Tipo | Regla |
|---|---|---|
| `schema_version` | entero | `1`. Añadir campos opcionales no cambia la versión. Eliminar, renombrar o cambiar el significado de un campo la incrementa. |
| `observed_at` | ISO 8601 UTC | Momento en que el hook procesa el evento, **no** cuando ocurrió. Llega con un retraso de 0,5 a 1 s más la planificación. El orden de las líneas tampoco es el orden de los eventos. |
| `runtime` | `claude` \| `codex` | Lo fija el parámetro del comando. |
| `level` | `basic` \| `diagnostic` | Nivel activo al escribir. |
| `event` | texto | `hook_event_name` nativo, solo de la lista permitida (§4). |
| `session_id` | etiqueta | Viene del payload. Nunca se genera. |
| `execution_id` | etiqueta | `prompt_id` en Claude y `turn_id` en Codex. Falta en `SessionStart`, y es correcto. |
| `skill` | etiqueta | Solo en el registro que la demuestra; ver abajo. |
| `tool`, `tool_call_id` | etiqueta | `tool_name` y `tool_use_id`. |
| `agent_id`, `agent_type` | etiqueta | Campos de nivel superior del payload. En el `PostToolUse` de `Agent` de Claude, si falta `agent_id`, se usa `tool_response.agentId`. Coincide con el de `SubagentStart` (**V**) y, como Claude no anida subagentes, no hay ambigüedad (**D**). |
| `model` | etiqueta | `model` del payload. En Claude, además, `tool_response.resolvedModel` del `PostToolUse` de `Agent`: es el modelo del subagente. |
| `outcome` | `completed` \| `failed` \| `cancelled` | Claude: `PostToolUse` → `completed`, salvo `Skill` con `tool_response.success == false` → `failed`; `PostToolUseFailure` y `StopFailure` → `failed`. Codex: el `status` de `PostModelRequest`. En el `PostToolUse` de Codex se omite: no hay evento de fallo y `tool_response` es libre. |
| `duration_ms` | número ≥ 0 | Solo `duration_ms` del payload: `Post/PostToolUseFailure` en Claude. |
| `tokens` | objeto de enteros ≥ 0 | Claves nativas, sin renombrar ni sumar. Codex `PostModelRequest.token_usage`: `input_tokens`, `cached_input_tokens`, `cache_write_input_tokens`, `output_tokens`, `reasoning_output_tokens`, `total_tokens`. Claude `PostToolUse(Agent).tool_response.usage`: `input_tokens`, `output_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens`. |
| `error` | objeto | Solo en `diagnostic` (§6). |

Las etiquetas pasan el filtro `Get-SafeLabel` del borrador, que admite como mucho 96 caracteres `[A-Za-z0-9_:.-]` y excluye los prefijos de secreto conocidos. Una etiqueta inválida se omite y el resto del registro se escribe.

**Reglas de correlación.**

1. **Sesión.** `session_id` es la única clave de sesión. Si falta, el registro se escribe sin ella en un archivo de un solo uso: el GUID nombra el archivo, pero nunca se escribe como ID.
2. **Ejecución.** `execution_id` agrupa los eventos de un prompt en Claude o de un turno en Codex. Que dos eventos compartan `execution_id` **no** atribuye uno a la skill del otro: en la corrida 3, un `Agent` ajeno compartió `prompt_id` con la skill (**V**). La documentación lo advierte.
3. **Skill en Claude.** Se registra en dos casos y solo en ese registro:
   - en `UserPromptExpansion` con `expansion_type: slash_command`, si existe `<raíz>/.claude/skills/<command_name>/SKILL.md`, donde `<raíz>` es el padre de `.aisy/`;
   - en el `PostToolUse` de `Skill`, con `tool_input.skill`.
   No se propaga a otros eventos. Las skills de usuario o de plugin invocadas por barra no quedan registradas; las invocadas por la herramienta `Skill`, sí.
4. **Skill en Codex.** Nunca se registra: ningún hook lleva un campo de skill (**A/F**). Se descartan la mención `$nombre` del prompt, que es texto libre, y la lectura de `SKILL.md` en un comando shell. Esa lectura no prueba la invocación y no cubre la invocación explícita. En el Lote 3, el cliente expandió la skill de prueba y sus registros no incluyeron el campo `skill`.
5. **Herramientas y subagentes.** Se enlazan por `tool_call_id` y `agent_id` nativos.

**Disponibilidad por runtime.** La comprobación de Codex corresponde al proveedor local simulado del Lote 3.

| Dato | Claude Code 2.1.339 | Codex 0.174.0 |
|---|---|---|
| Sesión / ejecución | **V** | **V** |
| Skill | **V**, solo en su registro | **A** |
| Herramienta / ID de llamada | **V** | **V** |
| Duración | **V** (herramienta), turno, skill y sesión **A** | **A** |
| Resultado | **V** (herramienta, `Skill`), `StopFailure` **D/SV** | **V** (petición al modelo) |
| Subagentes | **V**, incluidos hooks dentro del subagente en `claude -p` | **F/SV** |
| Modelo | **V** en subagentes, **A** en la sesión principal en las corridas de prueba | **V** en los registros de la prueba |
| Tokens | **V** en subagentes, **A** en la sesión principal | **V** por petición, con los valores del proveedor simulado |
| Coste | **A** | **A** |

## 6. Niveles y saneamiento

- **`basic`.** Todos los campos de §5 salvo `error`.
- **`diagnostic`.** Añade `error`:
  - `PostToolUseFailure` → `{type: "tool_failure", interrupted: <is_interrupt bool>}`;
  - `StopFailure` → `{type: "stop_failure", code: <error>}`, con `code` solo si pertenece a la lista documentada: `rate_limit`, `authentication_failed`, `oauth_org_not_allowed`, `account_on_hold`, `billing_error`, `invalid_request`, `model_not_found`, `server_error`, `max_output_tokens`, `cloud_credential_error` y `unknown` (**D**);
  - `PostModelRequest` con `status: failed` → `{type: "model_request"}`.
- **Mensajes de error.** En la v1 no se guardan nunca. `PostToolUseFailure.error`, `StopFailure.error_details` y `PostModelRequest.error` son texto libre (**V/D/F**) y su saneamiento no se puede demostrar. FR-004 permite omitirlos. Se elimina la lista de cuatro mensajes fijos del borrador, que no coincide con ningún payload observado.
- **Lo que nunca se copia.** `prompt`, `command_args`, `tool_input` (salvo `skill`), `tool_response` (salvo los campos tipados de §5), `last_assistant_message`, `error`/`error_details` en texto libre, `cwd`, `transcript_path`, `agent_transcript_path` ni ninguna ruta.
- **Salida estándar.** El script no escribe nada en stdout ni en stderr. En los asíncronos, ambos runtimes pueden entregar la salida al modelo como contexto (**D/F**).

## 7. Almacenamiento: activos, cerrados, rotación y retención

- **Escritor.** Un escritor es una sesión de un runtime, identificada por `<clave>`. Los procesos de hook de una misma sesión se serializan con el mutex con nombre `AIsyObservability-<clave>` y esperan como máximo 1 s. Si no lo obtienen, el registro se descarta sin reintento, para no duplicar.
- **Activo frente a cerrado.** Solo `<clave>.current.jsonl` recibe escrituras. Se considera **cerrado**:
  - (a) un segmento `<clave>.<guid32>.jsonl`, que procede de un renombrado atómico al rotar en el mismo volumen y nunca se reabre;
  - (b) un `.current` sin escrituras durante todo el periodo de retención: es una sesión terminada o abandonada.
- **Limpieza.** Se dispara con `SessionStart` habilitado y después de cada rotación. Recorre solo `logs/*.jsonl` con el patrón exacto, sin puntos de reanálisis y con `LastWriteTimeUtc` ≤ ahora − `retentionDays`. Antes de borrar, toma el mutex de esa clave con espera 0 y vuelve a comprobar la antigüedad. Si un archivo está en uso o su borrado falla, se omite. Si la misma sesión vuelve a escribir después, crea un `.current` nuevo. El borrador ya se comporta así; este punto lo convierte en contrato.
- **Rotación.** Antes de escribir, si el tamaño actual más la línea supera `rotationBytes` y el archivo no está vacío, se renombra a segmento y se escribe en un `.current` nuevo.
- **Configuración.** Valores inválidos: `rotationBytes` vuelve a 10 MB y `retentionDays` vuelve a 7 (rango 1–36500).

## 8. Casos límite

| Caso | Tratamiento |
|---|---|
| **Cierre abrupto** del proceso de hook | Si muere antes de escribir, el registro se pierde, sin reintento. Si muere mientras escribe, puede quedar una línea truncada; el siguiente escritor empieza una línea nueva si el último byte no es `\n` (cambio C9) y la consulta documentada omite las líneas inválidas. Si muere con el mutex tomado, el siguiente proceso lo adquiere al capturar `AbandonedMutexException`. Si muere durante la rotación, el renombrado atómico deja el archivo con el nombre antiguo o con el nuevo. |
| **Cierre abrupto** de la sesión | Ctrl+C, cuelgue o `-p`: los asíncronos pendientes se cancelan (**V/D/F**). El `.current` queda como activo hasta que vence (§7). Ningún dato derivado depende de `Stop` ni de `SessionEnd` (§9). |
| **Concurrencia** | Las sesiones y los runtimes distintos escriben en archivos distintos. Dentro de una sesión manda el mutex. Claude puede lanzar muchos procesos en paralelo; Codex limita a 8 asíncronos por sesión y encola el resto, que se cancela si la sesión termina (**F**). |
| **Datos ausentes** | El campo se omite. Un evento fuera de la lista, un JSON ilegible o una configuración ausente, inválida o deshabilitada no producen registro ni crean archivos. |
| **Destino no escribible** | Cualquier excepción termina en silencio con código 0. La skill continúa (FR-006); se valida en el Lote 3. |
| **Plataforma sin ejecutor compatible** | La activación se detiene sin escribir nada (§1, paso 4) e informa de la limitación. Si el ejecutor falta después, el hook no arranca y no bloquea el flujo. |

## 9. `Stop` asíncrono cancelado en `claude -p`

**Hechos.**

- En `-p`, Claude mata al terminar los asíncronos pendientes (`outcome: cancelled`). Ningún `Stop` asíncrono completó en las corridas 1–3 (**V**).
- La guía recomienda lanzar un proceso totalmente desacoplado si el trabajo debe sobrevivir a `-p` (**D**).
- Un `Stop` síncrono completó en 957 ms y retrasó ese tiempo el cierre del turno (**V**).

**Opciones evaluadas.**

| Opción | Efecto | Veredicto |
|---|---|---|
| A. `Stop` asíncrono *best-effort* | Coste cero de latencia. En `-p` el registro casi nunca llega; en una sesión interactiva la sesión sigue viva y debería completarse (**SV**). | **Elegida.** |
| B. `Stop` síncrono | Registro fiable, pero añade unos 0,6–1 s a **cada turno** en todos los modos. Además, un hook síncrono de `Stop` puede bloquear la parada (código 2 o `decision: block`). | Descartada: contradice FR-006. |
| C. Hook síncrono mínimo que delega en un proceso desacoplado | Es el patrón documentado. Con PowerShell 5.1, el lanzador ya cuesta unos 0,55 s. Un lanzador `cmd` no reenvía stdin de forma fiable. No está verificado que un proceso desacoplado sobreviva al cierre de Claude en Windows. En Codex sí se conservan los descendientes de hooks **completados** (**F**). | Aplazada. Solo se reconsidera si hace falta una marca de fin de turno fiable en `-p`. |
| D. `SessionEnd` síncrono | Retrasa la salida unos 0,9 s. En Codex el presupuesto por defecto es 1 s, con un máximo de 3 s, sin margen para PowerShell 5.1. No aporta métricas. | Descartada para la v1. |

**Consecuencias.**

- No se calcula la duración de la ejecución: además está **A** como métrica del runtime.
- Las ejecuciones se cuentan con `UserPromptSubmit`, que es un evento de inicio y completa antes del cierre, no con `Stop`.
- `StopFailure` y, en carrera, `SubagentStop` o el último `PostToolUse` también pueden perderse en `-p`.
- La documentación de la feature lo explica. El tester del Lote 3, que usa `claude -p`, **no** debe tratar la ausencia de `Stop` o `StopFailure` como un fallo. Sí debe registrar qué eventos llegaron.

## 10. Verificación y límites en Codex

- **Prueba interactiva.** Codex CLI 0.174.0 en Windows usó un proveedor local simulado y un perfil temporal. Se ejercieron la confianza del proyecto y la revisión de los comandos de los hooks en `/hooks`. La sesión produjo ocho registros JSONL, incluido un `Stop` tras terminar el turno, y conservó el hook previo. La skill terminó también con la captura desactivada y con escritura denegada en `logs`. [Verificación del Lote 3](verification.md#codex-cli-prueba-interactiva-con-perfil-temporal).
- **Alcance.** La prueba acredita la ejecución nativa y la captura local para FR-001, FR-002 y SC-001 en ese entorno. Quedan sin verificar un proveedor autenticado, los eventos de subagente, la recarga de hooks y el cierre abrupto.
- **Skill en Codex.** El adaptador necesita una señal no textual para atribuir eventos a una skill. Esa señal queda fuera del esquema v1 (§5, regla 4).

## 11. Cambios necesarios en el borrador `Observe.ps1`

Siguen las discrepancias de discovery §5. Los números entre paréntesis remiten a esa sección.

| # | Cambio | Origen |
|---|---|---|
| C1 | Listas de eventos según §4. Se añade `UserPromptSubmit` en ambos runtimes. | (1), D5 |
| C2 | `execution_id`: `prompt_id` en Claude y `turn_id` en Codex. | (2) |
| C3 | `model`: además de `model`, leer `tool_response.resolvedModel` en el `PostToolUse` de `Agent` de Claude. | (3) |
| C4 | Eliminar el bloque `total_cost_usd` / `cost_usd`. | (4), D7 |
| C5 | `tokens`: en Codex, solo en `PostModelRequest` y añadiendo `cache_write_input_tokens`. En Claude, `tool_response.usage` del `PostToolUse` de `Agent`, con las claves de §5. Las claves son nativas y no se calculan totales; se omite `tool_response.totalTokens` porque su composición no está documentada. | (5), D7 |
| C6 | Errores según §6: eliminar la lectura de `error_code` y la lista de mensajes fijos, añadir la lista cerrada de `StopFailure.error`, `interrupted` y `type` de `PostModelRequest`. Nunca guardar `message`. | (6) |
| C7 | La raíz para detectar la skill por barra pasa a ser `Split-Path -Parent (Split-Path -Parent $PSScriptRoot)`. Hoy apunta a `.aisy/`; la ruta corregida es `<raíz>/.aisy/observability` → `<raíz>`. | (7) |
| C8 | Conservar la configuración y los registros bajo `$PSScriptRoot`: con D2 resuelven `.aisy/observability/`. | (8) |
| C9 | Leer stdin como bytes con `[Console]::OpenStandardInput()` y decodificar como UTF-8, tolerando BOM. Antes de añadir una línea, si el archivo no está vacío y su último byte no es `\n`, anteponer `\n`. Escribir la línea con una sola llamada de escritura. | (9), §8 |
| C10 | Añadir `agent_id` desde `tool_response.agentId` según §5, el campo `level` y `outcome` de `Skill` según `tool_response.success`. | §5 |
| C11 | Garantizar que stdout y stderr quedan vacíos en todas las rutas, incluidos los errores de enlace de parámetros. | §6 |
| C12 | Mantener sin cambios el mutex, la clave, la rotación, la limpieza, `Test-PlainPath` y `Get-SafeLabel`. Documentar en comentarios la definición de «cerrado» de §7. | (10) se resuelve en §4 y §9 |

Hallazgo (11): el directorio `.obs-probe-7c054924…/` del worktree contiene rutas absolutas locales y **no debe entrar en ningún commit**. Hay que borrarlo antes de confirmar cambios; esta tarea no lo ha borrado.

## 12. Frontera de integración con #68 y #67

- **Sin cambios en `setup-ai.md` ni en `catalog.yaml`.** #68 está reescribiendo los pasos 1, 2, 4 y 5 de `setup-ai.md` y añade la evaluación de «recursos adicionales» del catálogo. #65 no entra en ninguno de los dos. Por tanto, no cambia ninguna interfaz de instalación y la regresión conjunta de #68 (`verify-aisy-install-matrix.ps1` y `verify-aisy-prefix.ps1`) se ejecuta una vez sobre la revisión integrada, sin aportaciones de #65 más allá de declarar «ninguna interfaz tocada».
- **Bloque común en `README.md` y `README-ES.md`.** Se añade una sección H2 nueva y autocontenida, con el estilo de las existentes («Optional local observability» / «Observabilidad local opcional»), justo antes de «Project structure» / «Estructura del proyecto». Se suma una línea en el árbol bajo `ai-toolkit/` (`observability/  # opt-in hook writer, not installed by setup-ai`). #68 solo toca el bloque «Quick Setup», así que no hay solapamiento esperado. Si lo hubiera, en la rama conjunta se conservan ambos bloques.
- **`ai-toolkit/README.md`, skills y agentes.** No se tocan.
- **#67.** `setup-observability.md` descarga un único archivo con la regla mínima de §1. Si #67 cambia el contrato de transporte, en la integración se alinea esa frase sin cambiar el resto del flujo.
- **Fuera de alcance.** Cualquier mención a la observabilidad dentro del onboarding o de los lanzadores se coordinaría con #68 en un issue aparte.

## 13. Verificación

- **Runner.** `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1`. `-ExecutionPolicy Bypass` es necesario en equipos con la directiva `Restricted`; el comando del Lote 3 del plan lo omite y funciona en este equipo porque tiene `RemoteSigned`.
- **Montaje.** Copia `ai-toolkit/observability/Observe.ps1` a `<tmp>/.aisy/observability/`, escribe la configuración y, cuando hace falta, `<tmp>/.claude/skills/<n>/SKILL.md`. Después ejecuta el script como proceso hijo con stdin sintético. Prueba la ruta de producción sin inyectar dependencias.
- **Envejecimiento.** La antigüedad se controla con `[IO.File]::SetLastWriteTimeUtc`; no hace falta un reloj inyectable.
- **Cobertura mínima.** Además de lo que fija el plan:
  - stdout vacío;
  - payloads con forma de Claude (**V**) y de Codex (**F**);
  - eventos fuera de la lista;
  - línea truncada previa;
  - `.current` vencido con el mutex tomado por otro proceso: no se borra.

## 14. Pasos del Lote 2 (orden y dependencias)

| Paso | Agente | Depende de | Contenido |
|---|---|---|---|
| 1 | code-developer | Esta nota | `Observe.ps1`: C1, C2, C9 (lectura de stdin) y C11. |
| 2 | code-developer | 1 (mismo archivo) | `Observe.ps1`: C3–C8 y C10. |
| 3 | code-developer | 2 | `Observe.ps1`: guarda de línea truncada (C9) y comentarios de C12. |
| 4 | test-developer | Esta nota (§5–§8); puede empezar en paralelo a 1–3 | Montaje del runner y pruebas de esquema por runtime. |
| 5 | test-developer | 4 | Saneamiento y diferencias entre `basic` y `diagnostic`. |
| 6 | test-developer | 4 | Rotación, retención y concurrencia (procesos paralelos de la misma sesión) y destino no escribible. |
| 7 | code-developer | Esta nota (§1–§4); en paralelo a 1–3 | `setup-observability.md`. |
| 8 | code-developer | 2 y 7 | `ai-toolkit/observability/README.md`: esquema, matriz, consulta tolerante y limitaciones (alcance de la prueba de Codex, `Stop` en `-p`, sin coste). |
| 9 | code-developer | 8 | Secciones de `README.md` y `README-ES.md` según §12. |

Seguimiento posterior, fuera del Lote 2: al cerrar la feature, añadir un ADR en `specs/tech-spec.md`, porque es el primer artefacto ejecutable distribuido, aunque sea opcional, y actualizar `specs/product-spec.md` con `clean-feature`.

## 15. Riesgos y desconocidos

1. **Cobertura parcial de Codex** (§10). La captura nativa funcionó con un proveedor local simulado. Quedan pendientes el proveedor autenticado, los subagentes, la recarga y el cierre abrupto.
2. **`ConvertFrom-Json` en PowerShell 5.1.** Falla con claves que solo difieren en mayúsculas y es lento con payloads grandes (`tool_response` de lecturas extensas). El evento se pierde sin bloquear nada. Mitigación a evaluar en el paso 1: `System.Web.Script.Serialization.JavaScriptSerializer` con `MaxJsonLength` ampliado. El runner debe probar ambos casos.
3. **Coste de CPU.** Cada evento lanza un `powershell.exe` de unos 0,9 s (**V**). Las ráfagas de herramientas en paralelo multiplican procesos. En Codex, la cola de 8 aumenta las pérdidas al cerrar. `disable` mantiene ese coste; `remove` lo elimina.
4. **Política de ejecución.** Una directiva GPO anula `-ExecutionPolicy RemoteSigned`, y una marca de descarga en `Observe.ps1` impide ejecutarlo. La prueba de humo lo detecta, pero no lo resuelve.
5. **Confianza de Codex.** Cubre la configuración del handler, no el contenido de `Observe.ps1`. Una actualización del script no pide reconfirmación. Se documenta como nota de seguridad.
6. **Campos de `tool_response` de `Agent` en Claude** (`usage`, `resolvedModel`, `agentId`). Están observados (**V**), pero no forman un contrato documentado y pueden cambiar entre versiones. Si desaparecen, se omiten.
7. **`observed_at` no es el momento del evento** y el orden de las líneas no es causal. No sirve para medir duraciones finas.
8. **Retención por `LastWriteTime`.** Es poco fiable en volúmenes sin NTFS o sincronizados (OneDrive). Un bloqueo externo del archivo hace fallar la rotación y descarta el evento.
9. **`info/exclude` no es visible para el equipo.** Si más adelante se quiere versionar un `.codex/hooks.json` propio, la exclusión local lo ocultaría. El informe de activación lo indica.
10. **Sesión interactiva de Claude sin probar.** Quedan pendientes el diálogo de confianza, `Stop` asíncrono al salir con `/exit` o Ctrl+C y `StopFailure` real. En `claude -p` se observó un hook para una llamada de herramienta dentro de un subagente. [Verificación](verification.md#claude-code).
11. **Objetivo de costes cubierto solo en parte.** No hay coste en ningún runtime. En la sesión principal de Claude faltan el modelo y los tokens.

## 16. Decisiones que debe confirmar la persona usuaria

1. **Activación separada (D1).** URL y ruta `ai-toolkit/observability/setup-observability.md`, sin tocar `setup-ai.md` ni `catalog.yaml`.
2. **Carpeta nueva `.aisy/observability/` (D2).** Es la primera escritura del toolkit fuera de `.claude/`, `.agents/` y `.codex/`.
3. **Exclusión en `.git/info/exclude` (D3)** en lugar de `.gitignore`.
4. **v1 solo en Windows con `powershell.exe` (D4)**, sin vía `pwsh` para macOS/Linux.
5. **`-ExecutionPolicy RemoteSigned` en el comando del hook (§3).** Aplicado por el orquestador en lugar de `Bypass`; **pendiente de confirmación**. Falla si el archivo tiene marca de descarga.
6. **`Stop` como *best-effort* asíncrono, sin `SessionEnd` (§9).** Consecuencia: no hay marca fiable de fin de ejecución en `-p`.
7. **v1 sin coste y sin modelo ni tokens de la sesión principal de Claude (D7).** Se descarta leer la transcripción.
8. **Codex en la v1 (D8, §10).** La prueba de confianza interactiva del Lote 3 se completó en un perfil temporal. La documentación expresa su alcance con un proveedor local simulado. Para activar la captura en su proyecto, la persona usuaria debe confiar en él y revisar sus hooks.
9. **`UserPromptSubmit` como marca de inicio de ejecución (C1).** Añade un proceso por prompt.
10. **Regla de cierre por inactividad (§7).** Un `.current` sin escrituras durante todo el periodo de retención cuenta como cerrado y se puede borrar.
11. **Mensajes de error nunca guardados en la v1 (§6).** El nivel `diagnostic` aporta tipo, código e interrupción.
