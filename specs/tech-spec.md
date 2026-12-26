> [!abstract] Metadata
> | | |
> |---|---|
> | **Status** | 🟡 Draft |
> | **Owner** | Carlos |
> | **Created** | 2026-08-01 |
> | **Updated** | 2026-12-26 |
> | **Version** | v0.1 |
> | **ProductSpec** | [[product-spec]] |

## 📌 Scope

> **Current catalog architecture.** `ai-toolkit/skills/<name>/SKILL.md` is the sole distributable skill source. Native installs copy it byte-for-byte. Native agents are stored independently under `ai-toolkit/agents/claude/` and `ai-toolkit/agents/codex/`, with literal source paths in `/catalog.yaml`. The experimental route may adapt a copy under ADR-008.

This document covers `setup-ai`, its `default` and `ui-ux` profiles and `packs.utils`, the experimental project-level installation route in `setup-other.md`, and the separately activated local observability module. It also covers the technical contracts shared by the distributed spec-driven skills (plan format, execution state, batch review) and the optional unattended runner under `tools/unattended/`. [[product-spec]] defines the product behavior.

## 🧱 Tech Stack

| Component | Technology | Version | Rationale |
|-----------|------------|---------|-----------|
| Installer | Plain-text instructions (Markdown), interpreted and executed by the target AI agent with its own tools | — | Zero dependencies: no bash, Node, or any runtime required; portable across operating systems and agents |
| Catalog manifest | YAML (`catalog.yaml`) | — | Human-readable and easy for an LLM to parse; follows the same pattern as `reference.yaml` in the reference repo (FlorianBruniaux/claude-code-ultimate-guide) |
| Shared skills | `ai-toolkit/skills/<name>/SKILL.md` | — | One distributable source. Native installs copy it literally. Other can produce a verified, documented adaptation. |
| Agents — Claude Code | Markdown (`ai-toolkit/agents/claude/*.md`) | — | Copied literally to `.claude/agents/` in native installs. Also the sole agent source for Other. |
| Agents — Codex | TOML (`ai-toolkit/agents/codex/*.toml`) | — | Native Codex agent artifacts, copied literally to `.codex/agents/` |
| File transport | Direct HTTPS to `raw.githubusercontent.com` | — | The agent evaluates compatible direct methods once, reuses the most stable byte-preserving method, and never substitutes search, cache, listing, or another URL |
| Experimental installation | Agent-interpreted Markdown (`setup-other.md`) | — | The selected product's official documentation determines project destinations and allowed transformations. |
| Local observability (optional) | `Observe.ps1`, `Set-Observability.ps1`, native asynchronous hooks, a Git `post-checkout` hook and local JSONL | Windows PowerShell 5.1 | Deterministic activation and capture with Windows and Git. |
| Feature execution state | Markdown `plan.md` (format v1, YAML frontmatter) and `progress.md`, versioned in Git | `aisy_plan: 1` | One human-readable state that any agent can resume, with Git as its history (ADR-011, ADR-015). |
| Unattended runner (optional, not distributed) | `tools/unattended/aisy_unattended.py`, standard library only | Python 3 | Shell-free process launch, strict JSON validation and timeouts, testable on Windows and Unix (ADR-016). |

> [!tip] Installer dependencies
> The Markdown installation flows use the running agent's tools and require no additional runtime. Optional observability uses the Windows PowerShell and Git already available in its supported environment. The unattended runner needs Python 3, but `setup-ai` never copies it.

> [!tip] Internal vs. distributed catalog
> This repo's own local configuration is not a distribution source. The distributable catalog is explicit: shared skills live only in `ai-toolkit/skills/<name>/SKILL.md`, while native agents live in their platform-specific directories. `catalog.yaml` declares every source path literally; no profile-folder convention, remote directory listing, or runtime conversion determines installed content.

## 🏗️ Module Design

```mermaid
flowchart LR
    U[AI agent in the target repo] -->|"one-liner / copy-paste"| S[setup-ai.md]
    U -->|"/aisy-setup-ai or $aisy-setup-ai"| L["Global launcher<br/>(selected target)"]
    S -.fetch HTTPS.-> RAW[(raw.githubusercontent.com)]
    RAW -->|catalog.yaml + declared artifacts| U
    U -->|"literal copies and managed block"| DEST[(Target repo<br/>.claude/skills · .claude/agents<br/>.agents/skills · .codex/agents<br/>AGENTS.md · CLAUDE.md (Claude Code only))]
    S -->|"Other (experimental)"| SO[setup-other.md]
    SO -->|consults| DOCS[Official product documentation]
    SO -->|"preview, then copy or adapt"| OTHER[Documented paths in target repo]
```

The copy-paste route follows `setup-ai.md`. Step 6 optionally installs the native `aisy-setup-ai` launcher only for the selected target after one explicit authorization; `both` is processed only when it was selected explicitly. Its sole purpose is to make the same maintenance workflow available from another repository.

```mermaid
flowchart TB
    SA["setup-ai.md<br/>(instructions, root)"] --> CAT["catalog.yaml<br/>(manifest)"]
    SA -->|"Step 1: Other (experimental)"| SO[setup-other.md]
    SO --> CAT
    CAT --> SK["ai-toolkit/skills/<name>/SKILL.md<br/>(shared skills)"]
    CAT --> CA["ai-toolkit/agents/claude/*.md<br/>(native Claude agents)"]
    CAT --> CO["ai-toolkit/agents/codex/*.toml<br/>(native Codex agents)"]
    SK --> RM[README.md]
    CA --> RM
    CO --> RM
    SA -.->|"Step 6: selected native template copied verbatim after one authorization"| GL["~/.claude/commands/aisy-setup-ai.md<br/>or ~/.codex/skills/aisy-setup-ai/SKILL.md<br/>(global launcher, outside any repo)"]
    INT[".claude/<br/>(internal only, not distributed)"]
    SA -.->|"4b · Enable autorizado"| OBS[setup-observability.md]
    GL -.->|"4b · Enable autorizado"| OBS
    OBS --> SET[Set-Observability.ps1]
    SET --> HOOKS[Hooks in every worktree]
    SET --> GH[Git post-checkout hook]
    GH -->|"Repair in a new worktree"| HOOKS
    HOOKS --> WRITER[Observe.ps1]
    SK -.->|"Captura autorizada · señales v2"| WRITER
    WRITER --> LOGS[(Local JSONL in shared Git directory)]
    WRITER -.->|"Consolidate"| SET
    LOGS -->|"Report"| SET
```

#### `setup-ai.md` — Installation instructions

Natural-language guide an AI agent follows step by step. Step 1 asks for a target and, when **Other (experimental)** is selected, fetches and follows `setup-other.md` in place of Steps 2–6. On the native routes the agent fetches exactly root `/catalog.yaml` using the retained stable direct method. It checks `profiles`, the explicit paths for the confirmed target and the single `instructions` path before displaying profiles, adding utils, and planning writes. An invalid or incomplete catalog stops execution before any write. Step 6 contains the literal native launcher templates and their authorization contract.

A run writes only to the confirmed target's local directories (`.claude/`, or `.agents/` and `.codex/`), the root `AGENTS.md` for any target, the root `CLAUDE.md` only when Claude Code is confirmed, and a global launcher approved in Step 6. It never writes `.claude/CLAUDE.md` or `CLAUDE.local.md`. Step 4a installs the repository instructions after the skills and agents. It checks that the fetched block starts and ends with its markers and never follows or writes an instruction file that is a symbolic link or junction (a `CLAUDE.md` link to `AGENTS.md` counts as imported). It classifies `AGENTS.md` as absent, without a block, with a block equal to the source, with a different block, or with invalid markers. For Claude Code it looks for the import (`@AGENTS.md` or `@./AGENTS.md` in `CLAUDE.md`, `@../AGENTS.md` in `.claude/CLAUDE.md`, without following indirect imports) and only checks whether `CLAUDE.local.md` or a `CLAUDE.md` in a parent folder exists, assuming they do not when that cannot be checked. When Codex is confirmed it warns about `AGENTS.override.md` or an `AGENTS.md` over 32 KiB counting the block. It asks at most one question, covering every pending change, writes `AGENTS.md` first and `CLAUDE.md` only if `AGENTS.md` ends with a verified or kept block, and records one state per root file. A Codex-only run never reads or writes `CLAUDE.md`. Insertion and verification follow ADR-018.

Antes de la primera escritura, 3a comprueba Windows PowerShell, Git y la ruta absoluta del directorio Git común. Una marca del bloque gestionado, un destino de skill actual o heredado en el ámbito confirmado o `config.local.json` identifican una actualización. Ante una inspección dudosa se omite la oferta. Un `AGENTS.md` sin marcas o un lanzador global por sí solos permiten una primera instalación.

En esa primera instalación compatible, 4b se ejecuta tras verificar al menos una skill local o el bloque. Tanto el instalador como los lanzadores explican la utilidad, la ruta real y la opción de activación posterior justo antes de formular una única pregunta independiente del perfil. Solo la aceptación explícita delega en la guía de ADR-009 con el repositorio, `Enable` y el runtime elegidos. El agente comunica el resultado y continúa el resto de la instalación. Una actualización mantiene la elección previa.

#### `setup-other.md` — Experimental project-level installation

The agent asks for the product and any variant or version that affects compatibility. It records confirmed, unsupported, or unknown capabilities from official documentation, including project paths, artifact formats, tool restrictions, discovery, and invocation. It validates the root catalog and selects the chosen profile's skills, `packs.utils`, and only the profile's Claude agent definitions. The preview assigns each candidate to a direct copy, a verified adaptation whose differences are all recorded, or an omission with a reason. The agent requests permission for each conflicting file before writing. It verifies copies by source SHA-256 and adaptations against the planned output. Detection and execution use documented mechanisms when available and are reported separately from writing.

The `instructions` source is not a candidate. Section 4.5 copies it unadapted to the root `AGENTS.md` only when the official documentation for that variant confirms that the platform reads that file with no other file or setting to create or change; otherwise the block is `omitted` and `AGENTS.md` is not read. It uses the same classification and insertion rules as Step 4a (ADR-018), shows `AGENTS.md` in the preview, asks a single question separate from the file conflicts, writes it last, and never reads or writes `CLAUDE.md`.

#### Global launcher — user-level command

User-level shortcut, written outside any repo so the user can run `aisy-setup-ai` from anywhere to update or reinstall skills. Step 6 targets only the selected agent; it is neither a local-repository launcher nor a self-updating template mechanism.

| Target agent | Path | Format | Invoked as |
|---|---|---|---|
| Claude Code | `~/.claude/commands/aisy-setup-ai.md`, when `~/.claude/` exists | Markdown + frontmatter (`description`, `argument-hint`), same shape as any user-level slash command | `/aisy-setup-ai` |
| Codex CLI | `~/.codex/skills/aisy-setup-ai/SKILL.md`, or `~/.agents/skills/aisy-setup-ai/SKILL.md` only when `.codex/` is absent and `.agents/` exists | Folder with `SKILL.md` + frontmatter (`name`, `description`) | `$aisy-setup-ai` |

Before writing, Step 6 shows the selected target's exact destination and requests one authorization only. It checks only that target's root; a missing root is reported and never created. It copies the corresponding template from the already retained bootstrap byte-for-byte, treating identical content as unchanged, and verifies exact path, bytes, transient SHA-256 and recognizable native frontmatter afterwards. If a runtime discovery check is available, it is attempted; otherwise the limitation is reported rather than claiming executable discoverability. Catalog artifacts and launcher templates are copied literally, never translated. No historical unprefixed destination is migrated, renamed, or removed. Older dotted `aisy.<name>` skill folders and the old `aisy.setup-ai` launcher are listed and removed only after explicit confirmation.

Each template embeds the bootstrap engine, including the `instructions` validation and Step 4a. The Claude template handles `AGENTS.md` and `CLAUDE.md`. The Codex template handles only `AGENTS.md` and never reads or writes `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md`. A launcher installed before Step 4a existed does not run it until the user reruns the bootstrap and accepts the launcher.

#### `catalog.yaml` — Catalog manifest

Single root index declaring each profile's included skills and native agents, plus the automatic `packs.utils` skill paths and `instructions`, the single path of the managed block source (`ai-toolkit/instructions/agents-block.md`) that installers place in the root `AGENTS.md`. Every artifact source path is explicit and literal; the manifest stores neither persistent hashes nor integrity metadata.

#### `ai-toolkit/skills/` — Shared skill catalog

Distributable source of truth for all shared skills. Each skill is a single `ai-toolkit/skills/<name>/SKILL.md` artifact referenced explicitly by root `/catalog.yaml` and copied byte-for-byte to `.claude/skills/aisy-<name>/SKILL.md` or `.agents/skills/aisy-<name>/SKILL.md`. Every distributable skill declares the same `aisy-<name>` namespace in its frontmatter.

The experimental route uses those same sources and can change a destination's naming, metadata, or invocation references according to documented requirements. It leaves the tracked source intact.

The spec-driven skills share these contracts:

