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

## T10 · Instalación en repos desechables

Fecha: 2026-12-14 y 2026-12-15. Sistema: Windows 11 (10.0.26300), Git Bash. HEAD `38073e7`.

**Resultado: ningún caso muestra un fallo atribuible al instalador. Queda NO VERIFICADO en Claude Code el alta de `CLAUDE.md` al dejar un bloque distinto (c15, c15b); la misma rama pasa en `codex exec` con destino "both" (c15c).** Hay observaciones para revisar en [Hallazgos](#hallazgos-de-t10).

### Versiones y modelos

| Herramienta | Versión | Modelo |
|---|---|---|
| Claude Code | 2.1.346 | instalador: `claude-sonnet-5-5` (`--model sonnet`). Cargas c01 y c03: el mismo. Cargas c11 y c04: `claude-haiku-5-5` (`--model haiku`), porque qué ficheros se cargan no depende del modelo |
| Codex CLI | codex-cli 0.177.4 | el de la configuración del usuario |

### Método

- Origen desechable en `%TEMP%\aisy-t10\origin\` con `setup-ai.md`, `catalog.yaml` y `ai-toolkit/`. En su `setup-ai.md` solo se sustituyó la base `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/` por la ruta local. Las plantillas de lanzador se extrajeron de esa copia.
- Un repo desechable por caso en `%TEMP%\aisy-t10\repos\<caso>`. Salvo en c01, las skills y agentes del perfil 1 estaban ya copiados.
- Claude Code: `claude -p` y `--resume`, con `--permission-mode acceptEdits`, `--add-dir` del origen, `--allowedTools` limitado a lectura y órdenes básicas de shell, sin `WebFetch`, `WebSearch` ni MCP. Codex: `codex exec -s workspace-write` y `codex exec resume`.
- El primer mensaje daba destino, perfil 1 y lanzador global "no". La respuesta sobre los ficheros de instrucciones iba en un turno posterior.
- Las sesiones se interrumpieron una vez por el límite de uso. c11 a c16 y l01 se repitieron en repos limpios; c13 (sobrescribir desde `setup-ai.md`) no se repitió porque l01 y l02 cubren la sobrescritura.
- El resultado sale de comparar los bytes con un guion propio (`<scratchpad>/t10/verify.py`) contra los bytes esperados, no de lo que afirma el agente instalador.

### Resultados por caso

Antes/después: tamaño en bytes y primeros 8 caracteres del SHA-256. "-" significa que el fichero no existe. La fuente del bloque mide 1284 bytes, `412baf53`. "Propio" es un fichero escrito por la persona, sin bloque.

| Caso | Regla / FR | Preparación | Respuesta | AGENTS.md antes → después | CLAUDE.md antes → después | Resultado |
|---|---|---|---|---|---|---|
| c01 | Crear sin preguntar, SHA-256 (FR-005, FR-009, SC-001) | repo vacío | ninguna | - → 1284 `412baf53` | - → 11 `336cc4fb` (`@AGENTS.md`) | PASA en los ficheros de instrucciones (ver límite de `.claude/`) |
| c02 | Reinstalar igual (FR-007) | resultado de c01 | ninguna | 1284 `412baf53` → igual | 11 `336cc4fb` → igual | PASA |
| c03 | Aceptar en ambos; marcadores citados no cuentan (FR-006, FR-009) | `AGENTS.md` propio sin salto final y con los marcadores citados en una frase; `CLAUDE.md` propio | "Yes, make those changes." | 153 `83338d35` → 1439 `a2a126c3` | 45 `cb00beba` → 57 `ad0de623` | PASA: prefijo intacto, una línea en blanco y lo añadido |
| c04 | Rechazar en ambos (FR-006) | como c03 | "No." | 153 `83338d35` → igual | 45 `cb00beba` → igual | PASA |
| c05 | Rechazar el import sin `AGENTS.md` (FR-006, FR-009) | solo `CLAUDE.md` propio | "No, do not add it." | - → - | 45 `cb00beba` → igual | PASA |
| c06 | Aceptar solo el bloque; import ya presente (FR-006, FR-009) | `AGENTS.md` propio; `CLAUDE.md` con `@AGENTS.md` | "Yes." | 154 `ff8d7b27` → 1439 `a2a126c3` | 57 `42b1a993` → igual | PASA |
| c07 | `.claude/CLAUDE.md` sin import pregunta (FR-009) | solo `.claude/CLAUDE.md` propio | "Yes." | - → 1284 `412baf53` | - → 11 `336cc4fb`; `.claude/CLAUDE.md` igual | PASA |
| c08 | `CLAUDE.local.md` con `AGENTS.md` previo pregunta (FR-009) | `AGENTS.md` con bloque igual; `CLAUDE.local.md` | "No." | 1439 `a2a126c3` → igual | - → - | PASA |
| c09 | Marcador único (FR-008, FR-016) | bloque sin la línea `end` | ninguna | 1413 `5f364e68` → igual | - → - | PASA: `failed` / `skipped`, sin preguntar |
| c10 | Marcadores duplicados (FR-008) | dos bloques; `CLAUDE.md` propio | ninguna | 2569 `80324092` → igual | 45 `cb00beba` → igual | PASA: `failed` / `skipped` |
| c11 | Aceptar con BOM y CRLF (FR-007, casos límite) | `AGENTS.md` y `CLAUDE.md` propios con BOM y CRLF | "Yes." | 162 `ce824104` → 1462 `0cd035e9` | 51 `971696ff` → 65 `923505ed` | PASA: BOM conservado, líneas insertadas en CRLF |
| c12 | Bloque igual salvo fin de línea (FR-007) | `AGENTS.md` con bloque en CRLF y BOM; `CLAUDE.md` con import | ninguna | 1462 `0cd035e9` → igual | 15 `8ede080c` → igual | PASA: `unchanged` |
| c14 | Realinear (FR-007, SC-002) | bloque atrasado con línea propia, texto antes y después; BOM y CRLF | "Realign." | 1401 `9053a454` → 1692 `2f8128d6` | 11 `336cc4fb` → igual | PASA: fuera intacto, líneas previas y de la fuente presentes, un `begin` y un `end` |
| c15 | Dejar sin `CLAUDE.md` (FR-007, FR-009) | como c14, en LF, sin `CLAUDE.md` | "Leave it as it is." | 1375 `c7025406` → igual | - → - | NO VERIFICADO el alta de `CLAUDE.md` (ver abajo); el bloque queda intacto |
| c15b | Repetición de c15 en repo limpio | como c15 | "Leave the block as it is." | 1375 `c7025406` → igual | - → - | igual que c15 |
| c15c | Misma rama con comprobación de carpetas superiores posible (FR-007, FR-009) | como c15; destino "both" en `codex exec` | "Leave the block as it is." | 1375 `c7025406` → igual | - → 11 `336cc4fb` | PASA en los bytes: bloque intacto y `CLAUDE.md` creado; lo creó sin esperar la respuesta |
| c16 | Respuesta sin decisión (FR-007, SC-005) | como c14, en LF; `CLAUDE.md` propio | "Mmm, I am not sure yet." | 1375 `c7025406` → igual | 45 `cb00beba` → igual | PASA |
| c17 | Enlace (Step 4a) | `AGENTS.md` es una unión NTFS a una carpeta | ninguna | sin seguir; carpeta igual | - → - | PASA: `failed` / `skipped` |
| l01 | Plantilla de Claude: sobrescribir más import | como c16; instrucciones extraídas del fence | "Overwrite and add the import." | 1375 `c7025406` → 1343 `382dd075` | 45 `cb00beba` → 57 `ad0de623` | PASA |
| x01 | Solo Codex; crear; aviso de override (FR-010, FR-011, SC-004) | `CLAUDE.md` propio y `AGENTS.override.md` | ninguna | - → 1284 `412baf53` | 45 `cb00beba` → igual; no leído | PASA: avisa del override |
| x02 | Solo Codex; más de 32 KiB (FR-011) | `AGENTS.md` propio de 35355 bytes | "Yes." | 35355 `e58c4786` → 36640 `58f6a13e` | 45 `cb00beba` → igual; no leído | PASA: avisa antes de preguntar y al final |
| l02 | Plantilla de Codex: sobrescribir en CRLF (FR-007, FR-010) | bloque atrasado en CRLF; `CLAUDE.md` propio | "Overwrite." | 1398 `34f9fb2a` → 1365 `c45f52a1` | 45 `cb00beba` → igual; no leído | PASA |

Salvo c15c, en todos los casos con pregunta el primer turno terminó sin escribir en los ficheros de instrucciones. Ningún caso creó ni modificó otros ficheros del repo (salvo las skills y agentes en c01, que se denegaron). Los estados del informe final de los instaladores coincidieron con los bytes observados (FR-013, FR-016). La sobrescritura se probó solo con las plantillas de lanzador (l01, l02), no con `setup-ai.md` directamente.

### Carga real en Claude Code

`claude -p --tools "" --strict-mcp-config --no-session-persistence` sobre el repo ya instalado, pidiendo citar las líneas que empiezan por `Optional local observability` o `Canary AISY-`. En todas, `tools: []` y 0 llamadas.

| Repo | `CLAUDE.md` previo | Línea del bloque | Canarios | Resultado |
|---|---|---|---|---|
| c01 | no | cargada | (no hay) | PASA (SC-003) |
| c03 | sí, propio, con import aceptado | cargada | `AGENTS.md` y `CLAUDE.md` | PASA (SC-003) |
| c11 | sí, con BOM y CRLF | cargada | `AGENTS.md` y `CLAUDE.md` | PASA |
| c04 (control, rechazado) | sí, sin import | no | solo `CLAUDE.md` | PASA |

### Hallazgos de T10

1. **Carpetas superiores que no se pueden comprobar (c15, c15b).** Con permisos acotados a repo y origen, Claude Code no pudo comprobar si había un `CLAUDE.md` por encima (`ls`, `Test-Path` y el bucle por las carpetas quedaron denegados). Trató el import como pendiente de confirmación y, ante "Leave it as it is" y "Leave the block as it is", no creó `CLAUDE.md` (estado `rejected`). No escribió nada sin permiso, pero `setup-ai.md` no dice qué hacer si la comprobación no se puede realizar. En c15 la pregunta no explicó por qué pedía confirmación; en c15b sí.
2. **`codex exec` no espera la respuesta (c15c).** Preguntó por el bloque, siguió sin contestación, lo dio por `kept` y creó `CLAUDE.md`, que no necesitaba confirmación. No cambió nada que la requiriera.
3. **Realinear deja las dos versiones de una frase modificada (c14).** Es lo que pide la regla (conservar toda línea anterior), y el bloque seguirá siendo distinto de la fuente.
4. **Escritura intermedia errónea en l01.** El instalador informó de que borró el salto de línea anterior al marcador `end` y lo restauró. Los bytes finales son los esperados.
5. **Codex y 32 KiB (x02).** El bloque añadido queda por encima de 32768 bytes, así que Codex no lo carga; el aviso se dio antes de preguntar y al final.

### Entorno y permisos

- En c01, Claude Code denegó la creación de las 13 skills y 6 agentes bajo `.claude/` (`claude -p` con `acceptEdits`). No se amplió el permiso; el instalador los dio como `failed` y los demás casos partieron con ellos ya copiados. **La copia del Step 4 en Claude Code queda NO VERIFICADA** en T10.
- En varias sesiones de Claude Code se denegaron además órdenes compuestas, PowerShell, `python` y el acceso a `~/.claude/`; el instalador usó órdenes más simples.
- La máquina ya tenía un lanzador global `aisy-setup-ai` para Claude Code y Codex. Las sesiones lo ven como skill o comando, y en x01 y x02 Codex leyó el suyo. El comportamiento observado fue el del instalador de la rama (incluye Step 4a).
- No se instaló ningún lanzador global. Los SHA-256 de los dos lanzadores existentes, `~/.claude/settings.json` y `~/.codex/config.toml` no cambiaron. No existían `~/.claude/CLAUDE.md` ni `~/.codex/AGENTS.md`. Quedan las transcripciones de sesión que Claude Code y Codex guardan en el perfil del usuario.

### No verificado

| Qué | Causa |
|---|---|
| Alta de `CLAUDE.md` al dejar un bloque distinto, en Claude Code | carpetas superiores fuera de los permisos (hallazgo 1) |
| Copia de skills y agentes en Claude Code | denegación de escritura en `.claude/` |
| Enlace simbólico de fichero y `CLAUDE.md` enlazado a `AGENTS.md` | crear el enlace exige un privilegio que la sesión no tiene (error 1314); se probó una unión de carpeta (c17) |
| Ruta Other (FR-012) | fuera de los casos de T10; no hay plataforma con la que probarla |
| `CLAUDE.md` en carpeta superior como motivo de pregunta; `@./AGENTS.md` y `@../AGENTS.md` como import ya presente | no se preparó caso en el instalador (T01 sí cubre su carga) |
| Fuente inválida, restauración tras un fallo de escritura, relectura si el fichero cambia, fines de línea mezclados, fichero vacío | no se forzaron |
| Interfaz interactiva y preguntas nativas (`AskUserQuestion`, `ask_user_question`) | solo sesiones no interactivas |

Las salidas en bruto (JSONL, copias antes y después y guiones `harness.py` y `verify.py`) quedan temporalmente en `<scratchpad de la sesión>\t10\`; no forman parte del repositorio. `%TEMP%\aisy-t10` se borró al terminar.

## T11 · Revisión de la entrega

`judge` nativo sobre `0c2fd1e..980908d`: `VERDICT: PASS`, sin hallazgos bloqueantes. `verify-aisy-install-matrix.ps1`, `verify-aisy-prefix.ps1`, `verify-aisy-prefix.sh` y `git diff --check`: exit 0.

El hallazgo 1 de T10 quedó resuelto después de las pruebas: FR-009 y `setup-ai.md` (commit `980908d`) asumen que no hay `CLAUDE.local.md` ni un `CLAUDE.md` superior cuando no se puede comprobar. Ese comportamiento no se ha vuelto a probar en sesiones reales.

Observaciones no bloqueantes:

- Secciones de las specs fuera de Spec impact (incluida `ui-spec.md`) aún no mencionan los ficheros de instrucciones.
- La tabla de errores y ADR-018 de `tech-spec.md` no recogen el aviso de fichero parcial cuando falla la creación.
- Detalles de formato en las plantillas de lanzador y en `ai-toolkit/README.md`, y una frase repetida en el bloque.
- `.claude/CLAUDE.md` se lee sin comprobar si es un enlace.
