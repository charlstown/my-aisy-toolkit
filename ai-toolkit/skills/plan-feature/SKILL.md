---
name: aisy-plan-feature
description: Uses the requirements.md path or discovers the requirements, asks up to 3 critical gap questions if needed, and generates a numbered plan.md with tasks assigned to suitable native agents. The last task aligns specifications with the implemented delivery. Trigger when the user says "plan-feature", "genera el plan", "planifica esta feature", "crea el plan.md", or invokes /aisy-plan-feature.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Optional local observability

On invocation in a trusted Windows Git worktree, use `git rev-parse --path-format=absolute --git-common-dir` to locate the installed `<git-common-dir>/aisy/observability/Observe.ps1`. Require `"enabled": true` in adjacent `config.local.json`. The writer checks runtime and worktree exclusions. Never enable capture, request access for it or write logs directly. If unavailable, denied, failing or missing an ID, silently continue without capture.

Check the first six lines of the installed writer for `-Signal` or `-Invocation` support (it uses `$args`, invisible to `Get-Command`). Skip capture if the installed writer lacks both switches. In Codex with `-Signal`, send each signal in order as a separate PowerShell command in its originating worktree. Use this exact single line with compact ASCII JSON and absolute paths using `/`. No variables, wrappers or other commands.

```powershell
'<json>' | powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '<writer>' -Runtime codex -Signal
```

Replace both placeholders. Skip capture if the writer path contains a single quote. Use the start receipt's `AISY2` JSON `invocation_id`. PostToolUse persists metadata asynchronously. If the receipt is missing, silently continue without capture. For Claude Code or an older Codex writer, require `-Invocation` and send each UTF-8 JSON object via stdin to `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<writer>" -Runtime claude -Invocation` (use `-Runtime codex` for older Codex writers). Exclude conversation, secrets, arguments and tool I/O.

