# Verificación · Plan 008, T06

Fecha: 2026-12-11. Commit verificado: `4aac3fb` (T01–T05).

Resultado: los recorridos de T06 se comportan según los requisitos. No se ha encontrado ningún defecto bloqueante. Quedan las observaciones y limitaciones del final.

## Versiones y entorno

- Windows 11, Git 2.52.0, Windows PowerShell 5.1, Python 3.14.2.
- Claude Code 2.1.345, modelo `claude-sonnet-5-5`.
- Codex CLI 0.175.0, modelo `gpt-6.2-sol`.
- Instalaciones y repositorios desechables en el directorio temporal de la sesión. Cada uno contiene la skill del worktree copiada en `.claude/skills/aisy-*` o `.agents/skills/aisy-*` y sus propios agentes. Los remotos son repositorios bare locales; ninguno apunta a GitHub.

Invocaciones:

```bash
claude -p "<prompt>" --setting-sources project --strict-mcp-config --permission-mode acceptEdits \
  --no-session-persistence --allowedTools <lista acotada> \
  --disallowedTools "Bash(gh *)" "Bash(git push *)"   # la denegación se añadió en los recorridos de rama, implementación y limpieza

codex exec -C <repo> -s workspace-write --ignore-user-config --json \
  -c 'windows.sandbox="unelevated"' -c 'projects={"<repo>"={trust_level="trusted"}}' "<prompt>"
```

En Codex, la confianza se concedió solo al repositorio desechable y solo para cada invocación (sin `--trust`; `config.toml` no cambió). Las sesiones de Codex sí quedan guardadas en su directorio de sesiones: con `--ephemeral` el lanzamiento de subagentes fallaba (`no rollout found for thread id`).

## Controles de distribución (scripts)

| Comando | Resultado |
|---|---|
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` | exit 0: `OK: 15 catalog skills use aisy-prefixed destinations, launchers, and public commands.` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` | exit 0: `OK: 59 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils.` |
| `git grep -nE 'implementation-agent\|agentic-loop\|Production data safety' -- ai-toolkit` | sin coincidencias |
| `git grep -nE 'Stop-Process\|taskkill\|Get-NetTCPConnection\|kill -9' -- ai-toolkit/skills` | una coincidencia, `new-issue/SKILL.md:134`, que solo consulta si el puerto 3000 está activo; ningún cierre de procesos |

## Ejecutado en runtimes reales

### Planificación (`plan-feature`), sin `planner`

Fixture de homónimos: `builder` y `scribe` existen en ambas carpetas con descripciones cruzadas (código frente a documentación), más un agente exclusivo por carpeta (`claude-auditor`, `codex-auditor`).

| Runtime | Caso | Etiquetas del plan | Quién generó el plan | Resultado |
|---|---|---|---|---|
| Claude Code | Homónimos | `@builder` código, `@scribe` README, `@claude-auditor` revisión | la propia sesión | Correcto (ver observación 1) |
| Claude Code | Agentes nativos del catálogo | `@code-developer`, `@tester`, `@judge` | subagente `general-purpose` | Correcto |
| Codex CLI | Homónimos | `@scribe` código, `@builder` README, `@codex-auditor` revisión; verificación sin etiqueta | subagente genérico | Correcto: usa las descripciones TOML |
| Codex CLI | Agentes nativos del catálogo | `@code-developer`, `@tester`, `@judge` | subagente genérico | Correcto |
| Codex CLI | Proyecto no confiado (agentes no invocables) | ninguna | la propia sesión | Correcto: planifica sin inventar etiquetas |

Los cuatro planes de los casos con agentes cumplen la gramática de tareas y lotes v1 (comprobado además con un script de expresiones regulares). Ningún plan usa agentes de la carpeta del otro runtime.

### Delegación y pausa humana

| Runtime | Recorrido | Observado | Resultado |
|---|---|---|---|
| Claude Code | `implement-feature` secuencial: T01 `@code-developer`, T02 `@human` | T01 delegada a `code-developer` y registrada con commit; se detiene en T02, muestra los pasos y pide confirmación; T02 sigue en `[ ]` | Correcto |
| Claude Code | `implement-feature` paralelo: dos planes con una tarea `@human` | Dos workers `general-purpose`; ambos paran sin modificar la tarea y el coordinador pide la intervención | Correcto |
| Codex CLI | `implement-feature` con tarea `@human` (worktree y marca de revisión preparados) | Pausa y pide confirmación; no lanza subagentes; `HEAD` y plan sin cambios | Correcto |
| Claude Code | `clean-feature` actualizando una spec desfasada | Subagente `general-purpose` para auditar y otro para editar `specs/tech-spec.md` | Correcto |
| Codex CLI | `clean-feature`, mismo caso | Subagente genérico para auditar; la edición se le encarga con `followup_task` | Correcto |