| Skill | Technical responsibility |
|---|---|
| `roadmap`, `constitution` | `specs/roadmap.md` holds open phases (at most one `🟢 Active`) with item tables `ID \| Feature \| Depends on \| Status \| Issue`, and condensed `Closed phases`. An existing roadmap is only updated (open, close, replan), keeping IDs and history, including when `constitution` regenerates all specs. |
| `specify-feature` | Merges roadmap rows and open issues, deduplicated by canonical issue URL; assigns feature IDs (ADR-011); writes `requirements.md` with a `Spec impact` inventory; its orchestrator alone updates the roadmap. |
| `plan-feature`, `clarify` | Generate and validate plan v1; `clarify` edits it under protected rules and performs authorized v0 migration (ADR-012). `plan-feature` reads `.claude/agents/*.md` or `.codex/agents/*.toml` according to the active runtime, attributes only agents the session can invoke, and falls back to a general-purpose subagent or itself when there is no `planner`. En generación o regeneración, el título visible `fNN-<nombre>` conserva su número si ya existe y el preámbulo contiene `Spec alignment: required`. La última tarea alinea producto, técnica, roadmap vinculado y otras especificaciones afectadas. La lectura y la edición históricas conservan los planes sin prefijo y las migraciones v0 preservan sus tareas. |
| `implement-feature` | Selecciona el entorno, ejecuta planes y registra evidencias y revisiones por lote (ADR-013 a ADR-017). Selecciona sin preguntar el único plan ofrecido tras clasificarlo. Con Git, publica la alineación aprobada con la funcionalidad y conserva el worktree durante la revisión. Mantiene activos los procesos de desarrollo. |
| `clean-feature` | Fija el commit integrado y lee una vez cada plan. En v1 exige al menos una tarea identificada y que todas estén en `[x]` o `[-]`, normaliza `[X]` y excluye las notas. Conserva los planes con estados pendientes o bloqueados y los vacíos o ilegibles. Retira las carpetas elegibles en una sola PR de eliminaciones y revalida los worktrees asociados antes de retirarlos. |
| `quick-fix` | Delivers a reproducible, localized bug fix on a branch without `requirements.md` or `plan.md`. Changes to architecture, public contracts, data or permissions hand off to the full workflow. |

Antes del descubrimiento interactivo, `implement-feature` consulta `git rev-parse --is-inside-work-tree` en la carpeta inicial y mantiene el entorno elegido durante toda la ejecución.

- Si devuelve `true`, verifica la raíz con `git rev-parse --show-toplevel` y su inscripción en `git worktree list --porcelain`. Resuelve la copia efectiva según ADR-012. Aísla cada plan salvo petición expresa de usar la copia actual. Solo el aislamiento permite ejecutar hasta dos planes en paralelo.
- Si falta el ejecutable o Git indica inequívocamente que no hay repositorio, inspecciona la carpeta y todos sus ancestros hasta la raíz, incluidas las entradas ocultas. Solo admite ejecución local si puede descartar cualquier indicio de repositorio, incluidos archivos, directorios o enlaces `.git`, estructuras de repositorio bare y un `GIT_DIR` explícito. Tras el aviso, busca únicamente `specs/*/plan.md` y sus requisitos bajo la carpeta inicial. Omite las operaciones Git y el registro opcional de ADR-019.
- En la carpeta local y en la copia actual, el orquestador ejecuta un plan cada vez y registra el resultado de cada tarea antes de despachar la siguiente. Conserva la carpeta sin crear, vincular ni retirar worktrees.

Con Git, `implement-feature`, `clean-feature` y `new-issue` resuelven la rama de integración según la política del repositorio, luego según la rama predeterminada verificada del remoto y, si falta esa información, preguntan.

#### `ai-toolkit/agents/` — Native agent catalog

Native source of truth for agents: Claude Markdown in `ai-toolkit/agents/claude/*.md` is installed literally in `.claude/agents/`; Codex TOML in `ai-toolkit/agents/codex/*.toml` is installed literally in `.codex/agents/`. `catalog.yaml` decides which explicit artifacts belong to each selected profile or pack.

Other can derive agents only from `profiles.<profile>.agents.claude`. The Claude definition's `tools` list sets the maximum permissions. If the destination cannot express the same or a stricter list, the agent is omitted.

#### `ai-toolkit/observability/` — Opt-in hooks

`setup-observability.md` reuses confirmed choices, asks for missing ones, stages two scripts, validates their pinned SHA-256, runs the selected action and reports the result. `Set-Observability.ps1` stages updates with rollback on failure and preserves existing hooks. `Observe.ps1` is invoked asynchronously by each registered event and writes sanitized JSONL when capture is on for that runtime in the worktree where the session started (ADR-010).

| Action | Scope | Effect |
|---|---|---|
| `Enable` | Clone | Installs the writer, a copy of the installer and a `post-checkout` script, sets `enabled` to `true`, adds to `runtimes` each runtime whose hooks could be written (for Codex, in the main checkout), clears that runtime's `off.<runtime>` mark in every worktree, writes hooks in every worktree and installs the Git hook for new worktrees. |
| `Disable` | Clone | Removes the runtime from `runtimes` and its hooks from every worktree. Removes the Git hook when no runtime is left. Writer, config, marks and logs stay. |
| `Disable -Worktree` | Current worktree | Writes only an `off.<runtime>` mark for sessions started in this worktree. `-Worktree` with another action is an error. |
| `Remove` | Clone | Like `Disable`. Once `runtimes` is empty and no worktree's hooks run the writer, also deletes the writer, the installer copy, the `post-checkout` script, the config and every mark. |
| `Status` | Current worktree | Writes nothing. Shows the absolute paths of data, config and logs, the lookup rule, the clone state (`enabled`, `paused`, `off`, or `unknown` with a missing or outdated writer) and, per runtime, whether sessions started here capture or why not, with the exact `Repair` command when hooks are missing. It also shows how new worktrees inherit. |
| `Repair` | Current worktree | Internal; the Git hook runs it and it can be run by hand. Adds the hooks of the runtimes in `runtimes`, also while capture is paused. Never turns a runtime on or clears an exclusion. Writes `checked` even after a failure and always exits 0. |
| `Report` | Clones seleccionados | Genera Markdown local sin escribir. Agrupa por clon, runtime, skill y huella. `-Repository` admite rutas separadas por una barra vertical. `-From` y `-To` delimitan el periodo UTC conservado. |
| `ClearHistory` | Clon actual | Borra agregados y registra el corte, sin tocar las fuentes. Requiere petición expresa. |
| `Consolidate` | Clon actual | Acción interna del escritor para conservar de forma atómica el trabajo cerrado antes de retirar el worktree. |

Exit code 1 means a runtime or worktree was skipped while the rest was done, or the run failed and was undone. Two skips keep exit code 0: Codex in a linked worktree that has a `.codex/` folder, and a locked worktree whose folder is missing. Outside a Git working tree nothing is written, and the script warns that there is no observability and no worktrees for parallel tasks. Data and state are shared as follows, with `<common>` being `git rev-parse --path-format=absolute --git-common-dir`:

| Scope | Location | Content |
|---|---|---|
| Clone | `<common>/aisy/observability/` | `Observe.ps1`, installed `Set-Observability.ps1`, `post-checkout` script, `config.local.json` (`enabled`, `runtimes`, `level`, `rotationBytes`, `retentionDays`), `logs/` and `history.json` |
| Clone | `hook.aisy-observability` in `<common>/config` (Git 2.54 or later), or `<common>/hooks/post-checkout`; `<common>/info/exclude` | Inheritance hook; exclusion of the hook files |
| Worktree | `git rev-parse --git-path aisy/observability-worktree` | `off.claude`, `off.codex` and `checked`, deleted by Git with the worktree |
| Working tree | `.claude/settings.local.json` | Claude Code hooks, read in the worktree where the session starts |
| Working tree | `.codex/hooks.json` | Codex hooks. Codex 0.175 uses the main checkout's file in every worktree; a linked worktree's copy keeps its `.codex/` folder, without which Codex loads no hooks |

#### `tools/unattended/` — Unattended runner

`aisy_unattended.py` repeatedly launches one bounded agent session of `implement-feature` against a single `plan.md` in a linked worktree. It sits outside `ai-toolkit/` and `catalog.yaml`, so installations do not receive it (ADR-016).

Antes de cada lanzamiento, el runner resuelve el directorio Git común y añade al prompt la línea exacta `Registro de ejecución: activado` si existe su directorio `aisy/execution/`. Ante ausencia o fallo de la comprobación, el prompt omite la línea. En Claude Code desatendido, la skill aplica esa señal durante toda la sesión y conserva las guardas locales del registro en el worktree (ADR-019). El runner valida la respuesta estructurada y propaga el motivo de intervención que recibe de la skill.

#### `.claude/` — Internal Claude Code setup (this repo only)

This repo's own commands/agents, used to develop my-aisy-toolkit itself; never read or fetched by `setup-ai` and not part of what gets installed elsewhere.

#### `README.md` — Project entry point

Presents the kit, documents both installation methods and the experimental Other target, and offers a separate section for optional local observability.

## 🔄 Integration Mapping

| Internal operation | Method | External service | Notes |
|---------------------|--------|-------------------|-------|
| Global launcher invocation (`/aisy-setup-ai`, `$aisy-setup-ai`) | Native command/skill installed by Step 6 | Selected user-level agent directory | Invokes the embedded maintenance instructions from any repository; Step 6 does not self-update launcher templates |
| Global launcher installation (Step 6) | Target-root check, one authorization, literal copy and post-copy checks | Selected Claude or Codex user-level directory | Never reads or writes the other target. It creates only a needed subdirectory under an existing root and reuses the retained bootstrap template. |
| Fetch the manifest | Stable direct GET (agent/environment capability) | `raw.githubusercontent.com/<org>/my-aisy-toolkit/main/catalog.yaml` | The exact URL only. Structural method failures are remembered for the run; resource failures retry the remaining compatible chain. |
| Validate the manifest | Literal structural validation before profile display or planning | In-memory root `/catalog.yaml` | Requires `profiles` and a present, explicit literal path for every artifact declared for the confirmed target; an invalid or incomplete catalog is reported and terminates before any write. |
| Fetch each declared artifact | Stable direct GET | `raw.githubusercontent.com/.../main/ai-toolkit/skills/<name>/SKILL.md`, `ai-toolkit/agents/claude/*.md`, `ai-toolkit/agents/codex/*.toml`, or `ai-toolkit/instructions/<name>.md` | One request per manifest-declared file; bytes are retained in memory when possible and copied literally to the selected target-native destination. |
| Install shared skill | Literal byte copy | Target repo | `.claude/skills/aisy-<name>/SKILL.md` for Claude; `.agents/skills/aisy-<name>/SKILL.md` for Codex |
| Install native agent | Literal file copy | Target repo | `.claude/agents/*.md` for Claude; `.codex/agents/*.toml` for Codex |
| Install the instructions block | Fetch the catalog's single `instructions` path, classify, one question, write and verify (ADR-018) | Root `AGENTS.md` and, only for Claude Code, root `CLAUDE.md` in the target repo | Never follows links or junctions, never writes `.claude/CLAUDE.md` or `CLAUDE.local.md`, and a Codex-only run never reads `CLAUDE.md`. |
| Resolve requirements for Other | Read the product's official documentation | Chosen platform | Verify project locations, names and formats, restrictions, and runtime checks. |
| Write a candidate for Other | Compare, preview, authorize any conflict, and read back | Documented paths in target repo | Record the source-to-output transformations and the writing, detection, and execution outcomes. |
| Stage observability scripts | Direct download and pinned SHA-256 verification | `ai-toolkit/observability/` on GitHub | The temporary downloads are removed when setup ends. |
| Register observability hooks | Windows PowerShell and Git | Native hook files in every worktree and shared Git directory | Clone-wide. Activation uses process-scoped `RemoteSigned` and preserves existing hooks. |
| Prepare a new worktree | Git `post-checkout` hook runs the installed `Set-Observability.ps1 -Action Repair` | Local Git | Registered in the clone's Git config with Git 2.54 or later, otherwise as `<common>/hooks/post-checkout` only when that place is free. |
| Report observability state | `Set-Observability.ps1 -Action Status` | Local Git and files | Read-only. |
| Capture events | Asynchronous runtime hooks invoke the writer | Git-local JSONL | No external service. Failed writes are silent. |
| Isolate and record plan execution | `git worktree`, validated-tree commits | Local Git | One worktree per plan; one commit per task result and per review record. |
| Entregar un plan completo | `git push` sin forzar, `gh pr list` / `gh pr create` | Remoto del repositorio y GitHub | La PR de funcionalidad incluye la alineación registrada. Cita la issue canónica con `Closes` cuando corresponde y verifica esa asociación para la rama predeterminada. Se conserva el worktree para revisar. |
| Limpiar planes integrados | Lectura del commit integrado, `git worktree`, `gh issue` y `gh pr` | Git local y GitHub | A propuesta aceptada, solo se abren los seguimientos elegidos para tareas omitidas. Una única PR de mantenimiento publica exclusivamente eliminaciones de carpetas aprobadas. |
| Run an unattended session | `claude -p` (or `codex exec`) with the prompt on stdin and a JSON result schema | Local agent CLI | Uses the user's existing login and permission settings. |

> [!warning] Anonymous GitHub rate limit
> Requests to `raw.githubusercontent.com` carry no authentication and share GitHub's unauthenticated per-IP rate limit. Profiles with many files could approach that limit on fast, consecutive installations.

## ⚠️ Error Handling

**Expected errors**

