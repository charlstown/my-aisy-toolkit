# Detailed catalog

## `aisy-setup-ai` and this catalog

The [main README](../README.md) explains how to run `aisy-setup-ai`. It is a plain-text, dependency-free instruction flow, not an executable installer: the agent reads the root `catalog.yaml` literal manifest and copies the declared bytes. For Claude Code, Codex CLI, and Both, the flow makes three fixed decisions: target, displayed profile, and optional global-launcher authorization. It also manages the root instruction files (see [Installation destinations](#installation-destinations)); like the legacy-name cleanup, it asks about them only when something needs confirmation. `both` is valid only when explicitly selected and is never inferred from folders.

**Other (experimental)** has its own instructions, [setup-other.md](../setup-other.md). It works at project scope, writes to the product's officially documented destinations, and offers no launcher. It takes agents only from `agents.claude` and omits any whose tool list the destination cannot match or narrow. It adds the managed block to `AGENTS.md` only if official documentation confirms that the platform reads it.

Every newly installed skill uses `aisy-<name>`, except where Other renames it to meet the destination's documented rules. Existing unprefixed folders are neither migrated, renamed, nor deleted. Older `aisy.<name>` installs are listed and deleted only after confirmation. `packs.utils` is added automatically to every selected profile; it does not add a fourth decision.

## What to install

| If you need… | Choose… | You will get |
|---|---|---|
| The complete feature workflow and a quick path for localized bug fixes | **`default`** | 10 skills and 6 specialized agents. |
| The above plus interface design and UI/UX decision clarification | **`ui-ux`** | Everything in `default` + 2 UI/UX skills. |
| Extra help to research, understand, or review documents | **`utils`** | An automatic pack of 3 skills, installed with either profile. |

The tables below describe every installed item.

## Skill profiles

### `default` profile

This profile covers the full spec-driven development workflow and localized fixes.

| Skill | What it does |
|---|---|
| `aisy-constitution` | Creates the project's documentation foundation by running ProductSpec, TechSpec, and roadmap in the correct order. |
| `aisy-product-spec` | Defines or updates the vision, users, scope, and deliverables in `specs/product-spec.md`. |
| `aisy-tech-spec` | Documents the technical solution—stack, architecture, data, integrations, and operations—in `specs/tech-spec.md`. |
| `aisy-roadmap` | Turns the ProductSpec and TechSpec into phases, dependencies, and completion criteria in `specs/roadmap.md`. |
| `aisy-new-issue` | Investigates a bug or feature request and opens a well-documented GitHub issue. |
| [`aisy-quick-fix`](skills/quick-fix/SKILL.md) | Reproduces and verifies a localized bug fix from a description or existing issue, on a working branch. |
| `aisy-specify-feature` | Writes `specs/<YYYYMMDD-slug>/requirements.md` for each new feature from an idea, issue, URL, document, or roadmap. |
| `aisy-plan-feature` | Generates a numbered `plan.md`, assigns tasks to agents, and schedules specification alignment last. |
| `aisy-implement-feature` | Executes and reviews plans, aligns specifications before publication, and retains the worktree through feature PR review. |
| `aisy-clean-feature` | Reads integrated plan states and removes eligible plan folders in one maintenance PR, retiring eligible local execution worktrees. |

After `aisy-specify-feature` lists the files it wrote, choose whether to clarify all of them in order **(recommended)**, plan just the first file shown, or specify another feature. The new specification starts from fresh input or discovery and keeps the earlier files. When a skill offers multiple next steps, only an explicit choice starts one. Cancelling keeps the result.

With at least two runnable plans in isolated worktrees and support for parallel execution, `aisy-implement-feature` offers parallel or sequential execution. The parallel option flags shared paths that could cause merge conflicts. Only parallel execution prompts you to run all eligible plans at once or limit simultaneous workers. Option `2` means you want a limit. The skill then asks for a positive integer unless you already gave one, for example “limit to 3 workers”. The coordinator explains the effective capacity, assigns one worker per plan and fills free slots as dependencies allow.

Use `/aisy-quick-fix` in Claude Code or `$aisy-quick-fix` in Codex CLI. When the correction affects architecture, public contracts, data, or permissions, the skill preserves the work and hands it off to the full workflow.

### `ui-ux` profile

Includes **everything in the `default` profile** and adds these two skills for designing and refining the interface.

| Additional skill | What it does |
|---|---|
| `aisy-ui-spec` | Designs a screen from the top down: content, layout, interaction, states, devices, and accessibility; writes `specs/ui-spec.md`. |
| `aisy-clarify-uix` | Resolves UI/UX decisions in `requirements.md` through structured question rounds. |

### Automatic `utils` pack

This pack belongs to neither profile. When `catalog.yaml` declares `packs.utils`, every entry is automatically installed alongside `default` or `ui-ux`; its destinations use the `aisy-` prefix to avoid collisions with skills in the target repository.

| Skill | What it does |
|---|---|
| `aisy-clarify` | Counts distinct open points per file and asks about the most critical first. You can answer all, delegate minor points with supporting evidence, or defer them. The summary distinguishes your decisions, the skill’s decisions, and open points. |
| `aisy-digest` | Researches an uncertain question or decision, asks only the necessary questions, and concludes with a reasoned recommendation and alternative. |
| `aisy-for-dummies` | Explains concepts, links, or documents in a teaching-oriented way, with examples and optional resources. |

## Native agents

Each profile installs the same six roles. Their responsibility is equivalent, but Claude uses Markdown files and Codex uses TOML files; neither variant is translated or generated from the other.

| Agent | Responsibility | Claude Code | Codex CLI |
|---|---|---|---|
| `architect` | Investigates, compares alternatives, and designs a solution with decisions and actionable steps. | `agents/claude/architect.md` | `agents/codex/architect.toml` |
| `code-developer` | Implements changes from a plan and verifies compilation or relevant checks. | `agents/claude/code-developer.md` | `agents/codex/code-developer.toml` |
| `test-developer` | Designs and writes tests without running the suite. | `agents/claude/test-developer.md` | `agents/codex/test-developer.toml` |
| `tester` | Runs tests, checks real behavior, and diagnoses failures. | `agents/claude/tester.md` | `agents/codex/tester.toml` |
| `ui-developer` | Designs and implements accessible, responsive interfaces. | `agents/claude/ui-developer.md` | `agents/codex/ui-developer.toml` |
| `judge` | Reviews completed work and returns `PASS` or `CHANGES_REQUESTED`. | `agents/claude/judge.md` | `agents/codex/judge.toml` |

## Installation destinations

| Artifact | Claude Code | Codex CLI |
|---|---|---|
| Any skill | `.claude/skills/aisy-<name>/SKILL.md` | `.agents/skills/aisy-<name>/SKILL.md` |
| Native agent | `.claude/agents/<name>.md` | `.codex/agents/<name>.toml` |
| Repository instructions | `AGENTS.md`, imported from `CLAUDE.md` with `@AGENTS.md` | `AGENTS.md` |

The instructions are a managed block between `aisy-toolkit:begin` and `aisy-toolkit:end` markers, whose only source is [`instructions/agents-block.md`](instructions/agents-block.md), declared under `instructions` in `catalog.yaml`. Setup normally creates missing files without asking. It asks before appending the block to an existing `AGENTS.md`, adding the import to existing Claude instructions that lack it, or changing a block that differs from the source (overwrite, realign keeping what it contained, or leave). Declining to append the block or add the import leaves every instruction file untouched. A Codex CLI only run never reads or writes `CLAUDE.md`. A global launcher installed before this step existed does not manage these files until you run the setup prompt again and accept the launcher.

For a single-target installation, only that target's local directories and root instruction files are accessed. Explicit `both` installs both sets. After the local copy for Claude Code, Codex CLI, or Both, the third and final decision asks once whether to install the selected target's global launcher:

| Target | Global destination | Invocation |
|---|---|---|
| Claude Code | `~/.claude/commands/aisy-setup-ai.md` | `/aisy-setup-ai` |
| Codex CLI | `~/.codex/skills/aisy-setup-ai/SKILL.md`; fallback `~/.agents/skills/aisy-setup-ai/SKILL.md` only if `.codex/` is absent and `.agents/` exists | `$aisy-setup-ai` |

The installer never creates a missing global root. Its launchers reuse the retained local template, never fetch `setup-ai.md`, and never self-update. The final report lists created and updated paths, an unchanged count, failures with causes, automatic utils, target and profile, launcher outcome, the state of `AGENTS.md` and `CLAUDE.md`, download method, and any discovery limitation.

## Feature identity and plan format v1

Spec-driven skills share one identity for each feature and one Markdown state format. Task state is authoritative in `specs/<folder>/plan.md`; batch review rounds and approvals are recorded in `progress.md` next to it. The toolkit publishes this contract and includes no executable reader.

### Identifiers

| Identifier | Form and rules |
|---|---|
| Feature or plan ID (`id`) | `YYYYMMDD-slug`, matching `^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$`, at most 40 characters. `aisy-specify-feature` assigns it from the creation date; on a collision it keeps the existing ID and uses the first free suffix from `-2`, shortening the slug if needed. A new folder is named after its ID. A migrated plan keeps its historical numbered path. |
| Roadmap item | `^[FP]\d+\.\d+$` (for example `F1.2`, `P0.1`). It is stable: it survives moving the item between phases and stays reserved once the item is removed. |
| `Source Issue:` | Header of `requirements.md` with the canonical issue URL. `aisy-plan-feature` derives `issue` from it, or `null` if the line is missing. Numbers cited in prose are context, not identity. |
| `Roadmap Item:` | Header of `requirements.md`, right after `Source Issue:` (or after `Feature Branch:` if there is no issue). The frontmatter copies the literal ID or `null`. |
| `depends_on` | List of plan IDs, each verified by ID before it is recorded. It is not a list of roadmap IDs, issues, branches, or task numbers. |

When `requirements.md` and an earlier plan disagree, the requirements prevail and the discrepancy is reported.

### Plan grammar v1

```markdown
---
aisy_plan: 1
id: 20261210-contrato-plan
title: 'f01-Contrato de plan'
requirements: specs/20261210-contrato-plan/requirements.md
issue: 42
roadmap: F1.2
branch: feature/contrato-plan
depends_on: []
---

# Plan · f01-Contrato de plan

Batch review: required

### Alcance de validación

- Review · Lote 1 · Contrastar la gramática con la evidencia de T01 y el motivo del descarte autorizado de T02.
- Review · Lote 2 · Comprobar que la migración conserva los identificadores y que la proyección refleja los estados y motivos del plan migrado.

## Lote 1 · Contrato

- [x] T01 · @tester · Verificar la gramática: comprobar el formato desde la skill de planificación.
  - Evidence: [Resultado de comprobación](verification.md#gramática)
- [-] T02 · Retirar el ejemplo anterior: dejar únicamente el artefacto vigente.
  - Reason: Su contenido ya figura en la guía compartida.

## Lote 2 · Transición

- [blocked] T03 · @tester · Revisar un plan migrado: comprobar los identificadores y la evidencia original.
  - Reason: Falta la evidencia que acredita una tarea histórica completada.
- [ ] T04 · @code-developer · Actualizar el ejemplo JSONL: proyectar el plan migrado de T03 en la guía.
  - Check: Cada tarea tiene un registro y los totales coinciden con sus estados.

## Dudas

- [ ] Doubt: Revisar el texto del ejemplo de documentación.
```

- **Frontmatter:** `aisy_plan`, `id`, `title`, `requirements` (path relative to the repository root), `issue` (number or `null`), `roadmap` (ID or `null`), `branch` (the declared branch name; it may not exist until implementation), `depends_on`. It stores no counters. A plan may keep a historical `branch` or `requirements` after migration.
- **Title:** generated plans use `fNN-<feature name>` in both YAML `title` and the `# Plan · …` heading. The number starts at `f01`, uses at least two digits and increases from the largest number among the project's effective plans. Regeneration retains a number already assigned to that plan. Verify availability before writing. The feature name preserves the requirements heading's spaces, accents and punctuation. If the heading already contains a feature-number prefix, write the allocated or retained prefix once. Quote the YAML string with single quotes and double apostrophes within the value, then verify the decoded title and heading. Existing unnumbered titles remain valid. A v0 migration can keep the exact historical requirements heading. This visible title leaves the ID, branch, folder and dependency links intact.
- **Batches:** `^## \S+ (\d+) · (.{1,80})$`, numbered from 1. The preamble runs from the end of the frontmatter to the first batch heading. Any other `## ` heading (such as `## Dudas`) ends the current batch, so a `Txx` below it sits outside a batch.
- **Specification alignment:** generation and regeneration add the exact preamble line `Spec alignment: required` and place the specification alignment task last in the final batch. Edits preserve the marker and the task position. Legacy plans can be read, edited or migrated from v0 without adding the marker or an alignment task.
- **Batch review:** the exact preamble line `Batch review: required`, added by `aisy-implement-feature` when it first executes the plan, makes a verified batch approval mandatory for every batch with tasks before publishing or counting the plan as a completed dependency. Whoever edits the preamble must keep this line.
- **Tasks:** `^- \[( |x|blocked|-)\] (T\d{2}) · (?:@([a-z0-9][a-z0-9-]*) · )?([^:\n]{1,80}): (.{1,500})$`. The `@agent` section is omitted when the repository defines no agents. Every task sits inside a batch.
- **Sub-lines:** `^  - (Check|Evidence|Reason): (.{1,300})$`, at most one contiguous sub-line per label.
- **States:** `[ ]` pending (admits `Check`), `[x]` done (requires `Evidence`), `[blocked]` blocked (requires `Reason`), `[-]` dropped (requires `Reason`). A reader normalizes `[X]` as `[x]`; written output always uses `[x]`.
- **Doubts:** any checkbox without `Txx`. They are notes and never count as progress. `aisy-clarify` writes them as `- [ ] Doubt: ...` outside any batch (for example under `## Dudas`).
- **Uniqueness and additions:** each `Txx` is unique in the plan and file order is the traversal order. When editing, a new task takes the highest existing ID plus one.
- **Limits:** at most 99 tasks and 8,000 characters of preamble. Work beyond `T99` goes in another plan; excess detail goes in `design.md`. `aisy-plan-feature` validates all of this in its step 5a before reporting success.
- **Cleanup eligibility:** `aisy-clean-feature` reads the pinned integration revision. An interpretable v1 plan is eligible when it has at least one identified task and all identified tasks are `[x]` or `[-]`. The cleanup decision uses those integrated states without reconstructing review rounds.

### Delivery and batch review

The last task of a generated plan checks the implemented changes against the requirements' `Spec impact` inventory, product and technical specifications, the linked roadmap item, and other affected specifications. Required updates go into the feature PR. The worktree remains available for review. Where verified GitHub linkage can close a canonical source issue on merge, the feature PR carries the closing reference. After merge, cleanup groups plan-folder deletions in one maintenance PR and may open follow-up issues for omitted work when chosen.

The plan writer records results in `plan.md` and `progress.md` and commits them. Delegates return evidence and put detailed results in `verification.md`. Once a batch is resolved, Step 4e sends its Review criteria and checks together to the native judge for one initial verdict. A separate opinion needs a cited requirement or policy mandating an independent decision, its scope, its own criteria and the delivery action for each outcome.

For example, if B depends on A, A's completed code and approved batches can unblock B before the coordinator pushes A's branch and opens its PR at finalization. A cannot require a live check of B. An open PR still awaits integration. Assign the joint deployment to one later plan with both verified IDs in `depends_on`. There, obtain human confirmation for each merge, verify actual integration, obtain deployment approval and verify the running service with separate evidence for A and B.

### Optional artifacts and evidence

These files live next to `plan.md` and are optional:

- `design.md`: design context and detail that does not fit the plan preamble. Link it from the plan.
- `verification.md`: commands run, relevant versions, results, and limitations that a review needs to persist (see the `tester` agent). Do not record checks that were not run.
- `progress.md`: task memory and batch review records. Only the plan writer in `aisy-implement-feature` writes it; Steps 4d and 4e of that skill define its format. A plan marked `Batch review: required` needs it to prove its approvals.

A task's `Evidence` takes one of three forms:

- A command and its result: `Evidence: npm test: 42 passed, 0 failed.`
- A link to an artifact in the plan's folder, optionally to a specific entry: `Evidence: [Resultado de comprobación](verification.md#gramática)`, as in the example above.
- An explicit confirmation by the person, only in an `@human` task: `Evidence: Confirmed by the product owner on 2026-12-10.`

A `[x]` task with none of these is not valid v1.

### Reading precedence

1. Enumerate `git worktree list --porcelain` and look for `specs/*/plan.md` in each worktree.
2. Group v1 copies by `id` within the repository.
3. For one ID and path, prefer in order: the worktree of the declared `branch`; the file from `git show <branch>:<path>`; the main working tree copy.
4. Read the plan and its `requirements.md` from the same copy. Never add up states from different copies.
5. If the preferred copy exists but is invalid, report the problem before considering any action on the plan.

A v0 plan (no frontmatter) is read on a best-effort, read-only basis; `aisy-clarify` offers an authorized migration to v1 only for a plan with pending tasks. A plan with `aisy_plan` greater than 1 is skipped with a warning. Edits, including migration, use the working copy of the plan's branch. If the branch is checked out, use its worktree. If the branch does not exist yet, announce the current checkout's path and ask which copy to edit if another worktree contains the same plan path. If the branch exists without a worktree, editing proceeds after the person checks it out, creates a worktree, or explicitly confirms editing the current checkout. A copy read with `git show` is for consultation only.

### JSONL projection

An external reader may project one effective copy as JSON Lines on stdout: one `plan` record per plan and one `task` record per identified task. Counts are derived, never stored in the frontmatter.

`plan` record: `kind`, `repo`, `plan` (the `id`), `grammar`, `issue`, `roadmap`, `branch`, `source` (`worktree`, `branch`, or `main`), `total`, `done`, `dropped`, `blocked`, `pending`, `complete`.

`task` record: `kind`, `plan`, `task`, `batch`, `agent`, `state`, `title`, `reason`.

- Only valid v1 plans are projected; v0 plans and versions greater than 1 are not.
- Only tasks with a `Txx` count; doubts are excluded.
- `repo` is `owner/name` taken from the `origin` remote when recognizable, otherwise `null`. `grammar` is the value of `aisy_plan`; `plan` is the `id`.
- `task` is the `Txx`; `batch` is the integer N of the batch heading; `title` is the task name before the `:`; `agent` is the agent name without `@`.
- `total` is the number of tasks; `done`, `dropped`, `blocked`, and `pending` count `[x]`, `[-]`, `[blocked]`, and `[ ]`.
- `complete` is `true` when `total >= 1` and `blocked = pending = 0`.
- `state` is the normalized checkbox content (`" "`, `x`, `blocked`, `-`). `agent` and `reason` are `null` when absent.

For the example plan above (`T01` done, `T02` dropped, `T03` blocked, `T04` pending):

```jsonl
{"kind":"plan","repo":"equipo/demo","plan":"20261210-contrato-plan","grammar":1,"issue":42,"roadmap":"F1.2","branch":"feature/contrato-plan","source":"worktree","total":4,"done":1,"dropped":1,"blocked":1,"pending":1,"complete":false}
{"kind":"task","plan":"20261210-contrato-plan","task":"T01","batch":1,"agent":"tester","state":"x","title":"Verificar la gramática","reason":null}
{"kind":"task","plan":"20261210-contrato-plan","task":"T02","batch":1,"agent":null,"state":"-","title":"Retirar el ejemplo anterior","reason":"Su contenido ya figura en la guía compartida."}
{"kind":"task","plan":"20261210-contrato-plan","task":"T03","batch":2,"agent":"tester","state":"blocked","title":"Revisar un plan migrado","reason":"Falta la evidencia que acredita una tarea histórica completada."}
{"kind":"task","plan":"20261210-contrato-plan","task":"T04","batch":2,"agent":"code-developer","state":" ","title":"Actualizar el ejemplo JSONL","reason":null}
```

## Registro de ejecución v1

El registro describe el inicio y cierre de una ejecución local de `aisy-implement-feature`. Los estados persistidos de tareas y lotes siguen en `plan.md` y `progress.md`, respectivamente. Para combinar actividad y progreso en el mismo clon, selecciona el plan efectivo según [Reading precedence](#reading-precedence) y cruza cada evento con su tarea de la [JSONL projection](#jsonl-projection) por (`plan`, `task`), donde `task` es el `Txx`. Conserva una sola fila por tarea proyectada.

### Descubrimiento y suscripción

Desde cualquier checkout del clon, ejecuta:

```text
git rev-parse --path-format=absolute --git-common-dir
git worktree list --porcelain
```

La primera salida identifica el clon. La existencia del directorio `<git-common-dir>/aisy/execution/` activa la suscripción. Una persona o un consumidor puede crear ese directorio vacío y retirarlo para desactivar la emisión. El toolkit comprueba su presencia sin leer ni escribir dentro.

En Claude Code desatendido, la señal exacta `Registro de ejecución: activado` del runner confirma esa suscripción durante toda la sesión para el inicio y el cierre. La sesión aplica las guardas del worktree sin volver a consultar el directorio de suscripción. Si se retira el directorio, el runner aplica la baja al iniciar la siguiente sesión.

Usa las rutas `worktree` de la segunda salida para localizar los registros. Cada worktree `<W>` guarda sus eventos en `<W>/.aisy/execution/<plan-id>/`. El propio directorio `<W>/.aisy/execution/` queda ignorado mediante su `.gitignore` con una sola regla `*`, creada antes de escribir eventos. Si `git ls-files -- .aisy` devuelve entradas o el marcador tiene otro contenido, se desactiva la emisión.

### Formato de los eventos

Cada fichero contiene una línea JSON. Se crea una sola vez y permanece inmutable. El mtime del fichero es la hora aproximada del evento. El número `exec` figura como entero en el JSON y como cuatro dígitos en el nombre. Por ejemplo, `exec: 1` corresponde a `0001-start.json` y `0001-end.json`.

| Campo | Tipo y valores | Presencia |
|---|---|---|
| `aisy_execution` | Entero `1` | Ambos eventos |
| `kind` | Cadena `"task"` | Ambos eventos |
| `event` | Cadena `"start"` o `"end"`, según el sufijo del fichero | Ambos eventos |
| `plan` | ID de plan v1, igual al nombre del directorio | Ambos eventos |
| `exec` | Entero de `1` a `9999` | Ambos eventos |
| `task` | ID de tarea `Txx` dentro del plan | Ambos eventos |
| `baseline` | ID completo del commit base verificado en 4a | Solo inicio, obligatorio |
| `agent` | Etiqueta de asignación de la tarea sin `@` | Solo inicio, opcional |
| `mode` | `"sequential"`, `"parallel"` o `"unattended"` | Solo inicio, opcional |
| `outcome` | `"completed"`, `"blocked"` o `"stopped"` | Solo cierre, obligatorio |
| `commit` | ID completo del commit de resultado verificado | Obligatorio para `completed` y `blocked`, ausente para `stopped` |
| `cause` | Motivo enumerado de parada | Opcional para `stopped`, ausente en los demás cierres |

Ejemplo de `0001-start.json`.

```json
{"aisy_execution":1,"kind":"task","event":"start","plan":"20261210-contrato-plan","exec":1,"task":"T01","baseline":"1111111111111111111111111111111111111111","agent":"tester","mode":"sequential"}
```

Ejemplo de `0001-end.json` para esa ejecución.

```json
{"aisy_execution":1,"kind":"task","event":"end","plan":"20261210-contrato-plan","exec":1,"task":"T01","outcome":"completed","commit":"2222222222222222222222222222222222222222"}
```

Valores admitidos de `cause`.

| Valor | Parada que representa |
|---|---|
| `review_required` | El escritor se detiene para revisión |
| `dispatch_unavailable` | El ejecutor requerido no está disponible |
| `result_unverified` | Falla el registro o la verificación del resultado y consta que no hubo commit de resultado |
| `permission_denied` | Se deniega un permiso requerido por el flujo de la tarea, ajeno a la escritura del registro |
| `other` | Otra parada controlada |

El escritor asigna `exec` con los nombres de fichero ocupados en el directorio del plan, incluyendo escrituras parciales. Usa el mayor ordinal más uno, o `1` cuando aún no hay entradas, y comprueba que las rutas de inicio y cierre están libres. Conserva el valor en memoria hasta el cierre. Los nombres se consultan para reservar esas rutas. El contenido de los JSON queda únicamente para lectura externa. La serie se mantiene durante la vida del directorio del plan en ese worktree.

### Emisión y retención

En una sesión interactiva, el escritor comprueba la suscripción antes de cada escritura. En modo paralelo, el coordinador comunica su comprobación a cada worker y cada worker emite solo en el worktree de su plan. En modo desatendido, el runner comprueba el directorio antes de cada sesión y comunica la activación con `Registro de ejecución: activado`. La sesión emite los eventos.

- Tras las comprobaciones de 4a, justo antes del primer despacho de 4b, se emite el inicio. En una tarea `@human` secuencial, se emite en 4a-bis antes de presentar la acción. En paralelo y desatendido, la espera humana se deriva del plan.
- Tras verificar el commit de resultado en 4d, se emite `completed` para `[x]` o `blocked` para `[blocked]`. Una parada controlada tras el inicio emite `stopped` cuando consta que no hubo commit de resultado. Si Git pudo haber registrado un resultado que quedó sin verificar, se conserva el inicio abierto para la derivación por Git. Cada inicio admite como máximo un cierre.
- Los reintentos pertenecen a la misma ejecución. La recuperación de resultados se deriva de Git. Las revisiones de lotes y sus correcciones se consultan en `progress.md` y Git. Las tareas `[-]`, la adopción, la importación, la finalización y la limpieza se observan por el plan o Git. Esos pasos carecen de eventos propios. Una interrupción abrupta puede dejar un inicio abierto.
- El escritor crea los eventos con la herramienta nativa de ficheros, sin shell, hooks, PID ni variables de entorno. Una denegación, un fallo, una colisión o el agotamiento de la numeración silencian el registro durante el resto de la sesión, sin reintento ni cambio en el resultado del plan. La omisión y los fallos del registro se excluyen de los mensajes, los informes y el `reason` desatendido. Si hace falta intervenir, `reason` conserva el motivo real. Sin suscripción, el flujo funciona sin escrituras, avisos, preguntas ni permisos adicionales.
- La retención termina cuando `aisy-clean-feature` retira el worktree tras integrar la feature. La limpieza solo exime de su comprobación de ignorados el registro propio verificado en `.aisy/execution`. Revalida el inventario antes de la retirada ordinaria con Git, que también elimina el registro. Los archivos adicionales, ajenos o ambiguos conservan las protecciones de la limpieza.

**Verificación de la primera entrega.** En Codex CLI interactivo se verificó la creación nativa del inicio con suscripción y la ausencia de eventos sin ella. Quedaron pendientes el cierre y su correlación con el commit de resultado. En las pruebas de Claude Code desatendido de esa entrega, la consulta denegada hizo que se omitieran los eventos y apareciera el fallo en el motivo. El [diagnóstico y la corrección de #90](https://github.com/charlstown/my-aisy-toolkit/issues/90) se apoyan en una traza nativa y pruebas del runner con adaptadores simulados. Las pruebas reales de la corrección y los escenarios aplazados se siguen en [#105](https://github.com/charlstown/my-aisy-toolkit/issues/105) y [#106](https://github.com/charlstown/my-aisy-toolkit/issues/106).

### Lectura y derivación

Lee los ficheros de la versión admitida e ignora sus campos desconocidos. Si un fichero está incompleto o los campos requeridos aún no se pueden interpretar, vuelve a leerlo en el siguiente sondeo. La clave publicada de deduplicación es (`plan`, `exec`). Conserva junto a cada evento su procedencia (clon, ruta del worktree y directorio del plan) y deduplica dentro de la misma serie. Si la clave coincide entre varias procedencias, conserva cada una hasta aplicar las reglas de vigencia y conflicto. Correlaciona en cada sondeo solo los ficheros presentes en la serie de origen. Cuando se retire el worktree o desaparezca el directorio del plan, descarta de la vista actual la serie anterior y sus eventos en caché, aunque se reutilice la misma ruta.

Las siguientes reglas se aplican sin latidos. El estado persistido del plan prevalece ante cualquier discrepancia. Resuelve primero los cierres D1 y D2. Para los inicios sin cierre, comprueba D4 a D6 antes de distinguir los inicios superados (D3) de los conflictos entre ejecuciones vigentes (D8). Aplica D7 solo a una ejecución vigente sin conflicto.

1. **D1. Cierre explícito.** Para cada inicio, conserva el primer cierre válido de la misma serie de origen cuya clave (`plan`, `exec`) y cuyo `task` coincidan. Usa el desenlace registrado. La coincidencia de esos campos entre series deja abiertas sus ejecuciones por separado si faltan sus propios cierres.
2. **D2. Cierre por resultado.** Si falta el cierre, busca el primer commit de resultado verificable de ese `Txx` después de `baseline` en la historia de la rama del plan. Verifica la ascendencia con `git merge-base --is-ancestor <baseline> <branch>`. Inspecciona la historia con `git log --full-history --ancestry-path --reverse <baseline>..<branch> -- <plan-path>`. Coteja el asunto de 4d y el bloque de la tarea con `git show <commit>:<plan-path>`. El desenlace se deriva del estado de ese bloque aunque HEAD se haya movido.
3. **D3. Inicio superado.** Clasifica como superado un inicio sin cierre que perdió vigencia según D4 a D6 si hay un inicio posterior verificable del mismo plan. En una misma serie del worktree, un `exec` mayor demuestra que el inicio es posterior. Ese ordinal solo ordena los inicios. Si falta un sucesor verificable, conserva la clasificación obsoleta de D4 a D6.
4. **D4. Worktree obsoleto.** El inicio restante es obsoleto si el worktree desapareció o dejó de tener la rama declarada en el plan efectivo. Comprueba la ruta y la rama con `git worktree list --porcelain`.
5. **D5. Base obsoleta.** El inicio restante es obsoleto si el `HEAD` allí indicado difiere de `baseline`.
6. **D6. Tarea resuelta.** El inicio restante es obsoleto si el plan efectivo tiene la tarea en `[x]` o `[-]`.
7. **D7. Actividad sin confirmar.** El inicio restante se presenta como «iniciada, sin confirmar», salvo que el consumidor aporte su propia señal de vida. Si supera el tiempo máximo configurable del consumidor sin confirmación, se presenta como «posiblemente interrumpida».
8. **D8. Conflicto incierto.** Si quedan dos o más ejecuciones vigentes y sin cierre del mismo plan tras comprobar D1, D2 y D4 a D6, ninguna puede confirmarse. Esto incluye dos inicios de la misma serie con distinta numeración, igual base vigente y ambas tareas pendientes.

### Reglas de diseño

- **R1.** Los artefactos distribuibles omiten nombres de consumidores concretos. CI comprueba esta regla.
- **R2.** Este contrato usa `aisy_execution: 1`. Los lectores ignoran campos desconocidos. Las adiciones compatibles conservan la versión y los cambios incompatibles requieren una nueva.
- **R3.** La presencia del directorio de suscripción activa la emisión. Los eventos se escriben una sola vez y cualquier fallo del registro es silencioso.
- **R4.** Cada plan tiene un único emisor, su escritor. Los prompts de subagentes y del judge se conservan.
- **R5.** El registro queda fuera de `git status`, commits y publicación. Las comprobaciones de 4a, 4c y 4d se conservan.
- **R6.** El inicio sigue a las comprobaciones de 4a. El cierre con resultado sigue al commit verificado de 4d.
- **R7.** El lector puede cotejar las identidades, la base y el resultado con Git y el plan, la secuencia y el evento con su nombre de fichero, y los valores opcionales con la asignación, el modo de despacho o la enumeración aplicable. El esquema se limita a identidad, estado y commits. Excluye prompts, respuestas, evidencias, títulos, descripciones, marcas de tiempo y texto libre.
- **R8.** Cualquier punto nuevo del ciclo de vida amplía este contrato mediante la misma vía de emisión.
- **R9.** El consumidor solo crea o elimina el directorio de suscripción. Las skills, ajustes y hooks quedan fuera de la integración.

## Maintenance

- Change a skill only in `skills/<name>/SKILL.md`, then review its path in the root `../catalog.yaml`; do not move or duplicate the manifest.
- Change an agent only in its corresponding native variant.
- When profiles or utils change, check that `default`, `ui-ux`, and `utils` retain their intended coverage for both platforms.

The repository's mandatory maintenance rules are in [`../AGENTS.md`](../AGENTS.md).
