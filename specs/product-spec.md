> [!abstract] Metadata
> | | |
> |---|---|
> | **Status** | 🟡 Draft |
> | **Owner** | Carlos |
> | **Created** | 2026-08-01 |
> | **Updated** | 2026-12-26 |
> | **Version** | v0.1 |

## 🎯 Vision

> **Current catalog architecture.** Distributable skills have one shared source at `ai-toolkit/skills/<name>/SKILL.md`. Claude and Codex install that same file literally into their respective skill destinations. Their agents are native, separate artifacts under `ai-toolkit/agents/claude/` and `ai-toolkit/agents/codex/`; `catalog.yaml` declares every installed path explicitly. This architecture supersedes earlier descriptions of runtime translation.

**My AIsy Toolkit** is a distributable kit of skills and subagents for spec-driven development with AI coding agents (Claude Code, and in best-effort mode Codex CLI), installable in any repository with a one-liner or by pasting plain text — no libraries, no package managers, no friction.

## 🔥 Problem Statement

| Pain | Root Cause |
|------|-----------|
| Reproducing the same set of skills/agents in every new repo means copying `.claude/` folders by hand | There is no centralized distribution mechanism; every repo keeps its own copy, which drifts out of sync over time |
| Spec-driven development flows (product-spec, tech-spec, roadmap, plan-feature, implement-feature...) get reinvented project by project | There is no standard, versioned, reusable catalog in a single place |
| Installing AI tooling in a repo usually drags in dependencies, package managers, and configuration | Existing solutions (plugins, npm packages, marketplaces) add friction and failure surface |
| Every AI coding agent (Claude Code, Codex CLI...) expects its skills and agents in different native locations and formats | There is no installation layer that copies a shared skills source and native agent artifacts to each agent's destinations |

## 👤 Target User

- 🎯 **Primary** — Carlos, owner of the multi-repo vault: needs to replicate his set of Claude Code skills/agents in any new repo without copying folders by hand or maintaining different versions in each place.
- 👥 **Secondary** — Devs using Claude Code (and, in best-effort mode, Codex CLI) who want to adopt spec-driven development with AI agents without designing their own skills from scratch.
- 🌍 **Stretch** — Teams starting a new repository who want a standard starting point (specs, roadmap, agents) instead of improvising their own flow.

## 💎 Design Principles

- **Zero dependencies / zero friction** — installation via a one-liner fetch or by pasting plain text into any agent. No package manager, no library, and no global write unless the user authorizes the optional `aisy-setup-ai` launcher for the selected target in a single confirmation.
- **README as product** — the README is the kit's "front": it must convince and allow installing in under 2 minutes. It is treated as the main piece, not an afterthought.
- **Extensible profiles from day one** — the catalog now ships two profiles, `default` and `ui-ux` (a superset of `default`'s catalog plus the `ui-spec` and `clarify-uix` skills), and the installation mechanism detects and asks about available profiles without needing a redesign when more are added.
- **Multi-agent by shared skills and native agents** — every supported agent receives the same literal skill source at its native skills path, while its agents remain native artifacts (`.md` for Claude Code and `.toml` for Codex), without runtime translation.
- **Deliberately vendor-agnostic delivery** — the kit is distributed as plain-text instructions fetched over plain HTTPS, never published to a single vendor's proprietary channel (e.g. the Claude Code plugin/marketplace system, see ADR-007 in tech-spec.md). This is a conscious tradeoff, not an oversight: it keeps the same one-liner/copy-paste mechanism usable by any AI agent capable of fetching and following instructions, so support can extend to more providers over time (today Claude Code and Codex CLI) without being tied to, or gated by, any one agent's ecosystem.
- **Direct, jargon-free tone** — installer messages, README, and skill names are clear, short, and have a light, easygoing touch ("Keep it AIsy"), never sounding corporate.
- **Always the latest version** — no semantic versioning or release tags for *catalog distribution*: installing or re-installing always brings the current state of the catalog's main branch, with no version selection for the end user. (The repo itself is versioned via git tags `vX.Y.Z` only — there is no `VERSION` file — computed and pushed automatically on merge to `main` from the PR title's prefix (`release:`/`feature:`/`fix:`/`chore:`, per CLAUDE.md); see ADR-006 in tech-spec.md. That versioning is decoupled from, and does not affect, how the catalog gets installed.) A launcher is updated only by an explicit reinstall or update of `setup-ai`, never by self-update at invocation time.

## 🏗️ Architecture

