# Exponer la ejecución de tareas de planes entre worktrees
Feature Branch: 20261215-exponer-la-ejecucion-de-tareas
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/86
Roadmap Item: F2.2

Created: 2026-12-15

Status: Draft

Input: User description: "Exponer el estado de ejecución de las tareas de los planes de My AIsy Toolkit para que herramientas externas, como un futuro addon de Herdr, puedan mostrar el progreso en tiempo real sin que el toolkit dependa de ellas ni de un proveedor concreto de agentes. Registro de ejecución ligero, opcional y propio del toolkit; el plan efectivo sigue siendo la fuente autoritativa de los estados persistidos; documentar el descubrimiento y la lectura de la copia efectiva del plan entre worktrees, rama y árbol principal; evaluar si conviene un estado en curso en el formato de plan o un dato de ejecución separado; conservar compatibilidad con planes v1."

## Principio de diseño

El toolkit no depende de ningún consumidor: el consumidor (por ejemplo un plugin de Herdr) es un add-on. Quien usa el toolkit sin consumidor no percibe ningún cambio: no hay escrituras, mensajes, preguntas ni permisos nuevos. Cuando un consumidor se activa, crea el directorio de suscripción y queda conectado desde el siguiente inicio de tarea, sin modificar skills, ajustes ni hooks del toolkit.

## User Scenarios & Testing (mandatory)

### User Story 1 - Ver qué tarea se está ejecutando ahora (Priority: P1)

Una herramienta externa (o una persona) quiere saber qué tarea `Txx` de qué plan está en ejecución, y cuándo empezó y terminó, aunque el plan se ejecute en un worktree distinto del checkout principal.

Why this priority: es el valor central de la issue. Hoy el plan solo distingue pendiente, completada, bloqueada u omitida, y el plan del árbol principal puede estar desactualizado durante la ejecución.

Independent Test: con la suscripción creada, ejecutar una tarea de un plan en un worktree y, desde el repositorio principal, descubrir y leer el registro para identificar el plan, la tarea y su inicio y resultado.

Acceptance Scenarios:

1. Given la suscripción activa y un plan en ejecución en un worktree, When el escritor del plan entrega una tarea a su ejecutor, Then queda registrado el inicio con plan, tarea `Txx`, número de ejecución y commit base.
2. Given una tarea en curso, When el escritor registra su resultado verificado en el plan (completada o bloqueada) o la detiene sin resultado, Then queda registrado el cierre de esa ejecución con su desenlace y se puede asociar a la misma tarea.
3. Given dos planes distintos ejecutándose a la vez en worktrees diferentes, When se lee el registro, Then las dos ejecuciones se identifican por separado sin mezclarse.

### User Story 2 - Distinguir actividad vigente de señales antiguas (Priority: P1)

Un consumidor necesita no presentar como actividad confirmada una señal obsoleta tras una interrupción o un fallo parcial entre el registro de ejecución y la escritura del plan.

Why this priority: sin esto, el consumidor muestra tareas "en curso" que ya no lo están, o se contradice con el plan.

Independent Test: simular una sesión interrumpida tras registrar el inicio y comprobar qué deriva un consumidor que aplica las reglas documentadas; simular un fallo entre el commit de resultado y el cierre.

Acceptance Scenarios:

1. Given una ejecución con inicio y sin cierre cuya vigencia no se puede confirmar, When un consumidor la lee, Then se presenta como "iniciada, sin confirmar" o "posiblemente interrumpida", nunca como confirmada.
2. Given una señal antigua en el registro, When se consulta el plan, Then el estado persistido del plan no cambia por esa señal.
3. Given un commit de resultado de la tarea posterior a la base de un inicio sin cierre, When un consumidor lo lee, Then deriva la ejecución como cerrada con el estado del plan en ese commit.

### User Story 3 - Cruzar la actividad con el plan efectivo (Priority: P2)

Quien consume el progreso quiere combinar la actividad en curso con el estado persistido del plan efectivo, usando la precedencia de lectura y la proyección JSONL ya publicadas en `ai-toolkit/README.md`, sin una segunda regla.

Why this priority: es necesario para presentar el estado completo, pero depende del contrato de User Story 1.