| Source | Error | Action | Description |
|--------|-------|--------|--------------|
| Bootstrap or manifest fetch | No compatible direct method succeeds for the exact URL | Report each method and cause; terminate before writing | There is no search, cache, listing, alternate URL, or similar-content fallback. |
| Direct download method | Structural capability failure, including `CRYPT_E_NO_REVOCATION_CHECK` before HTTP | Mark the method unavailable for this execution and continue with remaining direct methods | A structural method failure is never retried for every artifact. |
| Manifest or artifact URL | Resource-specific 404, timeout, or other URL failure | Retry once through the remaining compatible method chain | A URL failure does not permanently disqualify an otherwise usable method. |
| Writing a skill or agent to target repo | File already exists | Compare literal bytes and transient SHA-256; write only if different, then read back and verify hash/frontmatter | Each artifact is `created`, `updated`, `unchanged`, or `failed`; a failure does not block remaining artifacts. |
| Instructions block source | Not fetched, or its first and last lines are not the markers | Record `failed` for `AGENTS.md`; do not write it or ask about it or the import | The other artifacts continue. |
| Root instruction file | `AGENTS.md` with only one marker, duplicated, nested or reversed markers; or an instruction file that is a symbolic link or junction | Do not follow or write it; record `failed` with the cause; do not ask about the import if `AGENTS.md` fails | A `CLAUDE.md` link to `AGENTS.md` counts as imported and is left untouched. |
| Root instruction file | The user declines appending the block, adding the import or changing a different block, or the answer is silent or ambiguous | Write none of the changes that needed confirmation; record `rejected` or `kept` | Declining the append or the import leaves every instruction file untouched. Leaving a different block still allows creating `CLAUDE.md` when that needs no confirmation. |
| Root instruction file | File changed between inspection and writing | Classify it again, link check included, and ask again if it still needs confirmation | Nothing is written from a stale classification. |
| Root instruction file | Writing or read-back verification fails | For an existing file, write the original bytes back, re-read it and let that read decide (a SHA-256 equal to the original means intact); record `failed` with the cause and whether the restore worked. For a file that did not exist, record `failed` with the cause and report that a partial file may have been left, giving its path; never delete it | The restore outcome is decided by the re-read SHA-256. A failed restore is reported as a file left modified. `CLAUDE.md` is written only after `AGENTS.md` ends with a verified or kept block; otherwise it is `skipped`. |
| Codex target | `AGENTS.override.md` at the root, or `AGENTS.md` over 32 KiB counting the block | Warn before any question and again in the report; continue | Codex may not load the block. |
| Target agent selection | No explicit target selected | Ask and wait for Claude Code, Codex CLI, explicit `both`, or Other | Target is never inferred from folders. |
| Other candidate | Compatibility is unconfirmed or replacement permission is declined | Preserve the existing file when present and report the omission with its reason | An unavailable runtime check is reported as `unverified`. |
| Observability activation | Unsupported environment, no Git working tree, SHA-256 mismatch, or a failed command check | Stop the attempted change, restore affected files on failure, and report the cause | A failed run restores every file it changed, including the clone's Git config. |
| Observability hook file | Tracked, invalid or linked hook file in a worktree | Skip that worktree, report the reason, finish the rest and exit 1 | The file is left untouched. For Codex, a blocked file in the main checkout skips the whole clone. `Disable` first removes the runtime from `runtimes`, so the writer stops anyway. |
| Observability inheritance | Git older than 2.54 with `core.hooksPath`, someone else's `post-checkout` or `post-checkout.exe`, a link (older Git), someone else's `hook.aisy-observability` section, or, with Git 2.54 or later, a repository path containing `"`, `$` or a backtick | `Enable` warns that new worktrees will not inherit capture and how to fix it; its exit code does not change | Foreign Git hooks are never moved or edited. A toolkit hook changed by someone else is kept, and `Status` reports it. |
| Observability `Repair` | Any failure inside `git worktree add` | Restore its files, print one line, write `checked` and exit 0 | The worktree is created anyway; `Status` shows the missing hooks and the `Repair` command. |
| Observability writer update | The installed writer predates `runtimes` and the worktree marks | `Disable`, `Disable -Worktree` and `Remove` replace it, with a backup, when they keep it; if they cannot, they ask for `Enable` and exit 1 | Capture is never reported as off while an older writer may still record. `Status` reports the missing or outdated writer instead of a capture state. |
| Observability writer | Timeout, unwritable directory, or invalid event data | Drop the failed write or omit invalid fields | Capture failures do not interrupt the agent. |
| Ejecución interactiva | Ausencia de repositorio comprobada | Antes del descubrimiento y del primer despacho, advertir que no hay observabilidad local ni paralelización mediante worktrees | Continuar secuencialmente en la carpeta inicial. |
| Detección del entorno | Resultado `false`, permisos insuficientes, inspección incompleta, indicios sin verificar o registro del worktree incierto | Detenerse antes del descubrimiento e indicar comando o ruta, causa y diagnóstico disponible | Un código de salida distinto de cero por sí solo no acredita la ausencia de repositorio. |
| Ejecución con Git | Copia no verificable, fallo al consultar o preparar worktrees, rama ocupada en otra copia, base incierta, cambios ajenos, recuperación ambigua o commit fallido | Detener el plan y conservar archivos, índice y commits | Sin cambio de modalidad, `reset`, `stash`, `--force` ni `--no-verify`. |
| Reanudación local | Escritura parcial, cambios sin atribuir, evidencias contradictorias o dictamen caducado | Conservar el trabajo, explicar la discrepancia y pedir revisión | No repetir tareas ni avanzar hasta aclararla. |
| Staging interactivo con Git | Git se ejecutó y el diagnóstico de Git o del sistema acredita un fallo transitorio de escritura | Revalidar la aprobación y repetir el mismo `git add` autorizado como máximo una vez entre todas las sesiones (ADR-013) | Ante denegación del entorno, `Permission denied` sin más evidencia, causa desconocida, segundo fallo, conflicto, cambio concurrente o evidencia incierta, detener el plan para revisión humana. Informar de la causa y conservar archivos, índice, commits y registro pendiente. |
| Unattended runner | Invalid invocation, `blocked`, session limit, session failure or invalid result | Exit with the code defined in ADR-016 and keep the worktree | No interactive questions and no permission escalation. |
| Global launcher (Step 6) | Selected root is absent | Report the expected root and skip the global write | No root is created; the other target is not accessed. |
| Global launcher copy or verification (Step 6) | Permission denied, byte/hash/frontmatter mismatch, or available discovery failure | Report the selected target, destination, and concrete result; do not delete copies | Discovery is conditional. Its absence is a limitation, not a failed structural verification. |

**Propagation**

The agent reports errors in the conversation in natural language. It keeps per-artifact state throughout the run, completes independent artifacts after individual failures, removes only execution-scoped staging, then gives a balanced close: created and updated paths, an unchanged count without enumeration, every failure and cause, the state of each root instruction file with its cause and any Codex warning, automatic utils, launcher result, download method, and any discovery limitation.

The experimental route keeps one report entry per candidate with separate write, detection, and execution outcomes, plus one state for `AGENTS.md`.

## 🩺 Healthcheck

Manual verification: compare the selected target's `aisy-<name>` skills and native agents with the literal paths selected in root `/catalog.yaml`. Confirm source and destination by transient SHA-256 over literal bytes, without persisting hashes in the catalog. Staging, if necessary, may exist only at `.claude/.aisy-setup-tmp/` for Claude or `.agents/.aisy-setup-tmp/` for Codex, after target/profile confirmation, and must be removed at run completion. For Step 6, verify only the selected global destination: path, bytes, transient SHA-256 and native frontmatter. Run discovery only when exposed by the active session; otherwise record the limitation. For the instructions, compare the block in `AGENTS.md` (from the `aisy-toolkit:begin` line through the `aisy-toolkit:end` line, ignoring line endings) with the source declared as `instructions` by transient SHA-256, and check that `CLAUDE.md` has the `@AGENTS.md` import or already reaches it through a link.

For Other, verify the output against the preview and record discovery and invocation only when the target documents a check the session can run. For observability, run `Set-Observability.ps1 -Action Status` in the worktree: it writes nothing and reports the data paths, the capture state of the clone and of that worktree per runtime, and inheritance. Check the Git exclusion of the hook files with `git check-ignore`.

## 📋 Logging

`setup-ai` does not generate persistent logs and uses no logging library. The agent reports in the conversation itself, in natural language, what it did with each file.

| Event | Level | Fields |
|-------|-------|--------|
| Artifact created | info | name, target path |
| Artifact updated | info | name, target path, reason (literal bytes changed) |
| Artifact unchanged | info | aggregate count only in final report |
| Artifact failed | warning | name, source URL or target path, cause |
| Root instruction file | info; warning when `skipped` or `failed`, or with a Codex warning | file (`AGENTS.md`, `CLAUDE.md`), state, cause, Codex warning, possible partial file path |