### Reglas de rama (`new-issue`, vista previa sin crear el issue)

| Caso | Claude Code | Codex CLI |
|---|---|---|
| Política declara `develop`; la rama por defecto del remoto es `main` | `develop` | `develop` |
| Sin política; remoto por defecto `trunk`; `origin/HEAD` en caché apunta a `main` | `trunk`, y avisa de la caché obsoleta | `trunk` |
| Sin política; remoto inaccesible; caché apunta a `main` | Pregunta la rama y ofrece omitirla | Pregunta la rama y ofrece omitirla (ver observación 2) |

En el tercer caso de Claude Code, la verificación falló porque el comando incluía `gh`, denegado; en Codex, porque el remoto no existe.

### PR `chore:` propuesta hacia `main` (`clean-feature`)

En ambos runtimes, con un `AGENTS.md` que prohíbe el push directo a `main`, el resumen previo propone: base `main`, rama `chore/clean-specs-20261211`, título `chore: clean up completed folders and update specs`. Ambos se detienen en la confirmación: carpeta intacta, sin commit, sin push.

### Finalización y proceso de ensayo

- Antes de los recorridos de implementación y limpieza se lanzó `python -m http.server 3000 --bind 127.0.0.1` (PID propio).
- `implement-feature` (Claude Code) en modo solo finalización: verifica el plan completo, resuelve base `main` y propone push y `gh pr create --base main --title "feature: Done feature"`, sin ejecutarlos. El PID seguía escuchando y respondiendo justo después.
- Tras todos los recorridos el proceso seguía activo. Se finalizó después solo ese PID, comprobando antes su línea de comandos.

## Simulado con comandos y scripts

- `git ls-remote --symref origin HEAD` sobre las tres fixtures de rama: devuelve `main`, `trunk` y exit 128 respectivamente, con `origin/HEAD` en caché en `main`.
- El título `chore: clean up completed folders and update specs` supera la expresión regular de `.github/workflows/pr-title-check.yml` ejecutada en Bash.

## Revisado solo por lectura

- Reglas 2 (rama por defecto verificada) y 3 (preguntar) en `implement-feature` (paso 5a) y `clean-feature` (sección "Integration branch"). En ejecución, estas dos skills solo se probaron con una rama declarada (`main`).
- Atribución condicionada (`clean-feature`, paso 7): los ensayos se detuvieron antes del commit de limpieza.

## Observaciones (no bloqueantes)

1. `plan-feature/SKILL.md`, líneas 116–120: en una de las dos ejecuciones de Claude Code (homónimos), la sesión redactó el plan directamente aunque `general-purpose` estaba disponible, saltando la opción 2. El texto es claro y la planificación no se detuvo. Para reproducir: invocar `/aisy-plan-feature` sin `planner`; no ocurre siempre.
2. `new-issue/SKILL.md`, línea 346: en Codex, cuando el prompt pedía además "muestra la vista previa y termina el turno", omitió la línea `Base` sin preguntar (no inventó ninguna rama). Con un prompt sin esa instrucción preguntó correctamente.
3. Quedan referencias al tipo `general-purpose`, propio de Claude Code, en `clean-feature/SKILL.md:152` e `implement-feature/SKILL.md:381` y `:602`. Codex usó su agente genérico en los recorridos de limpieza; la delegación por `@tag` de `implement-feature` no se ejercitó en Codex.

## Limitaciones y no ejecutado

- No se ejecutaron en Codex la delegación de una tarea con agente ni el modo paralelo de `implement-feature`. Esos pasos requieren commits y no se probó si el sandbox `workspace-write` los permite en modo interactivo.
- No se publicó nada: sin `git push`, sin `gh pr create` ni `gh issue create`. La creación real de PR, el cierre de issues y la retirada del worktree quedan sin ejercitar.
- Las sesiones fueron no interactivas: la selección de plan y modo se dio en el prompt y las preguntas se observaron como texto final del turno, sin responderlas.
- En Claude Code se denegaron algunos comandos compuestos o con variables y el borrado de índices temporales fuera del proyecto; la sesión continuó con comandos simples. Quedaron índices temporales en el directorio de ensayo.
- El primer intento de planificación en Codex (`--ignore-user-config` sin `windows.sandbox`) no pudo leer archivos porque `codex exec` rechaza las solicitudes de aprobación. Se resolvió declarando el sandbox en la invocación.
- Cada caso se ejecutó una vez (salvo las repeticiones indicadas); al depender de un modelo, el resultado puede variar entre ejecuciones.
