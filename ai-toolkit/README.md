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
| `aisy-specify-feature` | Turns an idea, issue, URL, document, or roadmap into a numbered folder with `requirements.md`. |
| `aisy-plan-feature` | Generates an actionable `plan.md` from requirements and assigns each task to the right agent. |
| `aisy-implement-feature` | Executes pending plans and manages dependencies, retries, and task status. |
| `aisy-clean-feature` | Aligns root specs with a completed feature, archives its folder, and closes the related issue. |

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
| `aisy-clarify` | Finds the *gaps*, inconsistencies, and open decisions in any document, resolves them with you, and consolidates the decisions in the file. |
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
title: 'Contrato de plan'
requirements: specs/20261210-contrato-plan/requirements.md
issue: 42
roadmap: F1.2
branch: feature/contrato-plan
depends_on: []
---

# Plan · Contrato de plan

El diseño y la evidencia ampliada pueden mantenerse junto al plan.

## Lote 1 · Contrato

- [x] T01 · @tester · Verificar la gramática: comprobar el formato desde la skill de planificación.
  - Evidence: [Resultado de comprobación](verification.md#gramática)
- [-] T02 · Retirar el ejemplo anterior: dejar únicamente el artefacto vigente.
  - Reason: Su contenido ya figura en la guía compartida.

## Lote 2 · Transición

- [blocked] T03 · @tester · Revisar un plan migrado: comprobar los identificadores y la evidencia original.
  - Reason: Falta la evidencia que acredita una tarea histórica completada.
- [ ] T04 · @judge · Revisar la entrega: cotejar el plan y los resultados.
  - Check: El agente de revisión puede seguir los enlaces de evidencia.

## Dudas

- [ ] Doubt: Revisar el texto del ejemplo de documentación.
```

- **Frontmatter:** `aisy_plan`, `id`, `title`, `requirements` (path relative to the repository root), `issue` (number or `null`), `roadmap` (ID or `null`), `branch` (the declared branch name; it may not exist until implementation), `depends_on`. It stores no counters. A plan may keep a historical `branch` or `requirements` after migration.
- **Title:** generation and migration write `title` as a single-quoted YAML string, doubling apostrophes within the value. On readback it must decode to the exact heading text in `requirements.md`.
- **Batches:** `^## \S+ (\d+) · (.{1,80})$`, numbered from 1. The preamble runs from the end of the frontmatter to the first batch heading. Any other `## ` heading (such as `## Dudas`) ends the current batch, so a `Txx` below it sits outside a batch.
- **Batch review:** the exact preamble line `Batch review: required`, added by `aisy-implement-feature` when it first executes the plan, makes a verified batch approval mandatory for every batch with tasks: without it the plan cannot be published, does not count as a completed dependency, and is not cleaned up by `aisy-clean-feature`. Whoever edits the preamble must keep this line.
- **Tasks:** `^- \[( |x|blocked|-)\] (T\d{2}) · (?:@([a-z0-9][a-z0-9-]*) · )?([^:\n]{1,80}): (.{1,500})$`. The `@agent` section is omitted when the repository defines no agents. Every task sits inside a batch.
- **Sub-lines:** `^  - (Check|Evidence|Reason): (.{1,300})$`, at most one contiguous sub-line per label.
- **States:** `[ ]` pending (admits `Check`), `[x]` done (requires `Evidence`), `[blocked]` blocked (requires `Reason`), `[-]` dropped (requires `Reason`). A reader normalizes `[X]` as `[x]`; written output always uses `[x]`.
- **Doubts:** any checkbox without `Txx`. They are notes and never count as progress. `aisy-clarify` writes them as `- [ ] Doubt: ...` outside any batch (for example under `## Dudas`).
- **Uniqueness and additions:** each `Txx` is unique in the plan and file order is the traversal order. When editing, a new task takes the highest existing ID plus one.
- **Limits:** at most 99 tasks and 8,000 characters of preamble. Work beyond `T99` goes in another plan; excess detail goes in `design.md`. `aisy-plan-feature` validates all of this in its step 5a before reporting success.
- **Completeness:** `aisy-clean-feature` treats a plan as complete when it has at least one identified task and only `[x]` or `[-]` states. The remaining closing criteria must still be reviewed.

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
{"kind":"task","plan":"20261210-contrato-plan","task":"T04","batch":2,"agent":"judge","state":" ","title":"Revisar la entrega","reason":null}
```

## Maintenance

- Change a skill only in `skills/<name>/SKILL.md`, then review its path in the root `../catalog.yaml`; do not move or duplicate the manifest.
- Change an agent only in its corresponding native variant.
- When profiles or utils change, check that `default`, `ui-ux`, and `utils` retain their intended coverage for both platforms.

The repository's mandatory maintenance rules are in [`../AGENTS.md`](../AGENTS.md).