```mermaid
flowchart LR
    U[User in a target repo] -->|"one-liner from the README, or pasted instructions"| S[setup-ai]
    U -->|"global launcher, if installed"| L["Global aisy-setup-ai<br/>(selected target, user level)"]
    L -->|"runs setup"| S
    S -.->|"target root, one authorization"| L
    S -->|fetch| CAT[(my-aisy-toolkit<br/>profile catalog)]
    CAT -->|available profiles| S
    S -->|asks for profile if more than one| U
    S -->|asks target, then profile| U
    U -->|answers| AG{AI Agent}
    AG -->|Claude Code| CC[".claude/skills + .claude/agents<br/>+ AGENTS.md block, CLAUDE.md import"]
    AG -->|Codex CLI — best-effort| CX[".agents/skills + Codex native agents<br/>+ AGENTS.md block"]
    AG -->|Other experimental| OT["setup-other.md<br/>Documented project paths<br/>+ AGENTS.md block if documented"]
    CC --> D[Target repo ready for<br/>spec-driven development]
    CX --> D
    OT --> D
```

- **User** — starts the installation from the repo where they want the kit, by one of two routes: the one-liner from the README, or a previously installed `/aisy-setup-ai` or `$aisy-setup-ai` launcher. Selects a target and a displayed profile. Does not interact directly with the `my-aisy-toolkit` repo.
- **setup-ai** — plain-text entry point that asks for an explicit target. For Claude Code, Codex CLI, or explicit `both`, it fetches `/catalog.yaml`, validates the declarations for the selected target, displays available profiles, and installs the chosen profile and `packs.utils` locally. Skills are copied literally to `aisy-<name>` destinations, and agents retain their native format. It also manages the root instruction files: a managed block in `AGENTS.md` for any target and, for Claude Code, an `@AGENTS.md` import in `CLAUDE.md`. Missing files are normally created without asking; changes to existing files are asked first. Selecting **Other (experimental)** delegates to `setup-other.md`.
- **setup-other (experimental)** — asks for the product and, when relevant, its variant or version in free text. It uses official documentation to preview each candidate as a direct copy, verified adaptation, or omission with a reason. Agents derive only from `agents.claude` and are omitted if the destination cannot preserve equally restrictive tool permissions. It requests authorization before replacing each different existing file, writes only to documented paths in the selected repo, and reports writing, detection, and execution separately. It adds the managed block to the root `AGENTS.md` only when official documentation confirms that the platform reads it, and never touches `CLAUDE.md`.
- **Global launcher** — optional user-level `aisy-setup-ai` shortcut for the selected target only. At the end of the local installation, Step 6 checks only that target's existing root, asks once, and copies its literal template idempotently. It never creates a missing root, reads or writes the other agent's root, self-updates, or treats unavailable discovery as a failed installation.
- **my-aisy-toolkit (catalog)** — single source of truth for shared skills in `/ai-toolkit/skills/<name>/SKILL.md`, native agents in `/ai-toolkit/agents/claude/*.md` and `/ai-toolkit/agents/codex/*.toml`, the managed instructions block in `/ai-toolkit/instructions/agents-block.md`, and the literal `/catalog.yaml` manifest. The repo's internal `.claude/` setup is for toolkit development. Optional observability is distributed separately from the catalog.
- **Local observability (optional)** — enabled per Git clone through `ai-toolkit/observability/setup-observability.md` when the user accepts the first-install offer or requests activation later. It verifies the downloads of `Observe.ps1` and `Set-Observability.ps1` before using the latter to register asynchronous native hooks in every worktree, including those created later, while preserving existing hooks.
- **Target repo** — receives the installed files and becomes operational for spec-driven development through the corresponding AI agent's skills. The block in its root `AGENTS.md` tells agents what the toolkit installed and that local observability is optional and the user's decision. Each skill/agent's internal logic lives in its own self-documented file.

## 🛠️ Interfaces

### Installation

#### One-liner (fetch of `setup-ai`)

Single command the user pastes into their terminal (or asks their agent to run) inside the target repo.

| Param | Type | Default | Description |
|-------|------|---------|--------------|
| `profile` | string | asked | `setup-ai` displays every numbered profile and its skills, then requires a valid selection. |
| `agent` | string | asked | Explicit target (Claude Code, Codex CLI, `both` on request, or **Other (experimental)**). For Other, the product and any relevant variant or version are entered in free text. |