- On entry send `{"event":"start","skill":"aisy-plan-feature","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

If available directly from the runtime, include `session_id` and `execution_id` (Codex turn ID or Claude prompt ID) on `start` and each related activity. Add `parent_id` on a nested start only for a verified calling invocation. Never infer ownership from a shared turn, timing or name.

Send `{"event":"activity","invocation_id":"<id>","activity":"<category>"}` with the indicated fields per activity. For each direct call use `tool` with `tool_call_id` or `agent` with `agent_id`. Require native IDs tied to this invocation. Skip capture calls and leave uncertain links unattributed. The orchestrator sends these signals, including the v1 `plan` ID once resolved.

Use a distinct positive integer `decision` per question in this invocation. Reuse it for `clarification` when asking, `intervention` if work must wait, `decision` for a confirmed choice and `resume` when work actually resumes after the answer. Send no question or answer text.

## Instructions

Follow these steps in order. **The planner** means whoever generates the plan, as selected in Step 5.

### Step 1 — Locate the requirements.md

The user may pass the path to the `requirements.md` as an argument to the skill, or mention it in their message.

- If a path was provided, use it directly and skip discovery.
- Otherwise use `Glob` to find all `specs/*/requirements.md`, including features without a `plan.md`.
  - With no matches, inform the user and stop.
  - With exactly one match, use it and continue without a selection or confirmation question.
  - With multiple matches, ask which file to use with `AskUserQuestion` (one question with the paths found as options).

Read the selected `requirements.md` with `Read`.

Then derive the plan metadata from it (the requirements prevail over any earlier plan):

- `requirements`: the path relative to the repository root.
- `issue`: the number taken from the URL in `Source Issue:`, or `null` if the field is missing. Numbers cited in prose are context, not identity.
- `roadmap`: the literal ID in `Roadmap Item:` (`^[FP]\d+\.\d+$`), or `null`.
- `branch`: the value of `Feature Branch:`.
- `id`: an existing v1 plan keeps its `id`. Otherwise, if the `specs/{folder}/` name is a valid v1 ID, use it. If it is not (for example an older numbered folder such as `005-estado-fiable-...`), propose `YYYYMMDD-slug` with the date from `Created:` in the requirements and the slug rules of Steps 2–3 of `aisy-specify-feature` (transliteration, collisions, at most 40 characters), keeping the historical folder path and branch. If `Created:` is missing, ask the person for the creation date before proposing the ID.
- Feature name: the text of the `# ` heading of `requirements.md`, with any leading feature-number prefix removed once. Keep its spaces, accents and punctuation. Derive `title` after classifying the existing plan.
- `depends_on`: preserve an existing v1 plan's dependency list unless the user changes it. Verify each ID against existing plans before recording it. Use `[]` for a new plan with no dependencies.

With capture active, send `selection` for this `plan` with the selection's `decision` number if applicable and any verified `issue` (positive integer) and `roadmap` ID from the selected requirements. Omit unknown fields. A preserved plan is never a delivery.

Check whether `specs/{folder}/plan.md` already exists:

- **v1 (frontmatter `aisy_plan: 1`) with any task in a state other than `[ ]`**: keep it, do not overwrite it, and refer the user to {invoke aisy-clarify} to edit it. Stop and show no success block.
- **v0 (no frontmatter)**: read it on a best-effort, read-only basis. If any checkbox is already marked, do not overwrite it and refer the user to {invoke aisy-clarify}, which offers the authorized v0 to v1 migration; it is not done here. Stop and show no success block.
- **`aisy_plan` greater than 1**: skip it with a warning and do not modify it. Stop and show no success block.
- **Only `[ ]` tasks**: it may be regenerated. If its frontmatter disagrees with the requirements, report the discrepancy and use the requirements. If an existing v1 plan and the requirements declare different branches, stop and ask to reconcile the identity before regenerating. If resolving alternatives would discard an existing task, preserve the plan and route the change through {invoke aisy-clarify} Step 1p.

For a new or regenerated plan, derive the visible title independently of its canonical ID, branch, folder and dependency links:

- Read the effective `specs/*/plan.md` copies for the project using the published v1 reading precedence. Count each plan once. From each decoded v1 `title`, collect its leading positive feature number (`f`, at least two digits, then `-`). A historical title without a prefix does not reserve a number. Compare numbers as integers.
- Keep the number of the selected plan when regenerating it and it already has one. If another plan uses that number, report the collision and preserve both plans for resolution. Otherwise assign the largest recorded number plus one, or 1 when no numbers are present. Regeneration of an unnumbered plan uses this same allocation.
- Format the number with at least two digits and join it to the feature name as `fNN-<name>`. If the requirements heading already starts with a feature number, replace that prefix with the retained or allocated number. If it already agrees, keep it once. Write the same visible title in YAML and in the plan heading. Single-quote the YAML string and double each apostrophe. For example, `f01-Owner's fix # later` becomes `title: 'f01-Owner''s fix # later'`.

When migrating v0 through {invoke aisy-clarify}, use the exact requirements heading as the historical title. Title validation also accepts existing unnumbered v1 plans without changing them.

### Step 2 — Evaluate critical gaps

Read the requirements carefully. Evaluate whether there are ambiguities or missing information that the planner **cannot resolve on its own by reading the code**. Consider it a critical gap only if it prevents writing a concrete task in the plan:

| Gap type | Examples that ARE critical | Examples that are NOT critical |
|-------------|------------------------------|------------------------------|
| Unspecified behavior for a relevant edge case | "What happens if the user saves without changes?" | "What happens if there are 0 records?" (the planner can infer it) |
| Technical decision with two equally valid options and different consequences | "Do we manage state in the parent component or in a context?" | "Do we use `useState` or `useReducer`?" (the planner chooses) |
| Ambiguous scope that could double the size of the feature | "Does the fix apply only to component A or also to component B?" | Unspecified style details (the planner reads css-spec) |

**Criterion**: if the planner can resolve it by reading the code, the css-spec, or existing patterns → **it is not a gap, do not ask**.

If you detect **0 critical gaps**, skip directly to Step 4.

If you detect **1-3 critical gaps**, continue with Step 3.

### Step 3 — Ask the user (only if there are gaps)

Use `AskUserQuestion` with **a single call** that groups all detected gaps (maximum 3 questions in the same call). The questions must be:
- Concrete and closed whenever possible (predefined options + "Other")
- Ordered from highest to lowest impact on the plan

With capture active, give each gap a distinct `decision` number even in a grouped question.