Independent Test: con un plan presente en worktree, rama y árbol principal, aplicar la "Reading precedence" existente y cruzar por (`plan`, `Txx`) con el registro; las tareas aparecen una sola vez.

Acceptance Scenarios:

1. Given un plan con copias en el worktree, la rama y el árbol principal, When un consumidor aplica la precedencia existente, Then lee la copia efectiva y cruza cada tarea con su actividad por (`plan`, `Txx`).
2. Given un worktree con el plan en progreso, When se sigue desde el contexto del repositorio principal, Then el progreso de ese plan es visible sin duplicar sus tareas.

### User Story 4 - Invisible sin consumidor y compatible (Priority: P1)

Quien usa el toolkit sin ningún consumidor, o con planes v1 existentes, no debe notar cambios ni depender de runtimes concretos.

Why this priority: es el principio rector de la feature; la integración no debe degradar ni alterar el flujo actual.

Independent Test: en un repositorio desechable sin suscripción, ejecutar un plan v1 y comprobar que no se crea nada bajo `.aisy/execution/` y que no hay mensajes, preguntas ni permisos nuevos.

Acceptance Scenarios:

1. Given un plan v1 existente y ninguna suscripción, When se ejecuta con `aisy-implement-feature`, Then funciona igual que antes, incluido el protocolo de validación y recuperación, y no se escribe ningún fichero del registro.
2. Given la suscripción activa y una escritura del registro que falla o se deniega, When continúa la ejecución, Then el resultado, los reintentos, los prompts, los códigos de salida y el status desatendido no cambian.
3. Given cualquier runtime, When se registra la ejecución, Then no se usa ninguna señal específica de Claude, Codex o Devin (hooks, PID, variables de entorno); solo la creación de ficheros con la herramienta nativa.

## Edge Cases