> [!warning] Side effect
> Writes only to the selected target's local skill and native-agent directories and to the root instruction files: `AGENTS.md` for any target and `CLAUDE.md` only when Claude Code is selected. In existing instruction files it changes nothing outside the managed block and the added `@AGENTS.md` line, and it never writes `.claude/CLAUDE.md` or `CLAUDE.local.md`. It does not touch application code or the other target. All selected profile skills and every `packs.utils` entry are installed automatically as `aisy-<name>` skills. **One opt-in exception:** after local installation, `setup-ai` may save `aisy-setup-ai` under the selected target's existing user-level root after one explicit yes. Historical unprefixed installations are neither migrated, renamed, nor deleted. Older dotted `aisy.<name>` installs (including the old global launcher) are deleted only after the user confirms the listed paths.
>
> **Other (experimental)** writes only to project destinations documented by the selected product, and to the root `AGENTS.md` only when that documentation confirms the platform reads it. It can adapt, rename, or omit artifacts according to those requirements. The global launcher is available only in the native flows.

#### Copy-paste (plain instructions)

Plain-text block the user pastes directly into the conversation of any AI coding agent, without running any script. The agent interprets the instructions and performs the installation itself (reads the catalog, writes the files).

| Param | Type | Default | Description |
|-------|------|---------|--------------|
| `agent` | string | asked | Same explicit target selection as the one-liner. |
| `profile` | string | asked | The agent displays every numbered profile with its included skills, then asks for a valid selection. |

#### Global launcher (`aisy-setup-ai`)

Step 6 runs after local installation. It considers only the selected target (or each target when `both` was explicitly selected), reports its expected global path, and asks once for authorization. A missing target root is reported and never created. After an explicit yes, the literal template already retained from the bootstrap is copied idempotently; the launcher never downloads `setup-ai.md` to self-update.

| Agent | Where it's saved | How it's invoked |
|-------|------------------|------------------|
| Claude Code | `~/.claude/commands/aisy-setup-ai.md` | `/aisy-setup-ai` |
| Codex CLI — best-effort | `~/.codex/skills/aisy-setup-ai/SKILL.md`; fallback `~/.agents/skills/aisy-setup-ai/SKILL.md` only when `.codex/` is absent and `.agents/` exists | `$aisy-setup-ai` — a `$` skill, not a slash command |

> The Codex row is best-effort like the rest of Codex support. Its canonical global root is `~/.codex/`; `$aisy-setup-ai` is never a slash command.

How it gets there:

- **One explicit authorization for the selected target.** A no, silence, or ambiguous answer is treated as no and never changes the completed local installation.
- **Target-scoped operation.** Selecting Claude never accesses Codex paths and selecting Codex never accesses Claude paths. `both` is permitted only as an explicit target choice; it is never inferred or an all-or-nothing side effect.
- **Idempotent copy and structural verification.** Existing launchers are written only when literal bytes differ. Path, bytes, transient SHA-256 and native frontmatter determine success; discovery is attempted only when the active session exposes it, otherwise the limitation is reported.

> [!warning] Side effect
> This launcher is the only file the kit persists outside the target repo, after an explicit yes for an existing root of the selected target. The optional observability flow stages its scripts in a temporary directory and removes that directory after setup.

#### Operating contract

The native flows always ask for the target, the displayed profile, and optional launcher authorization. Like the legacy-name cleanup, the root instruction files add a question only when something needs confirmation: one question covers appending the block to an existing `AGENTS.md`, adding the import to existing Claude instructions (warning that Claude Code will then load the whole `AGENTS.md`), and changing a block that differs from the source. Only an explicit answer authorizes those writes; declining the append or the import leaves every instruction file untouched. Codex targets warn when `AGENTS.override.md` exists or `AGENTS.md`, counting the block, exceeds 32 KiB, because Codex may then not load the block. The selected target governs local and global access. Downloads use the exact declared HTTPS URLs and remember the stable direct method for the run. Artifact checks use transient SHA-256, with a literal `/catalog.yaml` manifest. Independent artifacts continue after an individual failure, and the report covers writing, the state of each root instruction file, automatic utils, the launcher, the download method, and discovery limitations. A block or import that was not written and was not already there is never reported as installed.

En la primera instalación compatible, `setup-ai.md` y los dos lanzadores nativos ofrecen la observabilidad una sola vez, por separado del perfil. Justo antes de preguntar, el agente explica en el idioma de la persona para qué sirve, la ruta local absoluta y la posibilidad de activarla después. Solo un sí explícito inicia la activación para el destino elegido. Posponerla, carecer de los requisitos o encontrar un error de activación permite terminar la instalación. El agente comunica el resultado real.