After receiving the user's answers, keep them in mind as additional context for the planner. Do not edit the `requirements.md`.

### Step 4 — Discover the repository's agents

Before invoking the planner, build the **agent catalog** `{ @name → description }` of repository agents that this session can actually invoke:

1. Use `Glob` to search both native locations and read the `name` and `description` of each definition:
   - Claude Code: `.claude/agents/*.md`, from the YAML frontmatter.
   - Codex CLI: `.codex/agents/*.toml`, from the top-level TOML keys.
2. Identify the active runtime from the session itself, not from which folders exist. When it is known, use only the definitions in its folder.
3. Include an agent only if you can verify that the session can invoke that exact `name` (for example, its delegation tool lists it) and the name matches `^[a-z0-9][a-z0-9-]*$`. A definition file alone is not proof.
4. If the same name is defined in both folders, use only the active runtime's definition and description. If the active runtime cannot be determined, leave that name out. Never merge the two descriptions or substitute the other runtime's.

The catalog is passed to the planner so it attributes each task to the agent that best fits by its nature (e.g. front-end/UI → the UI agent, logic/backend → the code agent, tests → the tests agent, discovery/design → the architect). If there are no native definitions or none passes these checks, the catalog is empty and the planner writes the tasks **without** the `@agent-name` section.

Do not make up agent names. The reserved `@human` tag marks steps only the person can perform; it is not an agent and needs no catalog entry.

### Step 4a — Inspect coverage and define the validation scope

Before invoking the planner, inspect the affected code, relevant existing test assertions/fixtures, test runner scripts and CI checks. Use `Existing Behavior & Coverage` from the requirements as a starting point and verify it against the current repository; older requirements without that section remain valid. Search by affected behavior even when completed specs folders no longer exist. Scope inspection to the change and its affected consumers; do not audit unrelated historical features or run the suite during planning.

Build a concise coverage decision table for the plan, grouping acceptance criteria that share the same observable behavior:

| Requirement/scenario group | Existing evidence | Decision | Missing behavior or risk |
|---|---|---|---|
| IDs or named outcomes | Test path + test/scenario name and relevant assertions, or inspection limitation | Reuse / Extend / New / Manual / Review / Pending inspection | What the existing evidence does not cover, or why no test change is needed |

Apply these rules to the table and the planner's tasks:

- **Reuse before adding.** Reuse a test when its assertions cover the required outcome, extend it when the change introduces a missing case, and create a new test only for a distinct uncovered behavior or regression risk. A similar filename is not proof of coverage. When evidence is unavailable, mark it unverified and plan focused inspection before deciding to add tests; do not default to an entirely new suite.
- **No one-to-one test quotas.** An FR, SC, acceptance scenario, or story does not automatically need its own test or task. Group equivalent cases; use existing parameterization/fixtures when appropriate. Zero new tests is valid when existing coverage or a proportionate manual check suffices, with a reason. Do not weaken explicit acceptance outcomes or required project checks to reduce counts.
- **Avoid Cartesian parameterization.** Use one representative case per rule and per affected field, varying independent dimensions separately instead of crossing every rule, field, input and mode. Add combinations only for a concrete interaction that changes behavior, and name that interaction. A compact parameterized test can still hide dozens of redundant executions; review its expanded cases.
- **Choose one sufficient level per behavior.** Prefer the level that detects the actual failure (unit, integration, or end-to-end). If a unit test covers a rule, do not repeat its assertions or case matrix in integration and E2E tests. Those levels should cover distinct wiring or user-flow risks. For example, do not recheck the same `dry_run` rule across several layers; an integration check is justified only for a separate risk such as an external write escaping the boundary. Avoid tests that mirror internal implementation, assert unchanged framework behavior, or cover unrelated edge cases.
- **Do not freeze copied content.** Do not copy constants, entire configuration files (such as `cdk.json`) or tech-spec prose into tests or snapshots just to assert equality with the source. Intentional edits would cause failures without a behavioral regression. Test the relevant semantic contract through the consumer or output, using only the minimal expected values needed to express that contract.
- **Test production behavior, not doubles.** Exercise the real code under test. Reject tests that only assert a stub returns its configured value or a mock contains data supplied by the test. Mock-call assertions are useful only when the real implementation must produce or suppress a meaningful interaction; identify the production defect the assertion would catch.
- **Assign editorial style to the native judge.** Record rules such as avoiding em dashes as Review criteria for the affected lot in the decision table. Do not generate automated tests or reviewer tasks for them.
- **Separate writing from execution.** Test-development tasks identify the missing behavior and the existing files to extend or the reason for a new file. Execution tasks identify the smallest useful existing/new test selection, actual repository commands or manual steps, and expected outcomes. Do not add a test-development task when nothing needs to be written.
- **Bound regression work.** Start with tests for the changed behavior and affected consumers. Specify when a broader suite is required (shared contracts, cross-cutting changes, runner limitations, or mandatory CI/project policy) and why. Consolidate overlapping execution tasks across batches/features; a final run may cover the integrated changes. Repeat a passing check only after a relevant subsequent change, failure, unresolved concern, or a required gate. Never bypass mandatory checks.