- Se reintenta una tarea: el reintento pertenece a la misma ejecución y no emite eventos nuevos.
- Una sesión muere, se mata o agota su tiempo tras registrar el inicio: no hay cierre. El consumidor la deriva como cerrada si hay commit de resultado del `Txx` tras su base, obsoleta si el worktree ya no existe o su HEAD se ha movido, y "posiblemente interrumpida" pasado el tiempo máximo.
- La recuperación commitea un resultado pendiente sin redespachar: no emite eventos. El commit de resultado cierra por derivación la ejecución anterior.
- El escritor se detiene para revisión tras el inicio: emite el cierre `stopped` y el plan no cambia.
- Una tarea `@human` en modo secuencial emite inicio y cierre; en modo paralelo o desatendido no emite eventos y la espera a una persona se deriva del plan.
- Rondas de revisión por lotes, judge y correcciones: no emiten eventos y se derivan de `progress.md` y Git. Que una corrección concreta esté en curso no es observable en v1.
- Tareas `[-]`, adopción de planes v0 migrados, import, finalización y limpieza: no emiten eventos.
- Dos ejecuciones abiertas del mismo plan (viola ADR-013): se presentan como conflicto incierto y ninguna se confirma.
- El registro no se puede escribir (sandbox, permisos o ruta ya versionada en el repositorio): el registro se desactiva en silencio para el resto de la sesión.
- Worktree fuera del directorio de trabajo de la sesión: queda sin registro; se documenta como limitación.
- Sin Git o sin worktrees (issue #81): fuera de alcance; sin git-common-dir no se emite nada y no se avisa.
- Fichero del registro leído a medio escribir: el consumidor lo trata como aún no visible y lo relee en el siguiente sondeo.

## Requirements (mandatory)

### Functional Requirements

- FR-001: System MUST definir un registro de ejecución ligero y propio del toolkit, escrito exclusivamente por el escritor del plan (ADR-013), que registre el inicio y el cierre de la ejecución de una tarea. Los subagentes de tarea y el judge no reciben ninguna instrucción nueva.
- FR-002: System MUST identificar cada ejecución por plan, tarea `Txx` y número de ejecución `exec` por plan; la identidad de proyecto es el clon (directorio Git común) y la del worktree su ruta en `git worktree list`. Dos planes concurrentes siempre están en worktrees distintos.
- FR-003: System MUST mantener `plan.md` (gramática v1, `aisy_plan: 1`) y `progress.md` como fuente autoritativa de los estados persistidos. No se añade ningún estado "en curso" al formato de plan: la actividad es un dato de ejecución separado que nunca modifica ni sustituye esos estados.
- FR-004: System MUST NOT usar latido (heartbeat). El consumidor deriva la vigencia con reglas documentadas y verificables contra Git y el plan efectivo: cerrada si hay cierre o commit de resultado del `Txx` tras la base; superada si hay un inicio posterior del mismo plan; obsoleta si el worktree no existe, no tiene la rama del plan, su HEAD difiere de la base o la tarea ya está `[x]` o `[-]`; "iniciada, sin confirmar" en otro caso, salvo que el consumidor aporte su propia señal de vida; "posiblemente interrumpida" pasado un tiempo máximo configurable por el consumidor. El plan prevalece ante cualquier discrepancia.
- FR-005: System MUST definir el ciclo de vida de una ejecución como un inicio, emitido por el escritor justo antes de entregar la tarea a su ejecutor (Step 4b, o 4a-bis para `@human` en modo secuencial), y como mucho un cierre con `outcome` `completed` o `blocked`, emitido solo después del commit de resultado verificado (Step 4d), o `stopped`, emitido cuando el escritor termina sin commit de resultado tras un inicio. No se emiten cierres sin inicio ni eventos para reintentos, recuperación, revisión de lotes, tareas `[-]` ni interrupciones. En modo paralelo emite cada worker para su plan y el coordinador no emite; en desatendido emite la sesión, no el runner.
- FR-006: System MUST reutilizar la "Reading precedence" y la "JSONL projection" publicadas en `ai-toolkit/README.md`, precisándolas solo si hace falta, y documentar el cruce entre la proyección y la actividad por (`plan`, `Txx`). No se define una segunda regla de precedencia.
- FR-007: System MUST documentar en `ai-toolkit/README.md`, como contrato versionado, la identidad, el contenido del inicio y del cierre, la ubicación y el formato, los puntos exactos de emisión en `aisy-implement-feature`, los casos que no emiten y su derivación, la deduplicación por (`plan`, `exec`) (gana el primer cierre), y la separación respecto a `plan.md` y `progress.md`.
- FR-008: System MUST emitir solo cuando exista el directorio de suscripción `<git-common-dir>/aisy/execution/`, que crea la persona o cualquier consumidor y cuyo borrado desactiva la emisión. El toolkit solo comprueba su existencia, nunca escribe ni lee dentro. En interactivo el escritor lo comprueba antes de cada escritura; en paralelo el coordinador pasa el resultado en el Worker prompt; en desatendido el runner comprueba el directorio antes de cada sesión y lo comunica con la línea `Registro de ejecución: activado` en el prompt. Sin suscripción no hay escrituras, mensajes, preguntas ni comandos visibles.
- FR-009: System MUST conservar la compatibilidad con los planes v1 y con el protocolo de validación y recuperación existente.
- FR-010: System MUST NOT presuponer señales específicas de Claude, Codex o Devin: emite solo creando ficheros con la herramienta nativa de cada runtime, sin hooks, PID, variables de entorno ni shell. System MUST verificar en sesión real Claude Code (interactivo y desatendido) y Codex CLI, y documentar las versiones verificadas y sus limitaciones. Devin queda fuera de alcance por no ser un target soportado.
- FR-011: System MUST aplicar fallo silencioso: un fallo o una denegación al escribir el registro no cambia el resultado, los reintentos, los prompts, los códigos de salida ni el status desatendido, y desactiva el registro para el resto de la sesión sin reintentar. La regla desatendida "a required permission is denied → blocked" excluye explícitamente las escrituras del registro. Ninguna skill lee el registro para decidir.
- FR-012: System MUST guardar el registro dentro del worktree de cada plan, en `<W>/.aisy/execution/<plan-id>/`, como ficheros JSON de una línea y escritura única por evento (`NNNN-start.json` y `NNNN-end.json`, con `NNNN` = `exec` y esquema `aisy_execution: 1`). El directorio se autoignora con `<W>/.aisy/execution/.gitignore` de contenido `*`, que el escritor crea antes que cualquier otro fichero; si `git ls-files -- .aisy` devuelve algo o el marcador existe con otro contenido, el registro se desactiva. System MUST NOT escribir bajo el directorio Git (protegido en Claude Code y de solo lectura en Codex `workspace-write`). Los ficheros son inmutables: nunca se sobrescriben, anexan, renombran ni borran por el escritor. La hora de cada evento es el mtime del fichero; el modelo no escribe marcas de tiempo. Los consumidores descubren la suscripción con `git rev-parse --path-format=absolute --git-common-dir` y los registros con `git worktree list --porcelain`, y toleran ficheros incompletos.
- FR-013: System MUST ligar la retención al worktree: el Step 5c exime solo `.aisy/execution` de la comprobación de ficheros ignorados (cualquier otro ignorado sigue impidiendo la retirada) y `git worktree remove` sin `--force` elimina los registros. El escritor nunca borra registros.
- FR-014: System MUST limitar el contenido del registro a identidad, estado y commits: sin prompts, respuestas, evidencias, títulos, descripciones ni texto libre. El motivo de `stopped` es un valor enumerado (`cause`). Se declara en el contrato.
- FR-015: System MUST cumplir estas reglas de diseño comprobables para mantenerse preparado para consumidores sin depender de ellos:
  - Ningún artefacto distribuible (`ai-toolkit/`, `catalog.yaml`) nombra a Herdr, aisy-tasker ni a ningún consumidor concreto; lo comprueba un `grep` en `verify.yml`.
  - Toda integración es un contrato publicado en `ai-toolkit/README.md` con su clave de versión; los lectores ignoran campos desconocidos; dentro de una versión solo se añade; un cambio incompatible exige versión nueva.
  - Activación por presencia, solo escritura y fallo silencioso (FR-008, FR-011).
  - Un único emisor por plan (FR-001).
  - El registro nunca aparece en `git status` de ningún worktree, nunca se commitea ni se publica, y las comprobaciones de 4a, 4c y 4d no cambian.
  - El registro va siempre detrás del estado autoritativo: el inicio tras las comprobaciones de 4a, el cierre tras el commit verificado de 4d.
  - Cada campo es verificable contra Git y el plan.
  - Nuevos puntos de ciclo de vida amplían este contrato; no abren canales nuevos.
  - El consumidor solo crea o borra el directorio de suscripción; nunca edita skills, ajustes ni hooks del toolkit.
- FR-016: System MUST incluir pruebas: un script de contrato en `.github/scripts/` ejecutado por `verify.yml` (fixtures del esquema; sin suscripción no se crea nada; con suscripción se crean los ficheros esperados; reconciliación con cierre ausente y commit posterior, tarea resuelta y worktree eliminado; dos planes concurrentes; exención de 5c limitada a `.aisy/execution`; grep de neutralidad nominal), `unittest` del runner para la línea de activación presente y ausente, y verificación en repositorio desechable por cada runtime obligatorio.

### Key Entities

- Suscripción: directorio `<git-common-dir>/aisy/execution/`, propiedad de la persona o del consumidor. Su presencia activa la emisión y su ausencia la desactiva; el toolkit solo comprueba si existe.
- Registro de ejecución: ficheros JSON inmutables en `<W>/.aisy/execution/<plan-id>/`. Cada ejecución `NNNN` tiene un `start` (`aisy_execution`, `kind: "task"`, `event`, `plan`, `exec`, `task`, `baseline` y opcionalmente `agent` y `mode`) y como mucho un `end` (los mismos campos de identidad, `outcome` ∈ {`completed`, `blocked`, `stopped`}, `commit` del resultado cuando es `completed` o `blocked`, y `cause` enumerado opcional con `stopped`). La marca de tiempo es el mtime del fichero. No contiene texto libre. Nunca se versiona ni se publica y desaparece al retirar el worktree.
- Plan efectivo: la copia autoritativa de `plan.md` resuelta por la "Reading precedence" existente.
- Consumidor: herramienta local externa (por ejemplo un plugin de Herdr) que crea la suscripción, lee el registro y el plan, y puede aportar su propia señal de vida; no es dependencia del toolkit.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Un consumidor puede identificar, para cualquier tarea en ejecución, su plan, su `Txx`, su inicio y su desenlace, incluso con planes concurrentes en worktrees distintos.
- SC-002: Una señal antigua o interrumpida nunca se presenta como actividad confirmada ni cambia el resultado del plan.
- SC-003: Sin suscripción, ejecutar un plan v1 no produce escrituras del registro ni interacciones adicionales, y los resultados son idénticos a los actuales.
- SC-004: Un tercero puede leer progreso y actividad con el contrato publicado, sin conocer detalles internos de un runtime concreto.
- SC-005: Las pruebas de FR-016 pasan en CI y la verificación en sesión real está documentada para Claude Code (interactivo y desatendido) y Codex CLI.

## Assumptions

- El consumidor principal previsto es un plugin de Herdr en diseño (`D:\00_WIP\2612_herdr-plugin`), pero el contrato no depende de él.
- Un solo escritor por plan (ADR-013) sigue vigente.
- La observabilidad local existente es opcional y no es un contrato fiable de identidad de tarea: los hooks de Claude Code y Codex no llevan el `Txx`.
- Claude Code protege `.git` (pide permiso en `default`/`acceptEdits`, deniega en `dontAsk`) y Codex `workspace-write` lo trata como solo lectura; por eso el registro vive en el worktree. Pendiente de confirmar en sesión real.
- F2.1 (#76) está alineada pero no es prerrequisito: F2.2 usa el subárea `aisy/` bajo el git-common-dir solo para la suscripción, sin depender de que la observabilidad esté activada ni de Windows o PowerShell. Opcionalmente, `Status` de F2.1 puede mostrar la suscripción.
- Precedentes de referencia: tsk (estado explícito, commit base en el despacho), Agent Client Protocol (`in_progress` como dato efímero de sesión), directorios autoignorados de pytest, uv y jj, y escritura única de Maildir.

## Existing Behavior & Coverage

- Change boundary: nuevo registro de ejecución y su contrato. Cambian `aisy-implement-feature` (emisión en 4a-bis, 4b, 4d y paradas; comprobación de suscripción; línea del Worker prompt; exención en 5c; excepción a la regla desatendida de permisos), `tools/unattended/aisy_unattended.py` (línea de activación en el prompt) y `ai-toolkit/README.md` (sección del registro). No cambia la gramática v1 de `plan.md`.
- Related coverage: `ai-toolkit/skills/implement-feature/SKILL.md` define un escritor por plan, la precedencia entre worktree, rama y árbol principal, y la validación y recuperación de `plan.md` y `progress.md`; `ai-toolkit/README.md` publica "Reading precedence" y "JSONL projection"; `ai-toolkit/skills/plan-feature/SKILL.md` define la gramática v1. `tools/unattended/test_aisy_unattended.py` (`unittest`) cubre el runner con runtimes simulados, sin registro de ejecución. `.github/scripts/verify-observability.ps1` cubre la observabilidad local, no la identidad de tareas.
- Inspection limits: no se ejecutaron pruebas ni sesiones reales. El comportamiento de autoignorado y de la exención de 5c se comprobó en un repositorio desechable con Git 2.52 en Windows; la escritura nativa en Codex y en Claude Code desatendido no se ha verificado.

## Spec impact

- `specs/tech-spec.md#ADR-013: One writer per plan, isolated worktree, and validated-tree commits`: el escritor del plan también emite el registro de ejecución.
- `specs/tech-spec.md#ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery`: el Step 5c exime `.aisy/execution` de la comprobación de ignorados.
- `specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md``: delimitar la relación entre `progress.md` y el registro.
- `specs/tech-spec.md#ADR-016: Separate Python runner for bounded unattended sessions`: el runner comunica la activación en el prompt.
- `specs/tech-spec.md#ADR-017: Simplified commits for unattended mode, Claude Code only`: excepción de permisos denegados para el registro.
- `specs/tech-spec.md#ADR-019: Presence-activated execution record in the plan worktree` (new): decisión de dato separado, ubicación, formato, ciclo de vida y reglas de diseño para consumidores.
- `specs/tech-spec.md#🧪 Testing Strategy`: script de contrato, `unittest` del runner y verificación por runtime.
- `specs/tech-spec.md#⚠️ Known Limitations`: worktrees fuera del directorio de trabajo, repos que versionan `.aisy/`, mtime poco fiable y correcciones de lote no observables.
- `specs/product-spec.md#Local observability (optional)`: relación entre la suscripción y la observabilidad local bajo `aisy/`.