**Other (experimental)** asks for the target, the product and any relevant variant or version, and the displayed profile. Each conflicting destination requires its own authorization, and a change to an existing `AGENTS.md` has its own separate question. The final report records each candidate's write result and its detection and execution results, with `unverified` for checks the current session cannot run, plus the state of `AGENTS.md`.

#### Re-installation / update

Reruns bring the latest catalog, including newly declared profile artifacts and automatic utils. In native flows, the selected `aisy-` destinations are updated only when literal bytes differ. Historical unprefixed installs are preserved. Removing older dotted `aisy.<name>` installs requires confirmation. A managed block equal to the source, ignoring line endings, stays unchanged. A different one, because the user edited it or the source changed, is changed only after the user chooses to overwrite it with the source or realign it (take the new version and keep what the block already contained); otherwise it is kept. A realigned block still differs from the source, so each rerun asks again. Removing the block is manual. A global launcher installed before the toolkit managed instruction files does not handle them until the user reruns the setup prompt and accepts the launcher. **Other (experimental)** previews the current candidate set and asks before replacing each changed destination or changing a different block.

Una actualización conserva la elección de captura aunque cambie el perfil. El agente no repite la oferta ni reactiva una captura pausada. Para actualizar también los scripts de captura hay que solicitar `Enable` de forma expresa.

### Local observability (optional)

La captura viene desactivada y requiere Windows con `powershell.exe` en un repositorio Git. Se puede pedir «Activa la observabilidad» en una sesión posterior sin reinstalar el toolkit. El comentario del bloque gestionado de `AGENTS.md` dirige al agente a [la guía de activación](../ai-toolkit/observability/setup-observability.md). El agente reutiliza la acción y el destino ya confirmados. Solo `Enable`, `Disable` y `Remove` requieren elegir `claude`, `codex` o `both`. Fuera de Git, avisa de que faltan observabilidad y worktrees para ejecutar en paralelo y omite la configuración.

| Action | Effect |
|---|---|
| `Enable` | Installs both verified scripts and turns capture on for the clone. New worktrees created with `git worktree add` inherit capture when the Git hook is available. Sessions require the runtime’s trust and hook approvals. Clears the per-worktree exclusions of the chosen runtime in every worktree. |
| `Disable` | Turns capture off in every worktree. Script, config and logs stay. |
| `Disable -Worktree` | Optional, never the default: stops capture only for sessions started in the current worktree, until the next `Enable` for that runtime. There is no per-worktree activation; with the clone off, no worktree records. |
| `Remove` | Like `Disable`, and also removes the shared script and config once nothing uses them. |
| `Status` | Changes nothing. Shows the absolute paths of the config and logs, whether capture is on in the clone and in the current worktree for each runtime, and how new worktrees inherit capture. |
| `Report` | Genera a petición un informe Markdown local del clon y periodo conservado. Admite otros repositorios y fechas UTC. |
| `ClearHistory` | A petición expresa, retira los agregados del clon y fija un corte que impide reconstruirlos al volver a consultar las fuentes. Conserva los registros originales, planes y revisiones. |

No configuration action deletes logs or changes the user's own agent hooks or Git hooks. The shared Git directory holds `aisy/observability/`, with logs from every worktree and `config.local.json` with `enabled`, `runtimes`, `level` (`basic` or `diagnostic`), `rotationBytes` (10 MB by default), and `retentionDays` (7 days by default). External tools find it with `git rev-parse --path-format=absolute --git-common-dir` + `/aisy/observability/`. Because `.git` is hidden in Windows Explorer, people paste the path from `Status` into the address bar. The per-worktree files `.claude/settings.local.json` and `.codex/hooks.json` preserve existing hooks and are excluded through Git's `info/exclude`.

Logs survive removing a linked worktree, but deleting the main checkout deletes them with `.git`. After moving the repository, the user runs `git worktree repair` if there are linked worktrees, then `Enable` again. A new worktree needs a manual `Repair` (`Status` shows the command) when an agent's own worktree feature created it (`claude --worktree` or `EnterWorktree` for Codex, `codex --worktree` for both runtimes), after `git clean -fdx` removed the hooks files, when it was created with `--no-checkout` and has not been checked out yet, or with Git older than 2.54 when the repository uses `core.hooksPath` or its own `post-checkout` hook, or when it was created by a tool using a Git older than 2.54 while the inheritance hook is in the Git config (no warning is shown). `Repair` does not overwrite tracked hooks files: a worktree whose branch tracks `.claude/settings.local.json` does not record Claude Code, and if the main checkout tracks `.codex/hooks.json`, Codex records nowhere.