Pass the table, concrete runner commands/selectors, relevant findings and these rules to the planner. Planning records intended validation, not a passed result or a fabricated test count. Use prose/table rows for this analysis, reserving task checkboxes for executable work.

### Step 5 — Invoke the planner

Select the first option this session supports:

1. The `planner` subagent, if it can be invoked.
2. Otherwise, an available general-purpose subagent that can read the repository and write files.
3. Otherwise, generate the plan yourself in the current session.

For capture, link the actual planner delegation via `agent`. Future task assignments and catalog entries are not calls. Before Step 5 dispatch or writing, send `{"event":"activity","invocation_id":"<id>","activity":"baseline","plan":"<v1 ID>","artifact":"plan","artifact_file":"<absolute plan.md path>"}` from the target worktree. Retain that baseline through all revisions, including regeneration in a historical folder.

A missing `planner` never stops the run. Give the selected subagent a prompt that includes the following (when generating the plan yourself, apply the same inputs and rules):

1. The **absolute path** of the `requirements.md`
2. The **full content** of the `requirements.md` (so the agent does not need to request it again)
3. If there were questions in Step 3: the **user's answers** as additional context, clearly marked as "User clarifications:" before the answers
4. The **agent catalog** from Step 4 (or the note that there are no agents)
5. The mandatory **plan v1 format** (see below) and the metadata derived in Step 1
6. The instruction to write the `plan.md` in **the same folder** as the `requirements.md`. Immediately before writing, repeat the Step 1 title inventory and confirm that the selected number is still free in every other effective plan. For a new allocation, recompute the next number if the maximum changed and update both title fields before saving. For a retained number that now collides, stop and report the conflict. Verify after writing that the number is still unique.
7. The **coverage findings, decision table and validation rules** from Step 4a. Require a concise coverage decision table and validation scope in `plan.md`, with tasks derived from the uncovered behavior and risks rather than from the number of requirements
8. The **execution rules** below and the paths of related plans, including plans that depend on this one. Ask the planner to check each task and its `Check` against those plans and report conflicts with proposed corrections.

#### Execution rules

