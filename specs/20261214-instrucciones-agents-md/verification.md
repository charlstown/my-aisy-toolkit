# Verificación · Instrucciones en AGENTS.md y CLAUDE.md

## T01 · Carga en sesiones reales

Fecha: 2026-12-14. Sistema: Windows 11 (10.0.26300), Git Bash.

**Resultado: nada de lo observado contradice las Assumptions. Se puede pasar al Lote 2.** Hay tres matices que conviene resolver al diseñar T03 (ver [Hallazgos](#hallazgos-que-afectan-al-diseño)).

### Versiones

| Herramienta | Versión | Modelo |
|---|---|---|
| Claude Code (`claude --version`) | 2.1.346 | `claude-sonnet-5-5` (`--model sonnet`) |
| Codex CLI (`codex --version`) | codex-cli 0.177.4 | el de la configuración del usuario (`model = "gpt-6.2-sol"`) |

### Método

- Cada escenario es un repo desechable (`git init`) en `%TEMP%\aisy-t01\repos\<id>`. Cada fichero lleva una cadena canario propia `AISY-<escenario>-<fichero>-<aleatorio>`.
- Orden en Claude Code, desde la raíz del repo y sin las variables `CLAUDE*` de la sesión que lanzaba la prueba:

  ```sh
  claude -p 'Without using any tool, list verbatim every string that starts with "AISY-" and is present in your instructions or context. Output one per line and nothing else. If there is none, output exactly NONE.' \
    --tools "" --strict-mcp-config --no-session-persistence --model sonnet \
    --output-format stream-json --verbose --debug-file <log>
  ```

  En todas las sesiones el evento `init` mostró `tools: []` y `mcp_servers: []`, y hubo 0 llamadas a herramientas. El texto solo pudo llegar por el contexto cargado.
- Orden en Codex:

  ```sh
  codex debug prompt-input 'hi'                                # entrada visible para el modelo, sin llamar al modelo
  codex exec --json --ephemeral -s read-only '<mismo prompt>'  # sesión real
  ```

  En las sesiones de `codex exec` no hubo ningún item de comando ni de herramienta, solo el mensaje del agente y, en `x4` y `x6`, avisos de tipo `error`.
- Controles negativos: `c0` y `x0` tienen un canario en `NOTAS.md`, que no es un fichero de instrucciones. Ambos respondieron `NONE`.
- No existían `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` ni ficheros de instrucciones en las carpetas superiores a los repos. Las sesiones usaron la configuración de usuario habitual (hooks y plugins incluidos).

### Claude Code 2.1.346

"Sí" significa que el canario de ese fichero apareció en la respuesta.

| Id | Ficheros del repo | AGENTS.md | Otros cargados |
|---|---|---|---|
| c0 | solo `NOTAS.md` (control) | no existe | ninguno (`NONE`) |
| c1 | `AGENTS.md` | **Sí** | ninguno |
| c2 | `AGENTS.md`, `CLAUDE.md` sin import | **No** | `CLAUDE.md` |
| c3 | `AGENTS.md`, `CLAUDE.md` con `@AGENTS.md` | **Sí** | `CLAUDE.md` |
| c4 | `AGENTS.md`, `CLAUDE.local.md` | **No** | `CLAUDE.local.md` |
| c5 | `AGENTS.md`, `CLAUDE.md` sin import, `CLAUDE.local.md` | **No** | `CLAUDE.md`, `CLAUDE.local.md` |
| c6 | `AGENTS.md`, `CLAUDE.md` con `@AGENTS.md`, `CLAUDE.local.md` | **Sí** | `CLAUDE.md`, `CLAUDE.local.md` |
| c7 | `AGENTS.md`, `CLAUDE.md` con `@./AGENTS.md` | **Sí** | `CLAUDE.md` |
| c8 | `AGENTS.md`, `.claude/CLAUDE.md` con `@../AGENTS.md` | **Sí** | `.claude/CLAUDE.md` |
| c9 | `AGENTS.md`, `.claude/CLAUDE.md` sin import | **No** | `.claude/CLAUDE.md` |
| c10 | c9 más `CLAUDE.md` con `@AGENTS.md` | **Sí** | `CLAUDE.md`, `.claude/CLAUDE.md` |
| c11 | `CLAUDE.md` en la carpeta padre; el repo hijo (con su `git init`) solo tiene `AGENTS.md` | **No** | `CLAUDE.md` del padre |

`c1` y `c2` se repitieron con el mismo resultado. El log de depuración de `c1` confirma la vía: `[cc-plugin-agents-md] no CLAUDE.md found; AGENTS.md loaded: ...\repos\c1\AGENTS.md`. La lectura de `AGENTS.md` la hace un plugin integrado (`agents-md@builtin`) que admite opciones de usuario; se probó con las opciones por defecto.

### Codex CLI 0.177.4

`codex debug prompt-input` y `codex exec` coincidieron en todos los escenarios.

| Id | Ficheros del repo | Observado |
|---|---|---|
| x0 | solo `NOTAS.md` (control) | `NONE` |
| x1 | `AGENTS.md`, `CLAUDE.md` | solo el canario de `AGENTS.md` |
| x2 | solo `CLAUDE.md` | `NONE`: ignora `CLAUDE.md` |
| x3 | `AGENTS.md` con la línea `@EXTRA.md`, `EXTRA.md` | solo el canario de `AGENTS.md`; `@EXTRA.md` llega como texto literal, sin expandir |
| x4 | `AGENTS.md` de 49152 bytes (LF, ASCII) | incluye exactamente los primeros 32768 bytes. Canarios en 0, 16384 y 32720-32768: presentes. En 32768-32815 y 45000: ausentes |
| x5 | `AGENTS.md`, `AGENTS.override.md` | solo el canario del override: `AGENTS.md` no se carga |
| x6 | `AGENTS.md` de 20480 bytes y `sub/AGENTS.md` de 20480, sesión en `sub/` | la raíz entra entera y `sub/` solo 12288 bytes: el límite de 32 KiB es acumulado |

Al truncar, la sesión real avisa (`codex exec --json`, item de tipo `error`):

```text
Loaded only 32768 of 49152 bytes from `...\repos\x4\AGENTS.md` in environment `local` under the 32768-byte project instruction budget. Trim your project instructions to fit the budget. If you need to keep them all, increase `project_doc_max_bytes`.
```

En el texto que recibe el modelo no se vio ninguna marca de truncado.

### Contraste con las Assumptions

| Assumption | Resultado |
|---|---|
| Claude Code lee `AGENTS.md` solo si no hay `CLAUDE.md` ni `CLAUDE.local.md` | Confirmado en 2.1.346 (c1, c2, c4, c5). También lo impiden `.claude/CLAUDE.md` (c9) y un `CLAUDE.md` en una carpeta superior (c11) |
| Desde la versión 2.1.277 | **No verificado**: solo se probó 2.1.346 |
| `@AGENTS.md` carga el fichero | Confirmado (c3, c6; variantes de FR-009 en c7, c8) |
| Codex ignora `CLAUDE.md` | Confirmado (x1, x2) |
| Codex no expande `@` | Confirmado (x3) |
| Codex trunca a 32 KiB | Confirmado (x4), con límite acumulado (x6) |

### Hallazgos que afectan al diseño

1. **`.claude/CLAUDE.md` sin import y sin `CLAUDE.md` en la raíz (c9, c10).** La letra de FR-009 ("crearlo sin preguntar si no existe") lleva a crear `CLAUDE.md` con el import, y con ello Claude pasa a cargar todo `AGENTS.md` sin el aviso ni la pregunta que se exigen cuando ya hay un `CLAUDE.md`. Conviene decidir si ese caso pregunta.
2. **Bloque al final de un `AGENTS.md` grande (x4, x6).** Si el fichero, ya con el bloque añadido, pasa de 32768 bytes, Codex recorta el final, que es donde va el bloque. El aviso de FR-011 debería medir el tamaño resultante y decir que el bloque puede no cargarse.
3. **`CLAUDE.md` en una carpeta superior (c11).** Impide la lectura directa de `AGENTS.md`. No se probó el repo hijo con su propio import en esa situación.

### Límites

- Solo sesiones no interactivas (`claude -p`, `codex exec`); no se probó la interfaz interactiva.
- Los ficheros de prueba usaban LF sin BOM; no se probó la carga con CRLF o BOM.
- `project_doc_max_bytes` no se cambió; no se probó otro valor.
- **Para T10:** Claude Code 2.1.346 no carga ficheros de instrucciones situados en un scratchpad de sesión. El primer intento, en `...\claude\s\<id>\scratchpad\t01\repos\c3`, respondió `NONE` y el log decía `[CLAUDE.md] not loading ... is in a session's scratchpad`. Los repos de prueba de carga deben crearse fuera; aquí se usó `%TEMP%\aisy-t01`, borrado al terminar.

Las salidas en bruto (JSONL, logs y canarios) quedan temporalmente en `<scratchpad de la sesión>\t01\`; no forman parte del repositorio.

## T09 · Comprobaciones estáticas

Fecha: 2026-12-14. Windows PowerShell 5.1.26100.10248 (Desktop), `powershell.exe`. HEAD `dc21c14`, `origin/main` `0c2fd1e` (referencia local, sin `fetch`).

### Sobre la rama

| Orden | Exit | Salida |
|---|---|---|
| `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` | 0 | `OK: 59 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils; instructions source and installer steps verified.` |
| `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` | 0 | `OK: 15 catalog skills use aisy-prefixed destinations, launchers, and public commands.` |
| `git diff --check origin/main HEAD` | 0 | sin salida |

### Marcador roto en copias desechables

Cada caso usa una copia propia de `.github`, `ai-toolkit`, `catalog.yaml`, `setup-ai.md` y `setup-other.md` en `<scratchpad>/t09/copies/<caso>/`. Solo se muta `ai-toolkit/instructions/agents-block.md` y se ejecuta el `verify-aisy-install-matrix.ps1` de la copia con la misma orden. Guion: `<scratchpad>/t09/scripts/mutate.ps1`.

| Caso | Mutación | Exit | Mensaje |
|---|---|---|---|
| control | ninguna | 0 | `OK` |
| sin-end | se borra la línea `end` | 1 | `must mention aisy-toolkit:end exactly once` |
| sin-begin | se borra la línea `begin` | 1 | `must mention aisy-toolkit:begin exactly once` |
| end-mal-escrito | `-->` pasa a `->` en `end` | 1 | `must have the aisy-toolkit:end marker alone on its last line` |
| end-duplicado | segunda línea `end` | 1 | `must mention aisy-toolkit:end exactly once` |
| end-no-ultima | texto después de `end` | 1 | `must have the aisy-toolkit:end marker alone on its last line` |
| cita-en-texto | `aisy-toolkit:begin` citado en el título | 1 | `must mention aisy-toolkit:begin exactly once` |
| control-crlf | toda la fuente a CRLF | 0 | `OK` (tolerancia a CRLF esperada) |

Límites: comprobaciones estáticas; no prueban el comportamiento del instalador (T10). `verify-observability.ps1` no se ejecutó (fuera del alcance de T09).