La suscripción al registro de ejecución (`<git-common-dir>/aisy/execution/`) comparte el directorio `aisy/` del Git común con la observabilidad local. El registro funciona con independencia de la captura de observabilidad, de Windows y de PowerShell. Crear el directorio de suscripción activa la emisión y borrarlo la desactiva sin editar skills, hooks ni ajustes. El [contrato del registro](../ai-toolkit/README.md#registro-de-ejecución-v1) describe cómo localizar y leer los eventos.

### Ejecución interactiva de planes

`/aisy-implement-feature` elige el entorno antes de buscar planes. Si falla la comprobación del entorno o la preparación de un worktree, explica la causa y se detiene sin cambiar de modalidad. Tras el descubrimiento y la clasificación, selecciona automáticamente el único plan ofrecido, incluso para recuperación o finalización. Si hay varios, pregunta cuáles ejecutar. Si no hay ninguno, explica el motivo y termina. Se mantienen los controles de dependencias, revisión y publicación.

| Entorno | Ejecución y entrega |
|---|---|
| Con Git, por defecto | Cada plan se ejecuta en un worktree aislado sobre su rama declarada. Los planes independientes pueden ejecutarse en paralelo. La entrega se hace por PR. |
| Con Git, si pides trabajar en la copia actual | Antes de modificarla, la skill avisa de que se pierde el aislamiento y de que los cambios de rama, archivos, índice y commits afectarán a tu copia. Verifica la copia y la rama, ejecuta un plan y una tarea cada vez, entrega por PR y conserva la carpeta sin crear otro worktree. |
| Carpeta verificada fuera de Git | Antes de buscar planes o despachar tareas, la skill avisa de que la observabilidad local y la ejecución paralela mediante worktrees están indisponibles. Continúa secuencialmente en la carpeta inicial y comunica el resultado, las evidencias y los dictámenes por lote sin exigir rama, commits ni PR. |

En los tres entornos, `plan.md` indica el estado de las tareas y `progress.md` conserva las evidencias y revisiones. Si al reanudar fuera de Git los registros y los archivos discrepan, la skill conserva el trabajo y pide revisión antes de repetir tareas o avanzar.

La última tarea de los planes nuevos contrasta el trabajo implementado con las especificaciones. En una entrega con Git, sus actualizaciones y el estado del ítem vinculado llegan en la misma PR de funcionalidad. La issue de origen verificada se cierra al fusionar esa PR y el worktree se conserva durante la revisión. Después de la fusión, `/aisy-clean-feature` agrupa las eliminaciones en una PR de mantenimiento y retira los worktrees asociados que se puedan retirar con seguridad.

### Unattended execution (optional)

Las dos excepciones son interactivas. El ejecutor desatendido exige un worktree vinculado con la rama declarada activa.

`python tools/unattended/aisy_unattended.py --plan <path to plan.md> --runtime claude --max-sessions <N>` runs `aisy-implement-feature` without interaction on one v1 plan in a linked Git worktree, at most one task per session, until the plan is done, blocked, a session fails, or the session limit is reached (`--session-timeout` is optional). It does not push or open a PR. It requires Python and Claude Code with the `Bash(git add *)` and `Bash(git commit *)` allow rules configured by the user. Codex CLI is not supported in this mode. The runner is not part of the catalog or of `setup-ai`.

En Claude Code desatendido, el runner comprueba la suscripción al iniciar cada sesión. La señal de activación que envía fija la suscripción para el inicio y el cierre de esa sesión. Si se retira el directorio, la baja se aplica a la siguiente sesión. Una comprobación o escritura opcional que falla o se deniega desactiva el registro en silencio para el resto de la sesión. El resultado, los reintentos y el código de salida siguen correspondiendo a la tarea. Si hace falta intervenir, el motivo visible indica el bloqueo real.

### Catalog — profiles

#### `default` profile

**Skills**

| Skill | What it does |
|-------|----------|
| `/aisy-constitution` | Kicks off product-spec, tech-spec, and roadmap in sequence to bootstrap a project's root specs. |
| `/aisy-product-spec` | Generates or updates `specs/product-spec.md` by interviewing the user. |
| `/aisy-tech-spec` | Generates or updates `specs/tech-spec.md` (the technical how) from the product-spec. |
| `/aisy-roadmap` | Generates `specs/roadmap.md` from the product-spec and tech-spec, organized in phases; on an existing roadmap, opens the next phase, closes the active one, or replans, keeping item IDs and closed phases. |
| `/aisy-new-issue` | Opens a bug or feature issue on GitHub, investigating or clarifying depending on type. |
| `/aisy-quick-fix` | Delivers a reproducible, localized bug fix from a description or existing issue on a working branch, with reproduction and verification evidence and no `requirements.md` or `plan.md`; hands off to the full workflow if the fix touches architecture, public contracts, data, or permissions. |
| `/aisy-specify-feature` | Detects features from various sources (including the roadmap and open GitHub issues), scaffolds a `requirements.md` per feature in `specs/<YYYYMMDD-slug>/`, and links it to the roadmap when one exists. |
| `/aisy-plan-feature` | Usa el único archivo de requisitos si no se indica una ruta, pregunta cuando hay varios y avisa cuando no hay ninguno. Genera un plan con título visible numerado, conserva el número al regenerarlo y asigna las tareas a subagentes. Comprueba los roles, las dependencias y el orden de las tareas. Programa la alineación de las especificaciones como última tarea. |
| `/aisy-implement-feature` | Registra evidencias por tarea y exige la aprobación del `judge` nativo antes de avanzar de lote. Con Git registra un commit por tarea y entrega los cambios y las especificaciones alineadas en una PR que vincula la issue de origen para su cierre al fusionar. Conserva el worktree durante la revisión. Véase [Ejecución interactiva de planes](#ejecución-interactiva-de-planes). |
| `/aisy-clean-feature` | Tras la fusión, identifica los planes terminados en la revisión integrada, propone la retirada conjunta y agrupa las eliminaciones en una PR de mantenimiento. Retira los worktrees asociados que sean seguros, protege el trabajo local y puede abrir un seguimiento de tareas omitidas si el usuario lo elige. |

The feature skills share one identity per feature and a versioned `plan.md` format (v1) that records task state, evidence, and blockers. The format, including a JSONL projection for external readers, is documented in `ai-toolkit/README.md`.

A completed plan can unblock another before its PR opens. Checks that require merged code or a verified live service belong in a later delivery, with human decisions on merging and deployment. For exclusive alternatives, interactive execution asks for the choice and unattended execution blocks before either option. Only the confirmed option may run, including after migration or resumption.

**Agents (Claude Code subagents)**

| Agent | Role |
|--------|-----|
| `architect` | Discovery, evaluation of alternatives, and solution design before implementing. |
| `code-developer` | Implements application code from an already-defined plan. |
| `test-developer` | Writes tests (does not run them). |
| `tester` | Runs tests and verifies the application's real behavior. |
| `ui-developer` | Designs and implements complete screens (HTML/CSS/TS/React). |
| `judge` | Reviews other agents' work and issues a PASS / CHANGES_REQUESTED verdict. |

> Codex CLI receives the same skills copied literally to `.agents/skills/aisy-<name>/SKILL.md` and its native agent artifacts from `ai-toolkit/agents/codex/*.toml`; Claude Code receives literal skills in `.claude/skills/aisy-<name>/SKILL.md` and `ai-toolkit/agents/claude/*.md` in its native agents location.

#### `ui-ux` profile

Superset of `default`'s 10 skills and 6 agents, plus:

| Skill | What it does |
|-------|----------|
| `/aisy-ui-spec` | Interviews the user top-down about a UI screen (content structure → layout → interaction/states → devices/accessibility) and writes/updates `specs/ui-spec.md` in the target repo. |
| `/aisy-clarify-uix` | UI/UX counterpart to `/aisy-clarify`; lets the user pick 4/8/12 questions (one marked "recommended") before running the interrogation in the same staged style as `/aisy-ui-spec`. |

Agents: identical to `default`'s 6 agents — no new agent introduced.

Across shared skills, Claude Code preserves each skill's own questioning flow. In Codex, when `ask_user_question` is unavailable, the conversational fallback presents exactly one pending question at a time, using multiple-choice or sequential alternatives with visible indexes and an explicit invitation to answer by index or with free text; it processes the answer before asking another question, records unresolved free-text decisions as gaps, and continues only independent work. When applicable, prompts use the language of the user's latest message.

Next-step suggestions use the active session's invocation form: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and the skill name and its `SKILL.md` path when the runtime is unknown.

### Catalog — Utils pack (automatic)

`packs.utils` is a non-profile group of skills, independent of the chosen profile. When the catalog declares it, every entry is added automatically to the selected target's local plan; it does not introduce a fourth decision. Its literal shared files use `aisy-<skill>` at `.claude/skills/aisy-<skill>/SKILL.md` or `.agents/skills/aisy-<skill>/SKILL.md` to avoid collisions with the user's own skills.

| Skill | What it does |
|-------|----------|
| `clarify` | Critical interrogation of any file the user points to: finds gaps, inconsistencies, open decisions, assumptions and ambiguities, asks about them from the most critical down (4, 6, 12 or all), and rewrites the file with the answers, leaving unresolved points written in it. On a v1 `plan.md` it preserves task IDs and completed tasks; it can migrate an older plan with pending tasks after authorization. Requires an input file. |
| `digest` | From a vague user prompt (a doubt, a fear, or a reflection), runs a short interrogation (max 3 questions) to narrow down what and how to research, does brief internet research on trends, articles, or documents related to the topic, and always closes with at least 1 recommendation and 1 alternative (option B), justifying the reasoning behind the recommended decision. |
| `for-dummies` | Explains one or more concepts from a vague prompt, link, or document like an expert teacher, with examples and up to 3 optional free resources per concept. |

## 🩺 Operations

**Healthcheck**

Verifying the repository installation means checking the selected target's expected `aisy-<name>` skills and native agents against their literal sources. Downloaded bytes are verified with a transient SHA-256 after copy; no integrity metadata is persisted in `catalog.yaml`. Temporary staging, if needed, is limited to `.claude/.aisy-setup-tmp/` or `.agents/.aisy-setup-tmp/` for the confirmed target and removed at completion. For an authorized global launcher, path, bytes, transient SHA-256 and frontmatter are sufficient; discovery is checked only when available and otherwise reported as a limitation.

For the root instruction files, success means the managed block in `AGENTS.md` (and, for Claude Code, the `@AGENTS.md` import in `CLAUDE.md`) is read back after writing, with every byte outside the block or appended line preserved.

For **Other (experimental)**, compare direct copies to their source SHA-256 and adaptations to the validated output, with every difference assigned to a documented transformation. Use the platform's documented detection and execution checks when available and record `unverified` for unavailable checks.

**Logging**

`setup-ai` does not generate persistent logs. Its final conversational report lists created and updated paths, counts unchanged skills and agents without listing them, and details every failure and cause. It also states individually the state of `AGENTS.md` and `CLAUDE.md` (`created`, `updated`, `unchanged`, `rejected`, `kept`, `skipped` or `failed`, with its cause; `CLAUDE.md` is omitted in Codex-only and Other runs) and any Codex warning. It separately identifies automatic utils, the global launcher result, the download method, and any unavailable discovery check.

When enabled, optional observability writes versioned JSONL under `aisy/observability/logs/` in the shared Git directory. Each writer has its own files. Rotation and retention are configurable, and cleanup touches only closed files. Schema v1 records the metadata available from native events. Diagnostic capture adds error classifications. Prompts, responses, tool input and output, secrets, and error messages are excluded. Write failures are silent so the agent can continue.

Cada invocación observable de una skill del catálogo tiene su propio ID y, si se acredita, la huella SHA-256 de la copia de `SKILL.md` cargada. El informe muestra la versión oficial solo si corresponde a esa huella. Distingue entrega completa, parcial, bloqueo, abandono explícito y resultado desconocido. Una entrega exige evidencia de esa invocación. En las skills exclusivamente conversacionales basta la señal explícita de objetivo cumplido.

El informe separa por clon, runtime, skill y huella los resultados y el retrabajo. Muestra cobertura y bases de cálculo. La finalización usa las invocaciones con resultado conocido. La aprobación inicial usa los lotes con `PASS` o `CHANGES_REQUESTED` en su primera ronda y la final usa los aprobados o bloqueados. Sin casos evaluables la tasa queda sin datos. Las huellas desconocidas quedan fuera de la comparación. Los tiempos, tokens, delegaciones y herramientas requieren atribución verificable, con unidades compatibles y distinción entre cero y ausencia.

Los agregados diarios del trabajo cerrado permanecen en el clon durante `retentionDays` desde el cierre, por defecto siete días. Retirar un worktree lo excluye de la actividad vigente. Consultar el histórico o limpiar worktrees conserva el vencimiento y el recuento único de cada caso.

## 📦 Deliverables

| Deliverable | Description |
|:-----------:|-------------|
| 💻 **Catalog (source code)** | Shared skills at `/ai-toolkit/skills/<name>/SKILL.md`, copied literally to `aisy-<name>` destinations; native agents at `/ai-toolkit/agents/claude/*.md` and `/ai-toolkit/agents/codex/*.toml`; the managed instructions block at `/ai-toolkit/instructions/agents-block.md`; root `/catalog.yaml` declares profile membership and every literal source path, without persistent hashes or integrity metadata. Utils use the same shared-skill structure and are installed automatically. |
| 🛠️ **setup-ai** | One-liner and copy-paste installation instructions, including management of the root `AGENTS.md` block and the `CLAUDE.md` import, with delegation to `setup-other.md` for the experimental route. |
| 🧪 **setup-other** | Experimental, project-level installer instructions with official documentation, a preview, per-conflict authorization, and results by stage. |
| 🔭 **Local observability** | Optional native hooks, PowerShell scripts, and setup instructions in `ai-toolkit/observability/`, distributed separately from the installation catalog. |
| 🔁 **Unattended runner** | Optional Python script in `tools/unattended/` that runs a plan in bounded sessions, distributed separately from the installation catalog. |
| 📚 **README** | Kit overview, installation methods and targets, optional observability, profile catalog, and usage. |

## 🗂️ Project Structure

> [!abstract]- File tree
> ```
> my-aisy-toolkit/
> ├── .claude/             # Internal only: this repo's own Claude Code setup, used to develop the toolkit itself (not distributed)
> │   ├── commands/
> │   └── agents/
> ├── ai-toolkit/
> │   ├── skills/          # One shared source per skill
> │   │   └── <name>/SKILL.md
> │   ├── agents/
> │   │   ├── claude/      # Native Claude Code agent (*.md)
> │   │   └── codex/       # Native Codex agent (*.toml)
> │   ├── instructions/    # agents-block.md: managed block installed in the target's AGENTS.md
> │   └── observability/   # Opt-in hooks, activation, and documentation
> ├── tools/
> │   └── unattended/      # Optional unattended plan runner and its tests
> ├── catalog.yaml          # Root manifest: profile membership and literal sources
> ├── specs/               # product-spec.md, tech-spec.md, roadmap.md for this repo itself
> ├── setup-ai.md          # Plain-text installation instructions (root)
> ├── setup-other.md       # Experimental project-level installation
> └── README.md            # Project front: installation, catalog, usage
> ```

## 🚫 Out of Scope

- **Exhaustive documentation of each skill/agent's internal behavior** — this ProductSpec lists the catalog, but each skill's detailed behavior lives in its own self-documented file.
- **Verified support for additional AI agents** (Devin, Cursor, Windsurf, etc.) — the experimental route currently provides project-level installation and reports the detection and execution it can verify.
- **Granular version management or rollback per individual skill** — the installer always brings the latest version of the full profile; there is no selective install or reverting to previous versions.
- **Additional profiles beyond `default` and `ui-ux`** — the mechanism must support them, but their concrete content is not defined in this ProductSpec.

## 🔮 Future

- **Additional profiles** — profiles beyond `default` and `ui-ux` (e.g. `minimal`, `frontend-only`) for different project types or team preferences.
- **Verified Codex CLI support** — move from best-effort to tested support in a real Codex environment.
- **Support for other AI agents** — evaluate the experimental route on specific platforms and assess a global launcher for those platforms.
- **Catalog version notifications** — notify when the target repo has an outdated version of the installed catalog.

## ❓ Discovery

- [x] ~~Is Codex CLI supported in v1?~~ → Yes, in best-effort mode: shared skills are copied literally to `.agents/skills/` and Codex agents use native `.toml` artifacts, documented as unverified in a real environment until it can be tested.
- [x] ~~How is the catalog versioned?~~ → Catalog *distribution* always brings the latest of the main branch; no semantic versioning or version selection there. Separately, the repo itself is now SemVer-tagged automatically: merging a PR to `main` computes and pushes the next `vX.Y.Z` git tag from the PR title prefix (`release:`/`feature:`/`fix:`/`chore:`, enforced by a required precheck — see CLAUDE.md and ADR-006 in tech-spec.md); there is no `VERSION` file, the git tag is the sole source of truth. The two are independent: bumping the repo version never changes what `setup-ai` installs.
- [x] ~~Tone for user-facing content?~~ → Direct, jargon-free, with a light easygoing touch ("Keep it AIsy").
- [x] ~~Exact location of the `setup-ai` script/instructions within the repo?~~ → Repo root (`setup-ai.md`), per tech-spec.md.
- [x] ~~Concrete mechanism for target, profile, and global-launcher authorization?~~ → ADR-004: the target is always asked explicitly (never inferred/detected from folders present); after validating the catalog, every displayed profile is shown and a valid profile is selected; the third decision is optional authorization for the target-scoped global launcher.