- Map each Review outcome to its lot or task IDs in the coverage table or validation scope. State what the native judge should verify in the single initial review of each lot in `aisy-implement-feature` Step 4e. Never schedule that review as an ordinary `@judge` task.
- Require a separate opinion only when a specific requirement or project policy mandates an independent decision that can change delivery. Cite the source, decision, scope, distinct criteria and action for each outcome. Assign evidence collection to a delegate supporting `STATUS` and `EVIDENCE`, or use `@human` for a human decision. Keep native lot approval in Step 4e.
- For mutually exclusive outcomes, document the options and any confirmed choice in the feature's `design.md`, preserving existing decisions. Link it from the plan. Include only the chosen work and its checks. If undecided, schedule an `@human` decision before dependent work and omit both branches. Require the choice as evidence and a plan update through {invoke aisy-clarify} before the affected lot can pass.
- Group work with the same owner, scope and evidence into one task per verifiable outcome. Set no task quota. Preserve all requirements, risk coverage and mandatory CI checks. Identify which suites include E2E and give a concrete reason for each repeat on the same revision, such as a different target environment or a required CI gate.
- Write the exact line `Spec alignment: required` once in the generated or regenerated plan preamble. Make specification alignment the last task of the last batch. On the feature branch before publication, compare the changes actually implemented with `specs/product-spec.md`, `specs/tech-spec.md`, the linked item in `specs/roadmap.md` and any other affected specifications. Update those that need to reflect the delivery. Require evidence identifying the documents already aligned and, when there is no linked roadmap item, recording its absence.
- Keep reserved operations out of delegated tasks and checks. Delegates return evidence and put extensive results in `verification.md`. The plan writer updates `plan.md` and `progress.md` and commits the result after verifying it. The coordinator pushes the branch and opens the PR during finalization.
- Compare delivery conditions with task order and verified `depends_on` chains. Distinguish completed work, an open PR, actual merge and verified service. Plan completion can unblock a dependent before the PR opens. Keep merge and deployment decisions with the person and require confirmation at the relevant phase.
- Move checks that require publication to a later delivery that can perform them. Assign each shared deployment to exactly one such delivery. Propose that its `depends_on` include the verified plan IDs of all prerequisites. Retain each feature's checks and evidence there. Earlier plans must be able to finish independently of joint publication.
- If no delivery qualifies or several do, present the proposed new delivery or candidates for human choice. Record the unresolved assignment as a gap outside executable tasks. Do not accept the deployment until the choice is resolved and IDs verified. Do not edit other plans or invent dependencies.

#### Plan v1 format

The plan starts with this frontmatter (no counters), followed by a `# Plan · {title}` heading and the preamble (specification alignment marker, coverage decision table, validation scope, notes):

```
---
aisy_plan: 1
id: {id}
title: '{title with each apostrophe doubled}'
requirements: specs/{folder}/requirements.md
issue: {number or null}
roadmap: {ID or null}
branch: {branch}
depends_on: []
---
```

Batches are numbered from 1 and match `^## \S+ (\d+) · (.{1,80})$`, for example `## Lote 1 · Contract`.

Each task is a `- [ ]` checkbox (essential: `implement-feature` uses `- [ ]` / `- [x]` for progress tracking). Every new task starts in `[ ]`, has a unique `Txx` ID assigned from `T01` in file order, and sits inside a batch. The name has at most 80 characters and no `:`; the description has at most 500.

- **With agents available** — cite the agent that will develop it after the ID, separated by `·`:

  ```
  - [ ] T01 · @agent-name · Short task name: detailed description.
  ```

  `@agent-name` is the `name` from the catalog (Step 4) that best fits the task. `implement-feature` routes the task to that subagent via the `@tag`. If no catalog agent can be verified as suitable for a task, omit the section for that task.

- **Without agents available** (empty catalog) — the `@agent-name ·` section is omitted:

  ```
  - [ ] T01 · Short task name: detailed description.
  ```

A task may have at most one contiguous sub-line per label, indented two spaces: `  - Check: ...`, `  - Evidence: ...`, `  - Reason: ...` (up to 300 characters each). A new `[ ]` task admits `Check` (how to confirm it). `[x]` requires `Evidence`; `[blocked]` and `[-]` require `Reason`. Open doubts go in a `## Dudas`-style section as checkboxes without `Txx`; they do not count toward progress. The plan has at most 99 tasks and a preamble of at most 8,000 characters; put detail beyond that in `design.md` in the same folder and link it from the plan. `verification.md` (commands, versions, results and limitations) is an optional recognized artifact. `Evidence` is one of: a command and its result, a link to an artifact in the plan's folder (such as `verification.md` or `design.md`), or an explicit confirmation by the person in an `@human` task.

Example prompt to the planner:

```
Generate the plan.md for the feature in specs/{folder}/.

Requirements path: specs/{folder}/requirements.md

Requirements content:
---
{full content}
---

{if there were clarifications:}
User clarifications:
- Question: {question 1} → Answer: {answer 1}
- Question: {question 2} → Answer: {answer 2}

{if the agent catalog has entries:}
Agents available in this repository (attribute each task to the one that best fits):
- @{agent 1}: {description of agent 1}
- @{agent 2}: {description of agent 2}
- @{…}

Plan v1 frontmatter (exact values):
{frontmatter block from "Plan v1 format" filled with the Step 1 metadata}

Batches: `## Lote N · Title`, numbered from 1. Every task starts in `[ ]` with a unique ID from T01 in file order.
Format of EACH plan.md task:
- [ ] T01 · @agent-name · Short task name: detailed description.
Use only the @names from the agent list above, choosing for each task the one that best fits its nature. Omit `@agent-name ·` when none can be verified as suitable.