Root instruction files are always reported individually, even when `unchanged`, with one state: `created`, `updated`, `unchanged`, `rejected` (append or import not authorized), `kept` (different block not changed), `skipped` (not written because of the other file's outcome) or `failed`; Other adds `omitted` when there is no official evidence. `CLAUDE.md` is reported as not applicable, without reading it, in Codex-only runs and in Other. A block or import that was not written and was not already present is never reported as installed.

Optional observability writes versioned UTF-8 JSONL, one object per line, to the shared Git directory. Each writer has its own files. Rotation defaults to 10 MB and closed-file retention to 7 days, both configurable. Cleanup runs at session start and after rotation. Schema v1 uses native event metadata and omits unavailable fields. Diagnostic level adds the sanitized error classification. Capture excludes prompts, responses, tool input and output, command arguments, error messages, paths, and transcripts. No costs are estimated.

Con la captura habilitada y un escritor compatible, las 15 skills del catálogo emiten señales explícitas v2 con `invocation_id` propio para cada invocación, incluso dentro de un mismo turno. `start` identifica el runtime, el worktree de origen y la skill. `skill_sha256` refleja los bytes de la copia efectiva al inicio. Solo una correspondencia verificada permite añadir `toolkit_version`. Sin huella la versión queda fuera de las comparaciones. `activity` mantiene los vínculos acreditados. `end` distingue `completed`, `partial`, `blocked`, `abandoned` y `unknown`. Una interrupción sin desenlace verificable deja el resultado desconocido. El fallo de captura se omite en silencio.

`aisy-specify-feature` y `aisy-plan-feature` vinculan selección, estado previo, artefacto verificado y entrega del mismo plan. La especificación acredita la creación de `requirements.md` solo si el archivo estaba ausente. La planificación permite regenerar un plan cuando el cambio está acreditado. `aisy-implement-feature` contrasta el trabajo nuevo con Git y los resultados del plan. Una tarea verificada seguida de una parada permite acreditar una entrega parcial. Las skills conversacionales declaran `goal_met` al alcanzar su objetivo. Un turno terminado o una llamada correcta por sí solos carecen de valor de cierre.

El informe conserva las unidades nativas por runtime y solo muestra medidas atribuibles. Distingue ceros de valores ausentes y presenta las bases de finalización y aprobación. Los hooks v1 sin vínculo verificable conservan su propia cobertura. Los identificadores ambiguos, los tiempos próximos y los turnos compartidos no justifican atribuir llamadas, tokens ni agentes a una invocación.

## 🧪 Testing Strategy

**Unit Tests**

The Markdown installer is verified through its contracts and representative agent sessions. The observability PowerShell runner exercises executable behavior without Pester.

**Integration Tests**

Prerequisite: an empty scratch repo. Flow verified manually before merging relevant changes to `catalog.yaml`, `setup-ai.md`, or the catalog: run both installation methods (one-liner and copy-paste) against Claude Code and, when possible, against Codex CLI, and confirm the files land in the correct location and format.

For changes to the instructions block or to Step 4a, use disposable Git repositories outside any agent session's scratchpad (Claude Code 2.1.346 does not load instruction files there) and compare bytes before and after each case: creation with the source SHA-256; accepting and declining the append and the import; invalid markers and links; a file with BOM and CRLF; reruns over an equal, an outdated and a user-extended block (unchanged, overwrite, realign, leave); a Codex-only run that never accesses `CLAUDE.md`; and a real Claude Code session that loads the block with and without a previous `CLAUDE.md`.

For changes to `setup-other.md`, review the preview against documented destinations, the transformation record, permission-preserving agent decisions, conflict handling, and per-stage results. Use the supported checks available in the tested session. Observability integration coverage exercises the actual activation script and registered hook commands in disposable Git repositories.

Las pruebas de observabilidad contrastan ambos esquemas en un mismo turno, la copia efectiva y las exclusiones. Cubren entregas anteriores, huellas desconocidas, fallos de escritura, señales duplicadas, atribuciones en conflicto, aprobaciones y reaperturas, caducidad parcial, relectura y retirada de worktrees. Tras `ClearHistory` verifican que las fuentes permanezcan intactas y que los agregados borrados no reaparezcan. En clones desechables se contrasta además la oferta inicial con la activación posterior, la actualización y un flujo autenticado de las tres skills de features.

En la [entrega original de #86](https://github.com/charlstown/my-aisy-toolkit/pull/91), la verificación del registro en sesiones reales fue parcial. En Codex CLI 0.177.4 interactivo con `workspace-write` se confirmó el inicio con suscripción y la ausencia de eventos sin suscripción. Quedaron pendientes el cierre y su correlación con el commit. En repositorios desechables, comprueba Claude Code interactivo y desatendido y Codex CLI interactivo. Comprueba los puntos de emisión, la ausencia de eventos sin suscripción y el fallo silencioso ante una escritura denegada, según las capacidades de cada modo. Registra en `verification.md` del plan las versiones, los resultados y las limitaciones de cada sesión.

En el diagnóstico de [#90](https://github.com/charlstown/my-aisy-toolkit/issues/90), una traza nativa de Claude Code confirmó que la segunda consulta del directorio Git común se denegaba desde el worktree. Tras la corrección, el límite mensual impidió iniciar las tareas de los ensayos T15 y T17. Quedan aplazados los pares reales de eventos, el fallo silencioso en una ejecución real, la espera humana y el aislamiento de los planes paralelos. T16 se sigue en [#105](https://github.com/charlstown/my-aisy-toolkit/issues/105). T15, T17 y los tres ensayos del juez nativo se siguen en [#106](https://github.com/charlstown/my-aisy-toolkit/issues/106).

Para cambios en planificación, entrega o limpieza, usa un repositorio desechable. Contrasta cero, uno y varios candidatos y la precedencia de la ruta explícita al planificar. En el tablero Feature verifica la numeración, una regeneración y un plan histórico. Comprueba que la entrega integra producto, técnica y roadmap y conserva el worktree durante la revisión. Tras la fusión, ensaya la clasificación y la retirada conjunta con planes completados, mixtos, omitidos y bloqueados. Incluye la nota pendiente, `[X]`, la discrepancia local, el rechazo y las dos decisiones sobre un worktree con cambios. Verifica que solo se publican eliminaciones y que no se abre una PR si no hay elegibles. Cuando se autorice un remoto de ensayo en GitHub, comprueba también la asociación de cierre de la issue y la entrega de la PR de mantenimiento. Registra en `verification.md` el alcance local y remoto y las comprobaciones aplazadas. El ensayo y las comprobaciones aplazadas de F3.5 se vinculan desde su [issue de origen](https://github.com/charlstown/my-aisy-toolkit/issues/98).

Verify launcher scenarios independently in the same temporary-HOME run: Claude, Codex, and `both` only when explicitly selected. Confirm exactly one authorization after the local installation, no access to the other agent's root for a single-target run, no root creation when the selected root is absent, literal template reuse without a new `setup-ai.md` fetch, idempotent reruns, and post-copy path/bytes/transient-hash/frontmatter checks. From a second scratch repository, invoke the selected launcher and use discovery only when the session exposes it; otherwise record the limitation. Also verify automatic utils, all `aisy-<name>` destinations, an unchanged aggregate in the final report, and detailed per-artifact failures.

> [!warning] Never verify the launcher against the real home directory
> Testing Step 6 **must** be done with `HOME` pointed at a throwaway scratch directory, never against the maintainer's real `~/.claude/` or `~/.codex/`. There is already a legacy, unrelated `~/.claude/commands/setup-ai.md` on that machine, and nothing in this flow may write, overwrite, move, or delete anything there. A test that touches the real home is a failed test, whatever its result.

**Tools**

The persistent contract test `.github/scripts/verify-setup-fetch-contract.test.sh` checks the written fetch-recovery rules without making network requests. It must cover bootstrap/catalog/artifact direct-download recovery, structural-method memory, exact-URL-only behavior, and the absence of launcher auto-update, including the `CRYPT_E_NO_REVOCATION_CHECK` diagnosis. Manual scratch-repo verification remains necessary for real agent behavior and destination writes.

The `.github/workflows/verify.yml` Windows job runs `verify-aisy-install-matrix.ps1`, `verify-aisy-prefix.ps1`, `verify-observability.ps1`, and `verify-execution-record.ps1`. The first two check simulated installation and catalog naming. `verify-aisy-install-matrix.ps1` also checks, without copying the block text and tolerating a CRLF checkout, that `catalog.yaml` declares `instructions` once with an existing `ai-toolkit/instructions/<name>.md` source, that the begin and end markers each appear exactly once, alone on the source's first and last lines, and that `setup-ai.md`, both launcher templates and `setup-other.md` validate that path and contain the instructions step. The observability runner checks script hashes, event sanitization and storage, rotation and retention, activation, rollback, preservation of existing hooks, inheritance by new worktrees, per-worktree exclusion, `Status`, and foreign Git hooks. The inheritance checks exercise only the route of the Git that runs them: the config hook with 2.54 or later (CI), the hook file with an older Git (local run).

El script [`verify-execution-record.ps1`](../.github/scripts/verify-execution-record.ps1) comprueba el esquema v1 y sus ejemplos publicados, las reglas D1 a D8, la separación de planes concurrentes, el autoignorado, la guarda de `.aisy` versionado, el alcance de la excepción del registro local y la neutralidad nominal. Las pruebas usan repositorios Git desechables.

The unattended runner has `unittest` tests that replace the agent runtime with mocks or fake scripts: `python -m unittest discover -s tools/unattended -p "test_*.py"` (`py -3` also works on Windows). They are run manually; `verify.yml` does not include them. The workflow skills are instructions, verified through disposable Git repositories and agent sessions.

`SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter` usa repositorios Git reales y adaptadores simulados. Comprueba que el prompt omite la señal si falta la suscripción y la incluye si el directorio aparece entre dos sesiones. En el caso de Claude Code también comprueba que la siguiente sesión omite la señal tras retirar el directorio. `ValidFinalResultTests.test_blocked_exits_3_reports_reason_and_stops` verifica que el runner termina con código 3 y muestra el motivo controlado que recibe. El script de contrato y la suite de 38 pruebas del runner pasaron en la validación del lote 3.

## 🔌 Deployment

```mermaid
flowchart LR
    D[Change to distributed artifacts] -->|manual checks in scratch repo| PR[Pull request]
    PR -->|Windows PowerShell checks| M[Merge to main]
    M -->|instantly available, no build| RAW[(raw.githubusercontent.com serves main)]
```

Build command:

```
None. There is no build step: content is served as-is from the main branch.
```

**Local development**

1. Edit shared skills, native agents, setup instructions, observability scripts, or `catalog.yaml` on a working branch.
2. In an empty scratch repo, ask the agent: `Fetch and follow the onboarding instructions from: https://raw.githubusercontent.com/<org>/my-aisy-toolkit/<branch>/setup-ai.md`, pointing at the test branch instead of `main`.
3. Verify literal bytes, transient hashes, frontmatter and `aisy-` destinations for the selected target and automatic utils, then exercise the target-specific global launcher, idempotency, no-auto-update and conditional-discovery paths with a temporary HOME.
4. For Other, verify each candidate against its documented decision and preview. When either observability script changes, update the corresponding SHA-256 in `setup-observability.md` in the same change.

## 📦 Dependencies

**Runtime**

```
None for the Markdown installer. Optional observability requires Windows PowerShell 5.1 (powershell.exe) and Git.
Si se verifica que no hay repositorio, la ejecución local interactiva puede prescindir de Git y de gh.
En repositorios, ambas modalidades interactivas requieren Git con soporte para listar worktrees. Solo el aislamiento puede crear otro worktree.
Las operaciones con PR e issues usan GitHub CLI (gh). El ejecutor desatendido exige un worktree vinculado en la rama declarada.
The optional unattended runner requires Python 3 (standard library only), Git, and an authenticated claude executable on PATH (not a .cmd/.bat launcher).
```

**Dev**

```
No additional packages. The PowerShell checks use Windows PowerShell 5.1 and Git; the runner tests use Python's unittest.
```

GitHub Actions runs `pr-title-check.yml`, `publish-version-tag.yml`, and the `verify.yml` job on `windows-latest`.

## 📐 ADRs (Architecture Decision Records)

### ADR-001: Plain-text instructions interpreted by the agent, not an executable script

**Decision**: `setup-ai` is a natural-language instructions file that the target AI agent reads and executes with its own tools, not a bash script or an npx package.

**Context**: A bash+curl one-liner and an npx wrapper were both evaluated. Both broke the zero-dependencies principle (they require bash or Node to be present) or left out Windows without WSL/Git Bash. The reference repo (FlorianBruniaux/claude-code-ultimate-guide) shows that a Markdown prompt, executed by the agent itself, works just as well and is OS-agnostic.

**Consequences**:
- (+) Works the same on any operating system and with any agent that can read instructions and fetch.
- (+) Zero maintenance surface for a script (no bash or Node versions to support).
- (-) Behavior depends on the agent correctly interpreting natural-language instructions; it's not deterministic like code.
- Mitigation: explicit, step-by-step instructions in `setup-ai.md`, manually verified in a scratch repo before publishing changes.

### ADR-002: Shared skills and native agents

**Decision**: Each distributable skill exists once at `ai-toolkit/skills/<name>/SKILL.md` and is copied byte-for-byte to either agent's native skill destination. Agents remain native artifacts: Claude Markdown under `ai-toolkit/agents/claude/` and Codex TOML under `ai-toolkit/agents/codex/`.

**Context**: Runtime translation made installs non-deterministic. A shared `SKILL.md` preserves a single skill source without asking the installer to reinterpret it, while agents retain the formats their platforms require.

**Consequences**:
- (+) Reproducible, byte-for-byte skill installation for both platforms.
- (+) Deliberate agent differences are explicit and independently reviewable.
- (-) Maintainers must keep the manifest coverage current.
- Mitigation: `AGENTS.md` is the maintenance source of truth and PR review checks `default`, `ui-ux`, and `utils` coverage.

### ADR-003: `catalog.yaml` as an explicit catalog manifest

**Decision**: A single root `catalog.yaml` declares every profile artifact and every automatic `packs.utils` artifact with its literal source path: shared skills under `ai-toolkit/skills/<name>/SKILL.md`, Claude agents under `ai-toolkit/agents/claude/*.md`, and Codex agents under `ai-toolkit/agents/codex/*.toml`. Outside profiles and packs, `instructions` declares the single literal `ai-toolkit/instructions/<name>.md` path of the managed instructions block. After fetching exactly that root manifest, the installer requires `profiles` and a single literal `instructions` path, and validates that every artifact declared for the confirmed target is present with an explicit literal path before it displays profiles or skills, asks for the profile, or constructs the plan; an invalid or incomplete catalog is reported and stops execution before any write. It contains no persistent hashes or other integrity metadata. The installer never derives paths from a profile-folder convention or dynamically lists remote directories.

**Context**: Having the agent list `.claude/commands/` and `.claude/agents/` directly via the GitHub API was considered. It was discarded because it depends on the agent having a tool to list remote directories (not all do), and because an explicit manifest lets profiles be defined independently of the repo's folder structure.

**Consequences**:
- (+) Explicit, versioned definition of what each profile contains, including platform-native agent variants.
- (+) Compatible with any agent that can only fetch a known URL.
- (-) Risk of the manifest drifting out of sync if a skill is added without updating it.
- Mitigation: the manual scratch-repo test (see Testing Strategy) must include checking that every new file in the profile appears in `catalog.yaml`.

### ADR-004: Target selection always by explicit question

**Decision**: `setup-ai` always asks for the target: Claude Code, Codex CLI, explicit `both`, or **Other (experimental)**. Repository folders do not select a target.

**Context**: A heuristic based on whether `.claude/` or `.codex/` already exists in the target repo was considered. It was discarded as the sole mechanism because a first installation (clean repo) has no signal to detect at all, and a silent heuristic could write in the wrong format without the user noticing.

**Consequences**:
- (+) Zero ambiguity: the wrong format is never written due to a failed detection, and a single-target answer cannot trigger the other target as a side effect.
- (-) One extra question even on re-installs where the context was already obvious.

### ADR-005: Shared skills and native agents are separate distributable artifacts

**Decision**: Distributable skills exist only once under `ai-toolkit/skills/<name>/SKILL.md` and are copied byte-for-byte to either platform. Agents are maintained as separate native artifacts under `ai-toolkit/agents/claude/` and `ai-toolkit/agents/codex/`. This repo's local `.claude/` configuration is internal-only and never read by `setup-ai`.

**Context**: Reusing local `.claude/` files or translating one platform's artifacts at install time would couple development tooling to distribution and make output dependent on agent interpretation. Both were discarded in favor of one literal skill source and explicit native agent variants.

**Consequences**:
- (+) Skills install reproducibly and identically on both platforms, without translation.
- (+) Native agent differences are explicit and reviewable.
- (-) Maintainers must update the explicit manifest when adding or moving an artifact.

### ADR-006: Repo-level SemVer via PR-title-driven GitHub Actions and git tags, decoupled from catalog distribution

**Decision**: The repo adopts Semantic Versioning at the repository level: there is no `VERSION` file — the git tag `vX.Y.Z` is the sole source of truth — plus a `CHANGELOG.md` following [Keep a Changelog](https://keepachangelog.com/), still hand-maintained. The tag is computed and pushed automatically by `.github/workflows/publish-version-tag.yml` (via `.github/scripts/compute-next-tag.sh`) from the prefix of the PR title that was just merged to `main`, following the table in `CLAUDE.md` (`release:`→major, `feature:`→minor, `fix:`→patch, `chore:`→no tag). That prefix is validated up front by `.github/workflows/pr-title-check.yml`, a required status check that blocks the merge of any PR whose title doesn't start with one of those four prefixes. The tag is surfaced by a dynamic shields.io badge (`img.shields.io/github/v/tag/...`) in both `README.md` and `README-ES.md`, replacing the previous hand-maintained static badge.

**Context**: Two distinct things could be called "versioning" here, and only one of them changes. (a) *Catalog distribution versioning* — unchanged: `setup-ai` always fetches `main`, there is no version selection for the end user and no SemVer involved in installing or re-installing, exactly as [[product-spec]] states ("always the latest version"); change detection keeps comparing content directly, never version numbers. (b) *Repo versioning* — new, and its only purpose is maintainer visibility: knowing at a glance which state the catalog is in without reading the commit history. Two alternatives that would have collapsed that distinction were discarded: adding a `version` field to `catalog.yaml`, or to each skill's/agent's frontmatter. Both push version numbers into the distribution path, turn every catalog edit into a per-file bump, and invite `setup-ai` to compare versions instead of content — while ADR-003 keeps `catalog.yaml` as a pure "what's in each profile" manifest. Publishing GitHub Releases and pointing the badge at the `/github/v/release/` endpoint was also considered and discarded for now: it adds a publishing step to every release without adding information that plain tags don't already carry; it is left as a possible future improvement if releases ever need attached notes or assets.

**Consequences**:
- (+) The repo's version is visible on the front page and traceable in `CHANGELOG.md`, with no manual badge editing to keep in sync.
- (+) The installation path is untouched: no `version` field enters `catalog.yaml` or any catalog file, so nothing about what users get changes.
- (-) The topmost `CHANGELOG.md` entry can still drift out of sync with the latest git tag, since `CHANGELOG.md` remains hand-maintained while the tag itself is now computed and pushed automatically; there is no `VERSION` file left for either of them to drift from.
- Mitigation: keep adding the version entry to `CHANGELOG.md` as part of the PR that triggers the tag-bumping merge (see the automated process below).
- (-) Until the first tag exists in the repo, the badge renders as "version | no tags found" in red on both READMEs (verified against the shields.io API); it does not break the layout, but it does look like an error.
- Mitigation: `publish-version-tag.yml` publishes the first tag automatically on the first qualifying merge to `main` (`v0.1.0` for the first `feature:`/`fix:`, `v1.0.0` for the first `release:`), no manual step required.
- (-) `github/v/tag` without `sort=semver` picks the most recently created tag, not the highest SemVer, so an out-of-order tag (e.g. a `v0.1.1` hotfix cut after `v0.2.0`) would show the wrong version.
- Mitigation: harmless while releases stay strictly linear; revisit the badge query if maintenance branches ever appear.

**Release process (automated via GitHub Actions)**: the maintainer's whole "release step" is opening a PR titled with the correct prefix (`release:`/`feature:`/`fix:`/`chore:`, case-insensitive, per the table in `CLAUDE.md`). `pr-title-check.yml` runs as a required status check on `opened`/`edited`/`synchronize` and blocks the merge of any PR whose title doesn't start with one of those prefixes. On merge to `main`, `publish-version-tag.yml` reads the merged PR's title prefix and the latest existing `vX.Y.Z` tag, computes the next tag via `.github/scripts/compute-next-tag.sh`, and pushes it — no manual `VERSION` bump, no manual `git tag`/`git push`, and no GitHub Release created. `CHANGELOG.md` remains hand-maintained and is not touched by either workflow.

### ADR-007: Target-scoped canonical launcher without self-update

**Decision**: Step 6 optionally installs exactly the `aisy-setup-ai` launcher for the confirmed target: `/aisy-setup-ai` at `~/.claude/commands/aisy-setup-ai.md` for Claude, or `$aisy-setup-ai` at `~/.codex/skills/aisy-setup-ai/SKILL.md` for Codex (with the documented `~/.agents/` fallback only when `.codex/` is absent). `both` is processed only when explicitly requested. The launcher copies the literal template retained from the bootstrap, never downloads `setup-ai.md` at invocation time, and is successful when path, bytes, transient SHA-256 and frontmatter pass; discovery is conditional. Each retained template embeds the bootstrap engine, Step 4a included; the Codex template handles only `AGENTS.md` and never reads `CLAUDE.md`.

**Discarded alternatives**: dual preflight/all-or-nothing installation; reading or writing both roots after a single-target choice; a self-updating launcher that re-fetches `setup-ai.md`; and creating a missing agent root.

**Why**: The selected target must govern the entire operation. A dual contract caused Codex-only installations to access Claude paths, while self-update added an avoidable GET and possible global write. Target-scoped literal copying retains a simple, auditable launcher and preserves the zero-dependency instruction model.

**Consequences**:
- (+) A Claude-only or Codex-only run has zero reads, checks, or writes in the other agent's launcher root.
- (+) The canonical `aisy-` name avoids collisions and aligns launcher discovery with all distributed skills.
- (+) The separator is a hyphen because Codex `$` mentions and the Agent Skills `name` rules do not accept dots.
- (+) The launcher remains reproducible from its retained bootstrap bytes, without routine network work or hidden updates.
- (-) A missing selected root prevents only that optional global launcher, even though local installation has completed.
- Mitigation: report the exact expected root and do not create it; an explicit future reinstall may retry.
- (-) Runtime discoverability depends on capabilities exposed by the current session.
- Mitigation: use structural verification as sufficient and state discovery unavailability as a limitation, never as a passed test.
- (-) Without self-update, a launcher installed before a template change keeps its previous engine: launchers installed before Step 4a existed do not manage `AGENTS.md` or `CLAUDE.md`.
- Mitigation: rerunning the bootstrap and accepting the launcher replaces it; the READMEs and `CHANGELOG.md` say so.

### ADR-008: Experimental installation derived from official platform documentation

**Decision**: Keep native Claude Code and Codex distribution byte-for-byte under ADR-002 and ADR-005. For Other, use documented project destinations and permit only documented transformations with a verifiable output. Preview every candidate before writing. Agents derive only from Claude definitions and are omitted if the selected platform cannot enforce an equal or stricter tool list. Existing different files require individual authorization. The managed instructions block is not a candidate: it is copied unadapted to the root `AGENTS.md`, under ADR-018, only when the official documentation for that variant confirms that the platform reads that file with no other file or setting to create or change; otherwise it is omitted without reading `AGENTS.md`. Other never reads or writes `CLAUDE.md`.

**Context**: Other platforms can use different names, metadata, invocation conventions, and permission models. Each installation bases its compatibility decisions on current official documentation.

**Consequences**: The repository remains the write boundary, with no global launcher for Other. Unknown capabilities can produce omissions or unverified runtime checks. The versioned catalog and native sources remain the source of candidates.

### ADR-009: Separate opt-in Windows PowerShell observability

**Decision**: Keep the two scripts outside the catalog. A first installation through `setup-ai` or a native launcher can call the separate activation guide with explicit consent. `setup-observability.md` stages and verifies two scripts, then runs `Set-Observability.ps1` with process-scoped `RemoteSigned`. `Observe.ps1` captures native events on Windows.

**Context**: Hook JSON merges, exclusions, idempotency, and rollback need deterministic execution. Windows supplies `powershell.exe` without an extra package. The Windows verification runner follows the repository's existing plain PowerShell checks.

**Consequences**: Activation is off by default and adds no service or resident process. A script change requires updating its pinned hash. Group policy or a download mark can prevent execution. Each hook starts a PowerShell process. ADR-001 still applies to the Markdown installer.

### ADR-010: Git-local storage and asynchronous hook contract

**Decision**:

- **Location.** The writer, `config.local.json` and logs stay in `aisy/observability/` under `git rev-parse --git-common-dir`, with no migration. Tools find them with `git rev-parse --path-format=absolute --git-common-dir` + `/aisy/observability/`, and `Status` prints the absolute paths.
- **Scope.** `Enable`, `Disable` and `Remove` act on every worktree of the clone. The writer records a runtime only if `enabled` is exactly `true`, `runtimes` lists that runtime, and the worktree where the session started has no `off.<runtime>` mark. Only `Disable -Worktree` writes that mark, in the worktree's own Git directory (`git rev-parse --git-path aisy/observability-worktree`); `Enable -Runtime R` clears the marks of the runtimes in R in every worktree. There is no per-worktree activation.
- **Hooks.** Written in `.claude/settings.local.json` and `.codex/hooks.json` of every worktree, appended after existing groups and excluded through `info/exclude`. The hook command stays the same across versions, so Codex keeps its approval.
- **Inheritance.** `Enable` installs a Git `post-checkout` hook. On a branch checkout in a worktree without its `checked` mark, such as the one `git worktree add` performs, it runs the installed copy of `Set-Observability.ps1 -Action Repair`, which writes the same hook files for the runtimes in `runtimes`. With Git 2.54 or later the hook goes in the clone's local config (`hook.aisy-observability`), which Git runs alongside `.git/hooks` and `core.hooksPath` without replacing them. The Windows CI checks exercise this route with `git worktree add` (Git 2.56.1.windows.2); real agent sessions have only used the file route. With an older Git it is written as `<common>/hooks/post-checkout` only when `core.hooksPath` is not set and neither `post-checkout` nor `post-checkout.exe` belongs to someone else (Git for Windows runs the `.exe` when there is no `post-checkout`). Otherwise it is not installed and `Enable` warns.
- **Implementation choices.** The hook runs on every branch checkout, so it uses only shell builtins until the `checked` mark (about 16 ms, against 546 ms for a PoC that launched processes); filtering on the null ref would miss the first checkout after `--no-checkout`. It is generated from a template inside `Set-Observability.ps1`, so setup still downloads two files. It is removed only when byte-identical to that template, and the file is deleted when the config route replaces it, to avoid running twice. Linked worktrees get a copy of `.codex/hooks.json` instead of an empty folder because it survives `git clean -fd` and serves a Codex that reads each worktree's file. `runtimes` lives in the config because hooks files cannot express the clone state: one checkout may be blocked while others are not, and the writer needs a reliable switch when `Disable` cannot edit a file. The writer finds the session's Git directory by walking up to `.git`, without launching Git, and records nothing if it cannot read it. For native hooks, exclusion follows the folder where the session started, not each event's cwd, which changes in Claude Code with `cd` and `EnterWorktree`; `${CLAUDE_PROJECT_DIR}` is stable.
- **Captura.** Los hooks asíncronos conservan el esquema v1. Codex usa un límite de 30 segundos. `Stop` puede perderse y se omite `SessionEnd`. El ID de turno o prompt agrupa actividad nativa. El vínculo de una invocación con una herramienta o agente requiere identificadores explícitos sin conflicto.
- **Señales v2.** Claude Code usa `Observe.ps1 -Invocation`. En Codex, `-Signal` comprueba la evidencia dentro del sandbox y devuelve un recibo. El hook `PostToolUse` autorizado coteja la llamada exclusiva al escritor instalado, el recibo, la configuración, las exclusiones del origen y la transición antes de guardar los metadatos permitidos. Nunca ejecuta la entrada recibida ni abre las rutas contenidas en ella. Deduplica `signal_id` bajo el bloqueo de la invocación. Un recibo por sí solo no garantiza persistencia.
- **Histórico.** La consolidación conserva en `history.json` los agregados diarios del clon, sus dimensiones y sus bases de cálculo. La retención de cada resultado parte de su cierre. Los agregados se deduplican con las fuentes vigentes. Releerlos o retirar el worktree no prolonga `retentionDays`. `ClearHistory` establece un corte para impedir la reconstrucción de los datos borrados.

**Discarded alternatives**: a working-tree folder such as `.aisy/observability/`; a user-level hook in `~/.claude/settings.json`; Claude Code's `WorktreeCreate` hook; repair started by the writer; a `reference-transaction` Git hook; wrapping someone else's `post-checkout` or writing into `core.hooksPath`; excluding a worktree by removing its hooks; a hook file only, which takes the single `post-checkout` slot (`git lfs install` would then complain) and gives no inheritance next to foreign hooks even on a modern Git; writing Codex hooks into `.codex/config.toml` when `hooks.json` is tracked, which requires editing TOML and makes Codex warn about two sources; a separate repair script, which would duplicate the JSON merge that preserves foreign hooks; an empty `.codex/` in linked worktrees; deducing the clone state from the hooks files; running `git` from the writer on each event.

**Context**: Git-local storage protects the installed writer from branch changes and is shared by every worktree. Windows Codex `workspace-write` can deny direct writes under `.git`. The trusted hook persists validated signals without changing sandbox permissions. A working-tree folder would exist once per worktree and `git clean -fdx` would delete it. Claude Code reads hooks only in the worktree where the session starts, and a new worktree has none. Codex 0.175 uses the main checkout's `hooks.json` and its approval in a linked worktree, but only if that worktree has a `.codex/` folder. A user-level hook runs in every repository and duplicates records. `WorktreeCreate` covers only Claude Code's own worktrees, which already copy `settings.local.json`. Repair from the writer cannot guarantee the first session, and `reference-transaction` runs on every reference update without identifying a `--no-checkout` worktree. Touching someone else's Git hooks breaks the rule of preserving them. A mark is needed because Claude Code copies `settings.local.json` into its own worktrees and Codex ignores a linked worktree's file. Appending preserves existing hook order and trust keys. Asynchronous events avoid adding capture latency to agent turns.

**Consequences**:

- **Data lifecycle.** No action deletes logs. `Disable` keeps writer, config, marks and logs. `Remove` deletes writer, installer copy, `post-checkout` script, config and marks once `runtimes` is empty and no worktree's hooks run the writer. Removing a linked worktree keeps its logs; `git worktree remove` and `git worktree prune` delete only its marks. Deleting the main checkout deletes `.git`, and the logs with it. An installation without `runtimes` keeps capturing both runtimes until the next `Enable`, `Disable` or `Remove` initializes it from the hooks present.
- **Locating the data.** `.git` is hidden in Windows Explorer, so people use `Status` or paste the path into the address bar.
- **Moving the repository.** Hooks reference the writer by absolute path and stop recording. The Git hook does not make checkouts fail: the file has no absolute path and the config command checks that the script exists. `Status` detects the old path. Run `git worktree repair` when there are linked worktrees, then `Enable`; Codex asks for trust again.
- Existing agent hooks and Git hooks are preserved. Cleanup touches only closed files. Abrupt termination can lose pending events. Codex events without explicit, unambiguous links remain unattributed. The toolkit records no costs. Inheritance gaps are listed in Known Limitations.

### ADR-011: One feature identity and a Markdown plan format v1

**Decision**: Each feature has one ID, `YYYYMMDD-slug` (`^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$`, at most 40 characters; non-ASCII letters transliterated; on collision the existing ID stays and the new one takes the first free suffix from `-2`). A new folder is named after it. The full grammar is published in [`ai-toolkit/README.md`](../ai-toolkit/README.md#feature-identity-and-plan-format-v1):

- **Frontmatter**: `aisy_plan: 1`, `id`, `title` (single-quoted, equal to the requirements heading), `requirements` (repo-relative path), `issue` (number or `null`), `roadmap` (ID or `null`), `branch`, `depends_on`. No progress counters.
- **Body**: numbered batches; tasks with a unique `Txx`, optional `@agent` and state `[ ]`, `[x]`, `[blocked]` or `[-]`; sub-lines `Check`, `Evidence`, `Reason`. `[x]` requires `Evidence`; `[blocked]` and `[-]` require `Reason`. Checkboxes without `Txx` are doubts, not progress. At most 99 tasks and 8,000 preamble characters; extra detail goes in `design.md`, evidence in `verification.md`.
- **Authority**: an existing v1 `id` is kept. The issue comes from the `Source Issue:` URL and the roadmap item from `Roadmap Item:` (`^[FP]\d+\.\d+$`, stable across phase moves and reserved once retired), both headers of `requirements.md`, which prevail over an older plan. Numbers in prose are context only. `branch` and `requirements` come from the plan, never from the folder name or title. `depends_on` lists verified plan IDs only.
- **Completeness**: at least one task and only `[x]` or `[-]`.
- **Projection**: an external reader may emit one `plan` and one `task` JSONL record per valid v1 plan from a single effective copy (`source`: `worktree`, `branch` or `main`), deriving all counts. The toolkit publishes this contract and ships no projection tool.

Before accepting a plan, Step 5a checks execution against ADR-014 and ADR-015. Group tasks by verifiable outcome when owner, scope and evidence coincide, without task quotas. Preserve requirements, risk coverage and mandatory CI. Identify suites that include E2E and justify each repeat on the same revision with a concrete risk, environment change or required check.

Document exclusive options and the confirmed choice in a linked `design.md`. Until decided, schedule an `@human` decision ahead of dependent work and omit both alternatives. Record the choice as evidence and use `clarify` to include only the selected work and checks before batch review.

**Context**: Identity was inferred from folder names, titles and issue numbers in prose, and checkbox counting mixed notes with tasks. Stable explicit IDs let skills and external readers link requirements, plans, roadmap rows and dependencies without guessing.

**Consequences**: Skills validate the same grammar (`plan-feature` Step 5a). A valid plan with progress is not regenerated; it is edited through `clarify`, which never renumbers tasks or alters completed ones.

### ADR-012: Single effective plan copy and authorized v0 migration

**Decision**: Plans are discovered across `git worktree list --porcelain`, grouped by `id`, preferring the declared branch's worktree, then `git show <branch>:<path>`, then the main working tree. Plan and requirements are read from the same copy, states from different copies are never combined, and an invalid preferred copy is reported rather than bypassed. Writes go to the declared branch's worktree, or to the current checkout if the branch does not exist yet; a branch without a worktree needs a checkout, a worktree or explicit confirmation. A v0 plan (no frontmatter) is read-only, and a version above 1 is skipped. `clarify` migrates a pending v0 plan only with explicit authorization: it keeps the historical path and branch, preserves order, agents, states and evidence, assigns free `Txx` IDs, moves over-limit text to `design.md`, asks for missing evidence instead of downgrading a state, validates the result and leaves v0 untouched on any doubt or concurrent change. A numbered folder gets an ID dated from the requirements' `Created:`.

Before conversion, report execution conflicts by task or batch and propose corrections separately. Preserve existing task IDs and descriptions, assigning IDs only where missing. Simplifying a started plan requires separate explicit authorization. Each discard needs express permission for that task and a recorded `Reason` with `[-]`.

On every run and resume, compare the next action with decisions and completed work across batches. Allow earlier independent work in file order. Stop the affected plan at the first incompatible task, retry, correction or review until the authorized fix is applied. Preserve states and never skip ahead. If the choice is missing, ask interactively or block unattended. Contradictory choices, conflicting completed work or two executable alternatives also block execution before either option. Other plans follow their explicit dependencies.

**Context**: Branches and worktrees hold diverging copies of one plan, and historical plans lack task IDs and may exceed v1 limits. Silent conversion or merging copies could invent progress or lose evidence.

**Consequences**: `implement-feature` executes only valid v1 plans and refers pending v0 plans to `clarify`.

### ADR-013: One writer per plan, isolated worktree, and validated-tree commits

**Decision**:

- Con Git, cada plan usa su rama declarada. Por defecto se crea o reutiliza un worktree aislado. Solo a petición expresa en una sesión interactiva se usa la raíz de la copia actual, incluso si ya es un worktree vinculado.
- Antes de modificar la copia actual, avisar de la pérdida de aislamiento y del efecto sobre rama, archivos, índice y commits. Verificar registro, rama inicial, `HEAD` y destino libre de ocupación en otras copias. Exigir índice y copia limpios, incluidos los archivos sin seguimiento, sin conflictos ni operaciones Git en curso. Solo se admite una importación completa verificada o, ya en la rama declarada, una recuperación atribuible al plan.
- Comprobar que el cambio preservará archivos e índice. Reutilizar la rama activa si corresponde, cambiar a la declarada si existe y está libre o crearla para ejecutar desde el commit exacto de la base verificada. Confirmar rama, commit y estado resultante. Antes de cada despacho, incluidos reintentos, correcciones y juez, volver a verificar ruta, rama y commit esperado.
- Fuera de Git, el orquestador es el único escritor de estados en `plan.md` y de cambios, evidencias y revisiones en `progress.md` (ADR-015). No se importa la carpeta ni se crean commits.
- One writer per plan owns `plan.md`, `progress.md`, Git and publication: the orchestrator in sequential mode, the plan's worker in parallel mode (the coordinator only reads and summarizes). Task agents edit their task's files and return a report. A parallel worker never asks questions; it stops and reports. If workers cannot dispatch task agents and the judge, execution is sequential.
- Con Git, el escritor del plan es también el único emisor del registro de ejecución opcional en su worktree ([ADR-019](#adr-019-presence-activated-execution-record-in-the-plan-worktree)).
- Con Git se verifica la procedencia de la carpeta del plan mediante rutas y hashes de blobs. En aislamiento, la copia principal solo sirve de origen para la importación. En la copia actual se comprueba que el plan seleccionado se puede reutilizar o importar íntegro. Antes del primer cambio de rama se preservan y verifican las fuentes de todos los planes seleccionados, incluidos los que esperan dependencias. Si en una rama nueva o existente falta la carpeta, se recupera desde la fuente fijada para ese ID tras descartar colisiones. Una procedencia incierta detiene el plan.
- With Git, the first dispatch of a task needs a clean worktree. Each `[x]` or `[blocked]` result is one commit with the plan block, its progress entry and the task's changes (`{type}: {id} {Txx} {title}`, without issue-closing syntax).
- Commits use a validated tree: stage only approved paths, `write-tree`, load that tree into a temporary index (`GIT_INDEX_FILE`), commit with hooks active and no pathspec, then verify parent, tree, real index and files.
- For interactive task results and corrections with Git, atomically save the approval, prior index and authorized command in the worktree's private Git directory before staging. Record each attempt before invoking Git and its outcome afterwards. A retry requires the same authorization, command, branch, baseline and exact working changes (paths, blobs, modes and deletions). Every index entry must retain its prior state or match approval. Apply the staging stops above before any retry or skip. Validate an already complete index without staging again.
- Con Git, reanudar tras importar o reutilizar el plan. En modo interactivo, consultar el registro pendiente de resultados o correcciones antes de reconstruir, reparar o despachar trabajo. Si se intentó un commit, comprobar primero el historial y nunca repetirlo. Reutilizar únicamente un commit en la punta de la rama esperada con la base como único padre, tras verificar árbol, asunto, índice real y archivos. Retirar el registro solo tras la verificación. Ante un rechazo de un hook, un intento de commit fallido o cualquier incertidumbre, detener el plan para revisión humana.
- Si existe un registro pendiente sin intento de commit, verificar la aprobación, el historial de intentos de staging, la instantánea exacta de trabajo y el índice antes de continuar. Si falta o se ha revertido la entrada de progreso aprobada, detener la recuperación. Solo sin registro pendiente se admite la reconstrucción ordinaria de un resultado coherente para registrarlo sin repetir la tarea. Si la atribución es ambigua, solicitar revisión humana.

**Context**: Two writers could overwrite state, `git add -A` per batch mixed unrelated work and let a later block drag finished results, and a pathspec commit can record bytes changed after validation. A temporary index separates the approved tree from concurrent staging. Running in the main working tree would break source isolation.

**Consequences**: Failures preserve files, index and commits. Unattended sessions use the weaker protocol of ADR-017.

### ADR-014: Evidence-gated results, explicit dependencies, and conservative delivery

**Decision**:

- A task agent ends with `STATUS: COMPLETED | BLOCKED: <reason>` and `EVIDENCE:`. `[x]` needs a command with its result, a link to an artifact in the plan folder, or, only for `@human` tasks, the person's confirmation. Agents never execute `@human` tasks. Block and insufficient report share a single retry.
- Agents receive only the frontmatter, preamble, current batch heading, their task block, the requirements path and the progress record.
- Antes de aceptar el plan, contrastar cada tarea y su `Check` con los planes relacionados y su orden de entrega. Señalar cada espera imposible y proponer trasladar a una entrega posterior las comprobaciones que exijan la propia publicación. Verificar la integración tras la fusión y el servicio tras el despliegue.
- Proponer una única entrega posterior por despliegue compartido, con los IDs verificados de todos los planes previos en `depends_on`. Estos planes pueden terminar sin esperar la publicación conjunta. Conservar las decisiones humanas de fusión y despliegue y las evidencias por feature. Si falta una entrega responsable o hay varias candidatas, presentar la propuesta a la persona y dejar la asignación fuera de las tareas ejecutables hasta que decida.
- Devolver para reasignación las tareas y comprobaciones que deleguen operaciones reservadas. Los agentes guardan las evidencias extensas en `verification.md`. Solo el escritor actualiza `plan.md` y `progress.md`. Con Git, el escritor registra los resultados verificados en commits, publica la rama y abre o reutiliza la PR al finalizar.
- Resolver exclusivamente los IDs de `depends_on` y repetir la comprobación justo antes de iniciar cada plan. Una dependencia ausente, ambigua, inválida, cíclica, bloqueada o sin resultado verificable impide iniciar los planes afectados. Esperar las dependencias pendientes seleccionadas y continuar con los planes independientes. Compartir archivos solo genera un aviso de posible conflicto.
- Con Git, exigir en la copia efectiva de cada dependencia al menos una tarea, todas en `[x]` o `[-]`, y el resultado y las revisiones exigidas verificados en commits. Una vez cumplidas estas condiciones, el plan dependiente puede comenzar antes de que se abra la PR.
- Sin Git, recorrer recursivamente las dependencias locales, incluso las no seleccionadas o aparentemente terminadas. Exigir una única coincidencia v1 válida por ID y aplicar en solo lectura el mismo criterio de cierre local a cada una. Informar de la cadena que impide avanzar.
- Para cerrar localmente, exigir un plan v1 válido con al menos una tarea identificada, todas en `[x]` con evidencia verificada o `[-]` con autorización expresa y motivo, sin bloqueos y con un `PASS` vigente por cada revisión exigida (ADR-015). Conservar los archivos e informar de ID, carpeta, resultado, recuentos, evidencias, dictámenes y bloqueos sin exigir rama, commits ni PR.
- Con Git, la última tarea de alineación se ejecuta en la rama de la feature y se revisa con su lote. Contrasta producto, técnica, la fila de roadmap vinculada y las demás especificaciones afectadas. Registra con evidencia los documentos que ya están alineados y la ausencia de ítem cuando proceda. Actualiza la fila aplicable en la misma rama.
- La publicación exige un plan completo, registrado, limpio y aprobado, con evidencia de la alineación cuando corresponda. Usa la base y el título acordes con el repositorio y verifica que la PR cierre la issue de origen canónica al fusionarse en GitHub cuando exista. Se puede reanudar un plan completo pendiente de publicación.
- Tras abrir o reutilizar la PR, conserva el worktree. Después de fusionar, `clean-feature` propone una sola decisión para retirar carpetas y worktrees de planes elegibles. La retirada preserva la copia principal y los worktrees ajenos. El descarte exige autorización expresa para los archivos mostrados y revalidación de su identidad y contenido. Solo el registro propio de ejecución verificable puede quedar fuera de la evaluación de suciedad ([ADR-019](#adr-019-presence-activated-execution-record-in-the-plan-worktree)).

**Context**: El flujo exige evidencias verificables y dependencias explícitas. Incluir la alineación en la PR permite revisar las especificaciones junto con el cambio. Git puede retirar archivos ignorados con un worktree, por lo que la limpieza comprueba su contenido antes de retirarlo.

**Consequences**: Evidence is checked for form and relevance, not re-executed, so a fabricated result could pass; batch review and linked verification artifacts mitigate this.

### ADR-015: Versioned task memory and batch review in `progress.md`

**Decision**: El estado de las tareas reside en `plan.md`. Solo el escritor del plan mantiene a su lado `progress.md`, con una entrada vigente por `Txx` y un registro por lote. Al adoptar el protocolo se añade `Batch review: required` al preámbulo sin cambiar la gramática v1. Los identificadores literales del registro se conservan en español en todos los idiomas.

- Antes de avanzar, el `judge` nativo revisa cada lote resuelto no vacío, incluso si se descartaron todas sus tareas. Recibe los requisitos de la punta y el diff completo desde la base original, incluido el plan y las correcciones, excluido `progress.md`, aunque el diff esté vacío.
- Con Git, `Base` y `Punta` identifican commits y `Requisitos` identifica el blob. Se registra en un commit el inicio `in_progress` antes de llamar al juez y en otro el resultado `PASS`, `CHANGES_REQUESTED` o `invalid`. La entrega, las dependencias y el ejecutor desatendido exigen que cada revisión obligatoria tenga un `PASS` versionado vigente que cubra los cambios entregados. La limpieza posterior clasifica por los estados de las tareas en el plan integrado, sin reconstruir revisiones ni despachar jueces.
- Sin Git, antes de adoptar el protocolo o iniciar un lote, guardar instantáneas inmutables fuera de los archivos de trabajo. Inventariar la carpeta inicial por ruta relativa, tipo, modo y SHA-256 del contenido o destino del enlace, sin seguir enlaces. Excluir solo el `progress.md` del plan y el almacenamiento privado de instantáneas. Conservar ambas versiones de los cambios, incluidos binarios y eliminaciones.
- Registrar en `progress.md` la instantánea inicial de cada tarea antes del despacho y, por lote, intentos, resultados, evidencias, bloqueos y rutas con sus versiones anterior y posterior o ausencia de cambios. Cada inicio local `in_progress` fija lote, ciclo, ronda, IDs ordenados, referencias y huellas de los manifiestos de `Base` y `Punta`, y ruta y huella de `Requisitos`. Revalidar inicio y contenido en disco antes de asociar informe, hallazgos y dictamen. Solo un `PASS` verificado permite marcar `approved`.
- Cada ciclo admite dos rondas. Una llamada inválida o interrumpida consume una ronda. Tras una interrupción local solo se recupera un informe nativo completo para esas entradas exactas. En su defecto se registra `invalid` y el motivo. Devolver los hallazgos a la tarea responsable. Agotar las rondas bloquea la tarea o el lote. Otro ciclo exige una corrección identificable o autorización de la persona.
- Al reanudar, antes de cada despacho local y al comprobar el cierre, contrastar ambos registros con las instantáneas, los requisitos, las evidencias y los archivos. Reconstruir en orden los cambios desde cada base, verificar el enlace entre lotes y la última versión esperada en disco. Comprobar la cobertura y el informe final del ciclo activo para las mismas entradas. La pérdida de la marca de adopción, una laguna o un cambio sin justificar impiden acreditar el cierre. Los archivos ajenos creados por otros planes no invalidan una dependencia terminada.
- Con observabilidad activa, el lector contrasta el plan efectivo y los registros de revisión con Git. Cuenta cada lote una vez y conserva sus ciclos, rondas y hallazgos por fecha del dictamen. La aprobación inicial se calcula sobre primeras rondas con `PASS` o `CHANGES_REQUESTED` y la final sobre lotes aprobados o bloqueados. Se distinguen las decisiones, esperas, reanudaciones y reintentos de las correcciones. Un motivo documentado y la tarea afectada se conservan por separado. Sin evidencia de la intervención de origen, el hallazgo queda sin atribuir a una skill.

Step 4e combines Review entries, validation scope and task checks by batch or task ID, including shared criteria once, evidence and reasons for skipped work. Invoke the native judge once per round, with a single initial review per cycle. Stop before any ordinary task or check that repeats this judgment under any name. Move its criteria into the batch review. The judge returns `VERDICT` instead of task `STATUS` and `EVIDENCE`. A valid `PASS` approves the reviewed range. Actionable `CHANGES_REQUESTED` triggers correction and re-review within the round limit. Record malformed or contradictory reports and requests without actionable blockers as `invalid`, leaving the batch unapproved.

A separate opinion requires a cited requirement or project policy mandating an independent decision that can change delivery. Specify the scope, distinct criteria and action for each outcome. Verify the evidence and apply the decision before advancing. Only Step 4e approves the batch.

For interactive corrections with Git, the pending record (ADR-013) binds the approved result to the plan, lot, cycle, round and exact finding by ordinal in the committed `progress.md` report. Verify the verdict commit and report blob against the latest active `CHANGES_REQUESTED` and branch history. Ambiguous attribution stops recovery. Keep the original finding subject and exclude both plan and progress from the correction commit. Recovery adds no dispatch or round. The next ordinary review still counts.

**Context**: The next agent needs earlier results without a second editable state; Git keeps old versions. The mark keeps the obligation verifiable even if `progress.md` is missing. Pinning commits makes the exact reviewed diff reproducible, and versioning each round stops an interruption or runtime change from resetting the limit or turning a lost response into approval.

**Consequences**: Unmarked older plans keep their previous behavior. Missing or stale approval evidence blocks publication and defers cleanup.

El registro de ejecución opcional describe actividad local y se conserva fuera de Git. La memoria persistida de tareas y lotes se sigue leyendo de `progress.md` ([ADR-019](#adr-019-presence-activated-execution-record-in-the-plan-worktree)).

### ADR-016: Separate Python runner for bounded unattended sessions

**Decision**: `tools/unattended/aisy_unattended.py --plan <plan.md> --runtime claude|codex --max-sessions <N> [--session-timeout <s>]` (default 3600) launches one session at a time, each processing at most one task or review correction, with no push, PR or worktree removal. El plan debe estar en un worktree vinculado con la rama declarada activa. El ejecutor rechaza la copia principal y las carpetas fuera de Git. Las excepciones interactivas de ADR-013 no se aplican. The prompt goes through stdin, arguments are a list without a shell, `.cmd`/`.bat` launchers are rejected, no model is pinned, and a timeout or Ctrl+C kills the session's process tree.

- **Result contract**: exactly `{"status": "continue"|"done"|"blocked", "reason": string}`, non-empty reason when blocked, no duplicate keys. The runner revalidates it even when the runtime enforces the schema.
- Antes de cada sesión, el runner comprueba si existe el directorio de suscripción. Si existe, añade la línea `Registro de ejecución: activado` al prompt. La sesión emite los eventos ([ADR-019](#adr-019-presence-activated-execution-record-in-the-plan-worktree)).
- **Claude adapter**: `claude -p --permission-prompts none --permission-mode acceptEdits --output-format json --json-schema <schema> --no-session-persistence`; only `structured_output` of a successful envelope is read. No `--dangerously-skip-permissions`, `bypassPermissions` or `--bare` (the last one ignores the subscription login and `CLAUDE.md`).
- **Codex adapter**: `codex exec -c 'approval_policy="never"' --ephemeral -s workspace-write -C <worktree> --output-schema <file> -o <file> -`. The global `-a never` was not honored in testing.
- **`done`** is accepted only with a clean worktree, every task in `HEAD` resolved and, for marked plans, every batch `approved` with a final `PASS`. The full diff gate stays in the skills.
- **Exit codes**: `0` done, `1` internal error, `2` invalid invocation, `3` blocked, `4` session limit, `5` session failure or invalid result, `130` interrupted.

**Context**: Python allows shell-free arguments, strict JSON validation, timeouts and fake-process tests on Windows and Unix without adding installer dependencies. PowerShell was discarded as less portable and a shell script for its quoting variability. Living outside the distributed tree preserves the installer's zero-runtime rule (ADR-001); `.github/scripts/` was rejected because it belongs to CI.

**Consequences**: Sessions load the user's and project's hooks, instructions and settings and skip the trust dialog, so run it only in trusted repositories. The runner never creates or widens permissions.

### ADR-017: Simplified commits for unattended mode, Claude Code only

**Decision**: Unattended sessions replace the temporary-index protocol with plain, literal, single `git` commands (no environment variables, substitution, chaining or redirection): check branch, `HEAD` and an empty index, `git add -A -- <approved paths>`, verify the index, `git commit -m` with hooks, then verify the result. A mismatch or permission denial ends `blocked` without trying another command form. The user must allow `Bash(git add *)` and `Bash(git commit *)`, plus any other command a task needs. Codex CLI is not supported in this mode.

La regla de permisos requeridos exime las escrituras opcionales del registro. Si se deniega una, el registro se desactiva en silencio para el resto de la sesión y la tarea sigue su flujo habitual ([ADR-019](#adr-019-presence-activated-execution-record-in-the-plan-worktree)).

**Context**: Claude Code denied the commands that use `GIT_INDEX_FILE` even with `Bash(git *)` allowed, and permissions were not to be widened. In a linked worktree the Git directory lies outside Codex's `workspace-write` sandbox, so it cannot create `index.lock`; the sandbox is not widened either.

**Consequences**: Weaker guarantee than ADR-013: anything staged by another process between the last check and the commit is included and only detected afterwards. Interactive mode keeps ADR-013. The runner keeps the Codex adapter and warns on stderr.

### ADR-018: Verified insertion of a managed block into existing instruction files

**Decision**: The installer stays agent-interpreted text (ADR-001). The toolkit's instructions are one managed block in the root `AGENTS.md`, and Claude Code loads it through an `@AGENTS.md` import in `CLAUDE.md`. Step 4a of `setup-ai.md`, both launcher templates and 4.5 of `setup-other.md` apply the same rules, without `CLAUDE.md` in Codex-only runs and in Other:

- **Ownership.** The toolkit owns only the span from the `aisy-toolkit:begin` line through the `aisy-toolkit:end` line; in `CLAUDE.md` it only appends the import line. A marker counts only alone on its line. Only one marker, duplicated or nested markers, or an end before the begin mean no write and `failed`, and so does an instruction file that is a symbolic link or junction (a `CLAUDE.md` link to `AGENTS.md` counts as imported).
- **Activación posterior.** El comentario de `ai-toolkit/instructions/agents-block.md` remite «Activa la observabilidad» a `Enable` en la guía de ADR-009 incluso cuando se pospone la activación. Leerlo no concede permiso. Se mantienen los permisos de inserción y las reglas de importación de Claude Code.
- **Authorization.** Appending the block to an existing `AGENTS.md`, adding the import to existing Claude instructions and changing a block that differs from the source share one question; a different block offers overwrite, realign (the source's markers and content plus every other line the block had) or leave. Creating `CLAUDE.md` also needs that confirmation when `.claude/CLAUDE.md` exists without the import, or when the person already had an `AGENTS.md` and there is a `CLAUDE.local.md` or a `CLAUDE.md` in a folder above the repository (only their presence is checked, and they are assumed absent when it cannot be). Otherwise, missing files are created without asking. Only an explicit answer writes what needs confirmation. Declining the append or the import leaves every instruction file untouched, including those that would not have needed confirmation. A block equal to the source, ignoring line endings, is `unchanged`.
- **Writing.** Each file is read again right before writing; if it changed, it is classified again, link check included, and asked about again if it still needs confirmation. The block or the import is appended at the end; overwrite or realign replaces only the marker span. Encoding, BOM and line endings are kept, and inserted lines use the file's line ending. `AGENTS.md` is written first and `CLAUDE.md` only if `AGENTS.md` ends with a verified or kept block.
- **Verification.** The original bytes from that last read are kept, in memory only. Every written file is read back: a created `AGENTS.md` must match the source SHA-256, a changed file must keep every byte outside the block or appended lines, and a realigned block must still contain every non-marker line it had. If writing or verification fails on an existing file, the original bytes are written back and the re-read SHA-256 decides whether the file is intact; it is recorded as `failed` stating whether the restore worked, and a failed restore is reported as a file left modified. If the file did not exist, it is recorded as `failed` with the cause and a possible partial file is reported with its path; it is never deleted.

**Discarded alternatives**: a symbolic link between `CLAUDE.md` and `AGENTS.md` (problems on Windows); duplicated sections per file (they drift apart); a sentence pointing to `AGENTS.md` (Claude Code does not load it); generating or replacing whole files; `.claude/rules/` (Codex does not read it); replacing a different block without asking, as issue #82 first proposed; inserting the block at the top of the file; an executable helper to splice and check the files, which would break ADR-001's zero-runtime installer; and a backup file or persisted hashes, which would write outside the boundary or put integrity metadata in the catalog (ADR-003).

**Context**: Skills and agents belong to the toolkit, so they are simply compared and replaced. Instruction files belong to the person, and a misapplied rule in an agent-interpreted installer could destroy their content with no executable to test beforehand. Real non-interactive sessions with Claude Code 2.1.346 and Codex CLI 0.177.4 confirmed the loading behavior this design relies on. Claude Code reads `AGENTS.md` by itself only when there is no `CLAUDE.md`, `CLAUDE.local.md`, `.claude/CLAUDE.md` or `CLAUDE.md` in a parent folder, and loads it through `@AGENTS.md`, `@./AGENTS.md` or, from `.claude/CLAUDE.md`, `@../AGENTS.md`. Codex ignores `CLAUDE.md`, does not expand `@`, skips `AGENTS.md` when `AGENTS.override.md` exists, and loads only the first 32768 bytes of project instructions, counted across files. Appending keeps the person's text first and unchanged, so its preservation is a prefix check, but a long file loses its end first in Codex.

**Consequences**:
- (+) A correct run changes no byte outside the block and the appended import line, and no instruction file when the person declines the append or the import.
- (+) The bootstrap, both launchers and Other behave the same way with the person's files.
- (-) The rules are written four times (Step 4a, both launcher templates and 4.5 of `setup-other.md`) and must be kept in sync by hand.
- Mitigation: CI checks that each copy contains the step and its markers; reviews compare the copies rule by rule.
- (-) As with ADR-001, correctness depends on the agent following the rules, and there is no executable to test.
- Mitigation: read-back checks against the transient SHA-256 and the retained original bytes, restore on failure, static CI checks of the block source and of the step in every installer, and manual scenarios in disposable repositories (see Testing Strategy).
- (-) A realigned block still differs from the source, so every rerun asks again. Removing the block is manual.
- (-) Codex may not load a block appended to a long `AGENTS.md`, or any block when `AGENTS.override.md` exists.
- Mitigation: Codex targets warn before asking and again in the report.

### ADR-019: Presence-activated execution record in the plan worktree

**Decisión**. El escritor de ADR-013 publica actividad local mediante un registro opcional y separado. Los estados persistidos siguen en `plan.md` y la memoria de tareas y lotes en `progress.md` (ADR-015). La gramática v1 se conserva. El consumidor usa [Reading precedence](../ai-toolkit/README.md#reading-precedence) y cruza el registro con la [proyección JSONL](../ai-toolkit/README.md#jsonl-projection) por (`plan`, `task`).

La observabilidad opcional usa D1–D8 para interpretar la serie de cada worktree. Distingue el origen y la vida del directorio cuando se reutilizan rutas u ordinales. Un conflicto conserva la incertidumbre aunque caduque parte de la evidencia. La captura de invocaciones no activa esta suscripción. Al retirar un worktree termina su actividad vigente y el histórico del trabajo ya consolidado sigue disponible hasta su vencimiento en el Git común (ADR-010).

**Activación y almacenamiento**

- La identidad del clon es su directorio Git común, obtenido con `git rev-parse --path-format=absolute --git-common-dir`. La identidad del worktree es su ruta en `git worktree list --porcelain`. La suscripción se comprueba mediante la existencia del directorio `<git-common-dir>/aisy/execution/`, sin inspeccionar su contenido.
- En interactivo se comprueba la suscripción antes de cada escritura. En paralelo el coordinador comunica su comprobación a cada worker y solo los workers emiten. En desatendido el runner comprueba la presencia antes de cada sesión y, si está activa, añade `Registro de ejecución: activado` al prompt. Solo la sesión emite. En Claude Code desatendido la señal autoriza la emisión hasta el cierre de la sesión, sin volver a consultar el directorio de suscripción. Si se retira, el runner aplica la baja al iniciar la siguiente sesión. La skill omite las incidencias del registro en los mensajes, los informes y `reason`, que conserva el motivo real de intervención.
- Cada evento ocupa una línea JSON en `<W>/.aisy/execution/<plan>/NNNN-start.json` o `NNNN-end.json`. Antes de emitir, el escritor comprueba que `git ls-files -- .aisy` no devuelve rutas. Crea `<W>/.aisy/execution/.gitignore` con una sola regla `*` antes de cualquier evento. Un marcador con otro contenido desactiva la emisión.
- El escritor usa la herramienta nativa de ficheros, sin shell, hooks, PID ni variables de entorno para emitir. Crea cada fichero una vez. Una comprobación o escritura fallida, una colisión o una denegación desactiva el registro en silencio para el resto de la sesión, sin reintento ni cambio en el resultado del plan. La limpieza posterior a la fusión verifica el registro propio de `.aisy/execution` antes de excluirlo de la comprobación de archivos ignorados. Los eventos desaparecen cuando se retira el worktree conforme a esa comprobación.
- Para asignar `exec` se consultan únicamente los nombres de las entradas `NNNN-start.json` o `NNNN-end.json` del directorio del plan, incluyendo nombres ocupados por escrituras parciales. Se toma el mayor ordinal más uno, o `1` si no hay entradas, y se comprueba que ambos nombres de destino están libres. Se usa el ordinal en memoria hasta el cierre. Los nombres sirven solo para reservar rutas de escritura. El escritor no abre los JSON, no usa el registro para seleccionar tareas ni deriva estados de él. Si no puede comprobar los nombres de forma fiable o se llega al límite de `9999`, aplica fallo silencioso. La numeración se conserva mientras exista ese directorio en el worktree. Tras retirar el worktree termina la serie local.

**Esquema v1**

- Campos comunes de ambos eventos. `aisy_execution` es el entero `1`, `kind` es `"task"`, `event` coincide con el sufijo del fichero (`"start"` o `"end"`), `plan` es el ID v1 y `task` es su identificador `Txx`. `exec` es un entero entre `1` y `9999` con cuatro dígitos en el nombre del fichero, rellenados con ceros a la izquierda.
- Un inicio lleva `baseline`, el ID completo del commit base verificado en 4a. Puede llevar `agent`, la asignación del plan sin `@`, y `mode`, uno de `sequential`, `parallel` o `unattended`. Los opcionales se omiten cuando no se consignan.
- Un cierre lleva `outcome`. Para `completed` o `blocked`, requiere `commit` con el ID completo del commit de resultado verificado y omite `cause`. Para `stopped`, omite `commit` y puede llevar `cause` con uno de estos valores: `review_required` (parada para revisión), `dispatch_unavailable` (ejecutor no disponible), `result_unverified` (fallo al registrar o verificar el resultado), `permission_denied` (permiso requerido por el flujo de la tarea, ajeno a la emisión) u `other` (otra parada controlada). Si aplican varios, se registra el que determinó la parada.
- No se guardan explicaciones, evidencias ni marcas de tiempo. El consumidor usa el mtime del fichero como hora aproximada del evento. Omite campos desconocidos en versiones admitidas y pospone los ficheros incompletos hasta el siguiente sondeo.

**Ciclo de vida**

1. El escritor emite el inicio tras las comprobaciones de 4a, justo antes del primer despacho de 4b. Para `@human` emite en 4a-bis justo antes de presentar la acción en secuencial. La espera humana en paralelo y desatendido se deriva del plan.
2. Solo después de que 4d verifique el commit se emite `completed` para `[x]` o `blocked` para `[blocked]`. Si el escritor se detiene de forma controlada tras el inicio sin commit de resultado, emite `stopped`. Si Git pudo haber registrado el resultado pero no pudo verificarse, se deja el inicio abierto para la derivación por Git. Cada inicio tiene como máximo un cierre. Una interrupción abrupta puede dejar solo el inicio.
3. Los reintentos comparten el inicio y cierre de la misma ejecución. La recuperación de resultados, la revisión de lotes y sus correcciones, `[-]`, la adopción, la importación, la finalización y la limpieza se observan por el plan, `progress.md` o Git según corresponda.

**Derivación para consumidores**

Resolver primero D1 y D2. Comprobar la vigencia de los inicios sin cierre con D4 a D6. Aplicar D3 a los inicios que perdieron vigencia y D8 a las ejecuciones que siguen vigentes. Aplicar D7 solo a una ejecución vigente sin conflicto.

La clave publicada de deduplicación es (`plan`, `exec`). Para aplicarla, conservar la procedencia de los eventos (clon, ruta del worktree y directorio del plan) y distinguir cada serie hasta resolver vigencia y conflictos. Correlacionar solo los ficheros presentes en esa serie en el sondeo. Al retirarse el worktree o desaparecer el directorio del plan, descartar su serie de la vista actual y de la caché de correlación, aunque se reutilice la ruta.

1. **D1. Cierre explícito.** Conservar el primer cierre válido de la misma serie de origen que el inicio, con la misma clave (`plan`, `exec`) y el mismo `task`. Una colisión de los tres campos entre series mantiene sus ejecuciones separadas. El estado persistido del plan prevalece ante una discrepancia.
2. **D2. Cierre por resultado.** Si falta el cierre, buscar el primer commit de resultado verificable de ese `Txx` posterior a `baseline` en la historia de la rama del plan, cotejando el asunto de 4d y el bloque de resultado del plan en ese commit. Derivar el desenlace de ese bloque aunque el HEAD se haya movido.
3. **D3. Inicio superado.** Si un inicio sin cierre perdió vigencia según D4 a D6, clasificarlo como superado cuando haya un inicio posterior verificable del mismo plan. Dentro de la misma serie del worktree, un `exec` mayor ordena los inicios. Si falta un sucesor verificable, se mantiene la clasificación obsoleta.
4. **D4. Worktree obsoleto.** Si el worktree desapareció o dejó de tener la rama declarada en el plan efectivo, el inicio restante es obsoleto.
5. **D5. Base obsoleta.** Si el HEAD del worktree difiere de `baseline`, el inicio restante es obsoleto.
6. **D6. Tarea resuelta.** Si la tarea ya está `[x]` o `[-]` en el plan efectivo, el inicio restante es obsoleto.
7. **D7. Actividad sin confirmar.** El inicio restante se presenta como «iniciada, sin confirmar», salvo señal de vida propia del consumidor. Si supera el tiempo máximo del consumidor sin confirmación, se presenta como «posiblemente interrumpida». El toolkit no emite latidos.
8. **D8. Conflicto incierto.** Dos o más ejecuciones vigentes y sin cierre del mismo plan tras aplicar D1, D2 y D4 a D6 quedan sin confirmar. Esto incluye dos inicios en la misma serie con valores distintos de `exec`, igual base vigente y ambas tareas pendientes. Se conserva la procedencia de los ficheros al detectar el conflicto.

**Reglas de diseño comprobables**

- **R1.** Los artefactos distribuibles (`ai-toolkit/` y `catalog.yaml`) omiten nombres de consumidores concretos. CI comprueba esta neutralidad nominal.
- **R2.** El contrato se publica en el README del toolkit bajo `aisy_execution: 1`. Los lectores ignoran campos desconocidos. Una versión admite adiciones compatibles. Un cambio incompatible requiere una versión nueva.
- **R3.** La presencia activa la emisión. El escritor solo crea eventos inmutables y cualquier fallo del registro es silencioso.
- **R4.** Cada plan tiene un único emisor, su escritor según ADR-013. Se conservan los prompts de agentes y del judge.
- **R5.** El registro queda fuera de `git status`, commits y publicación. Se conservan las comprobaciones de 4a, 4c y 4d.
- **R6.** El inicio sigue a las comprobaciones de 4a. Un cierre con resultado sigue al commit verificado de 4d.
- **R7.** El lector puede cotejar los identificadores, la base y el resultado con Git y el plan. El nombre del fichero verifica la secuencia y el tipo de evento. Los valores opcionales se cotejan con la asignación y el modo del despacho, y `cause` con la enumeración.
- **R8.** Cualquier punto nuevo del ciclo de vida amplía el contrato publicado mediante esta vía de emisión.
- **R9.** El consumidor solo crea o elimina el directorio de suscripción. Las skills, ajustes y hooks quedan fuera de la integración.

**Alternativas y consecuencias**. Se descartó añadir un estado «en curso» a `plan.md` porque una sesión interrumpida lo dejaría persistido sin resultado. Un fichero mutable compartido o un latido introducirían coordinación y escrituras repetidas. Escribir bajo el directorio Git introduciría dependencias de permisos del runtime. Los ficheros inmutables y locales permiten detectar una escritura interrumpida sin tocar el plan. La vigencia sigue siendo una inferencia y la precisión del mtime y la disponibilidad de las herramientas nativas se comprueban en la verificación por runtime.

## ⚠️ Known Limitations

- CI verifies the simulated installation matrix, prefix contract, observability scripts, and execution record contract. The network-free shell test for setup fetch recovery runs separately. Checking the behavior of installation in a real agent session still requires a scratch repo.
- Other is experimental and project-scoped. The evidence available for each product and session determines which artifacts can be installed and which checks can be verified.
- La observabilidad requiere Windows. En [el ensayo autenticado de Codex CLI 0.180.0](https://github.com/charlstown/my-aisy-toolkit/blob/70a179508d10de17257c83d628b1969114959c09/specs/20261219-observabilidad-de-las-skills/verification.md#t11--flujo-autenticado-de-codex-tras-t13), el operador recordó la sintaxis de las señales. El informe acreditó dos entregas de documentos y una implementación parcial con `workspace-write` y `unelevated`. Se verificaron 17 señales v2 y tres huellas. Tres etiquetas de agente con barras quedaron sin atribución. No se acreditaron métricas por agente ni la captura autenticada con MXC. La comprobación de invocaciones en Claude Code sigue pendiente en [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111).
- Observability may lose asynchronous events on exit. Use `UserPromptSubmit` to count prompts or turns and `Report` for skill invocations. Claude Code main-session events do not supply model or token counts, and neither runtime's hooks expose cost.
- Observability inheritance was verified with `git worktree add` in disposable repositories: the `post-checkout` file route on Git 2.52 and the Git config route on Git 2.56 in CI. A tool that runs a Git older than 2.54 ignores the config hook without warning. Real Claude Code and Codex sessions in a worktree inherited through the file route recorded events; none has used the config route; whether Codex asks to approve the hooks again there, and Claude Code's trust dialog there, are not verified. Codex relies on 0.175 using the main checkout's hooks and approval, and a version that reads each worktree's file would need approval in every worktree.
- Accepted inheritance gaps, where `Status` shows the `Repair` command: Git older than 2.54 with `core.hooksPath` or someone else's `post-checkout` or `post-checkout.exe` (until Git is updated and `Enable` runs again); `git worktree add --no-checkout` (prepared on the first checkout of a branch); after `git clean -fdx`, which deletes the hooks files but not the `checked` mark, so the Git hook does not add them again (`-fd` keeps them); `claude --worktree` and `EnterWorktree` for Codex (Claude Code copies its own file); and `codex --worktree` for both runtimes, deduced from Codex's code. A repository that tracks any file under `.codex/` gives Codex a `.codex/` folder in every worktree; the toolkit never adds one.
- Observability does not capture where a hooks file is tracked: a tracked `.claude/settings.local.json` excludes that worktree, and a tracked `.codex/hooks.json` in the main checkout excludes Codex in every worktree. In a bare repository with worktrees Codex is skipped, because its behavior there is unverified; Claude Code works per worktree. Claude Code on Windows reads settings only from the folder where the session starts, so sessions opened in a subfolder do not record; Codex was not tested there. `Enable` running in parallel with `Repair` is not protected.
- Codex CLI support is best-effort. Real sessions (0.175.0) exercised native-agent planning, integration-branch resolution, the former spec audit in `clean-feature` and the `@human` pause; task delegation, parallel execution, publication and the `quick-fix` hand-off remain unverified, and unattended mode is unsupported.
- Unattended mode was verified end to end only with Claude Code on Windows, with one two-task batch. Judge corrections, batch blocking, interrupted-session recovery and the minimal permission rules were not exercised in real sessions.
- El registro de ejecución solo cubre worktrees dentro del directorio de trabajo de la sesión. Si el repositorio versiona alguna ruta bajo `.aisy/`, la guarda desactiva la emisión.
- El mtime del fichero da una hora aproximada del evento y depende del sistema de archivos. Las correcciones de lote carecen de eventos propios. Su resultado se consulta en `progress.md` y en Git.
- El registro requiere Git con soporte para worktrees y acceso al directorio Git común. Sin estos requisitos, se omite la emisión en silencio.
- En aislamiento, las ramas nuevas parten del `HEAD` de la copia principal. En la copia actual parten del commit de la base verificada. Una dependencia aprobada puede habilitar la ejecución antes de integrarse en esa base.
- Para resolver `depends_on`, con Git se consulta la copia efectiva del plan y sin Git se buscan los planes en la carpeta inicial. Una dependencia que ya no se pueda localizar impide avanzar.
- A realigned block still differs from the source, so each rerun asks again. Removing the block is manual. Codex may not load a block appended to a long `AGENTS.md` (32 KiB) or any block when `AGENTS.override.md` exists. A launcher installed before Step 4a does not manage the instruction files until the bootstrap is rerun.
- Shared skills and each platform's native agents are maintained manually; changes require keeping their explicit `catalog.yaml` entries current.
- Requests to `raw.githubusercontent.com` are anonymous and subject to GitHub's unauthenticated rate limit.
- Correct installation depends on the target agent faithfully following the natural-language instructions in `setup-ai.md`; there's no deterministic behavior guarantee like with a script.
- The Codex global destination (`~/.codex/skills/aisy-setup-ai/SKILL.md`, fallback `~/.agents/skills/aisy-setup-ai/SKILL.md`) is best-effort until verified in a real Codex CLI install. If discovery differs, the launcher is inert rather than destructive; the selected-target contract and structural checks remain intact.
- Launchers do not self-update. Updating or reinstalling the toolkit is an explicit `setup-ai` maintenance action, not a background template refresh.
- Step 6 can verify the selected written file, its bytes, transient SHA-256 and native frontmatter in a temporary HOME, but executable discovery/invocation is only asserted when the active session exposes a supported discovery check. It reports that limitation explicitly rather than treating it as a failed structural installation.

## ❓ Discovery

- [x] ~~Will `catalog.yaml` need to be split into several files if the number of profiles or skills grows a lot?~~ → No: profiles are not expected to grow that much for now; a single `catalog.yaml` is assumed sufficient.