{if the agent catalog is empty:}
No repository agent is available for attribution in this session. Write each task WITHOUT agent attribution, using this format:
- [ ] T01 · Short task name: detailed description.

Optional `  - Check:` sub-line per task; no Evidence or Reason on new tasks. Doubts are checkboxes without Txx. Maximum 99 tasks and 8,000 characters of preamble; put any excess detail in design.md in the same folder.

Coverage findings and decision table:
{scoped findings and table from Step 4a, including inspection limitations}

Validation rules:
{rules from Step 4a}

Execution rules and related plan paths:
{execution rules and paths from Step 5}
Write `Spec alignment: required` on its own line in the preamble. Make the final task of the final batch the specification alignment task from the execution rules.
Compare each task and its `Check` with delivery phases and dependencies.
Report each conflict with its task ID, cause, proposed owner and timing.

Include the coverage decision table and validation scope in plan.md. Justify each
new/extended test by a missing behavior or risk and identify the existing tests
to reuse. Give concrete execution commands/selectors or manual steps and the
conditions for broader regression. Consolidate overlapping test work; do not
translate each requirement into a separate test or rerun the suite per task.

Write the plan.md to specs/{folder}/plan.md.
```

### Step 5a — Validate the plan and the proposed test work

Read the generated `plan.md` before reporting success. First validate the v1 contract:

- Frontmatter has all fields with the Step 1 values (`aisy_plan: 1`, `id`, `title`, `requirements`, `issue`, `roadmap`, `branch`, `depends_on`) and no counters. `id` matches `^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$` and has at most 40 characters; `roadmap` is `null` or matches `^[FP]\d+\.\d+$`; `issue` is `null` or an integer; `depends_on` is a list of plan IDs.
- Read back the serialized YAML frontmatter. For a generated or regenerated plan, require single quotes with doubled embedded apostrophes, the retained or newly allocated number from Step 1, and the exact feature name from the requirements, including punctuation and whitespace within the name. Require `# Plan · {title}` to use the decoded title. For a v0 migration, check the exact historical title derived in Step 1. When reading or editing an existing v1 plan, accept its historical unnumbered title and preserve its established identity.
- Batch headings match `^## \S+ (\d+) · (.{1,80})$` and are numbered from 1. The preamble runs from the end of the frontmatter to the first batch heading. Any other `## ` heading (such as `## Dudas`) ends the current batch.
- Task lines match `^- \[( |x|blocked|-)\] (T\d{2}) · (?:@([a-z0-9][a-z0-9-]*) · )?([^:\n]{1,80}): (.{1,500})$`, sub-lines match `^  - (Check|Evidence|Reason): (.{1,300})$` with at most one per label, and state rules hold (`[x]` has `Evidence`; `[blocked]` and `[-]` have `Reason`).
- Every `Txx` is unique, no `Txx` sits outside a batch, there are at most 99 tasks, and the preamble has at most 8,000 characters. Move excess preamble to `design.md` (linked from the plan) and re-check.

Also check that every `@tag` in the generated plan is in the Step 4 catalog or is `@human`; remove any other tag.

Reapply the Step 5 execution rules to the written plan before acceptance:

- For generation and regeneration, require the exact preamble line `Spec alignment: required` once. For an edit, preserve the marker if present. For a v0 migration or an edit of an existing plan without the marker, apply the other v1 checks and preserve the historical task list under the applicable `aisy-clarify` rules. Do not require an alignment task or add the marker for those operations.
- In a plan with the marker, verify that the last task of the last batch requires alignment on the feature branch before publication, covers product, technical, linked roadmap and other affected specifications, and calls for evidence of already aligned documents and an absent roadmap link when applicable. Return a generated or regenerated plan for correction if the marker or task is missing, misplaced or incomplete. For an edit to a marked plan, keep the marker and the alignment task in their required positions.
- Inspect each task and `Check` by purpose regardless of assignee. Reject duplicate lot judgments, ordinary tasks expecting a native `VERDICT` and extra reviews missing any Step 5 justification. Propose moving the criteria into the affected lot's Review entry, preserving any distinct implementation or verification work.
- Compare tasks and checks across all lots with the alternatives in `design.md`. Reject competing branches, even inside a single task, and any branch without a confirmed choice. For a pending choice verify that only the decision is scheduled for it. During migration apply `aisy-clarify` Step 1m to existing execution conflicts before considering any correction.
- Read the related plans and trace each task and `Check` to the earliest phase when its prerequisites can hold. If B depends on A, flag A waiting for B to deploy. Also flag a task requiring its own publication before finalization opens its PR. Prose can reveal impossible waits but only `depends_on` controls execution order.
- For each conflict, identify the plan and `Txx`, explain the cause and propose who should act and when. Verify that the proposed shared delivery names one owner, lists verified prerequisite IDs in `depends_on`, requires human approval for merge and deployment, and specifies evidence for each feature. If ownership is pending, present the choice to the person. Earlier plans can pass with that gap once no task or check waits for joint publication.
- Return incompatible assignments for correction with the reserved role and phase from Step 5. Check grouped tasks against the coverage table and compare suite contents with separate E2E runs. Remove unjustified repeats while retaining required gates and coverage for each risk.

If any check fails, identify the violation and correct the plan or return it to the planner. Do not report the plan as valid or communicate success until it passes. Then check that the coverage decisions cite inspected evidence or explicit limitations, that every acceptance outcome is accounted for (groups may share evidence), and that each new/extended test addresses an actual gap or distinct risk. Check for duplicate cases across stories, batches or test levels, unsupported test quotas, and repeated execution with no relevant intervening change or mandatory gate. Confirm that commands/selectors match the repository's runner and mandatory checks are retained.

Explicitly reject Cartesian case expansion without an interaction risk, repeated assertions of a unit-covered rule in integration/E2E, copied constant/configuration/document equality checks, checks that only exercise doubles, and editorial-style tests. For every proposed new test, confirm that an existing test cannot cover the behavior unchanged or with a focused extension. Apply these checks to all test tasks, including proposals inherited from older requirements.

If the plan fails these checks, correct it or return concrete corrections to the planner and review the revised result. If unavailable evidence or a product decision still prevents validation, report that limitation explicitly and leave a focused discovery task or gap instead of retrying indefinitely or claiming the plan is fully validated. Do not remove required behavior to reduce the count. Do not mark tests as passed: this review validates the plan, not the implementation.

With capture active, use `iteration` for each revision requested during validation, adding `task` (`Txx`) and `batch` (positive integer) when specifically identified. Reserve `retry` for repeating a failed call.

For capture of `completed` or `partial`, require verified new or changed content attributable to this planner. After checking the final file, repeat its baseline signal with `"activity":"artifact"` from the same worktree. An unchanged plan proves neither outcome. Send `delivery` with `plan` and count full delivery only after all Step 5a checks pass.

### Step 6 — Confirm to the user

When the planner finishes, inform the user of:
- The path of the generated `plan.md`
- The number of batches and tasks created
- If the plan attributes agents: the agents used and how many tasks it assigned to each; if no agent was available for attribution, note that
- If there were clarifications incorporated into the plan, mention them briefly
- Summarize which coverage is reused, which tests need extending/adding and why, and the execution scope (including any required broader suite or unverified coverage). Zero new tests is a valid outcome; do not invent counts that were not established.

Show this block only when the run finished successfully, meaning the planner finished and `plan.md` was written. If the run ended any other way (no `requirements.md` exists under `specs/`, or an existing plan with progress was kept and the skill stopped at Step 1), show nothing: no block, no next step line.

Then close with:

```
✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} specs/{folder}/plan.md to close gaps and sharpen the definition.
B) 🚀 {invoke aisy-implement-feature} to run the plan, align the specifications, and open the feature PR.
```

Replace `specs/{folder}/plan.md` with the real path of the generated plan.

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.
