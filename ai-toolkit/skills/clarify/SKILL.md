---
name: aisy-clarify
description: Critical interrogation of any file the user points to (tech spec, product spec, requirements.md or any other document). Locates it, finds its gaps, inconsistencies, open decisions, assumptions and ambiguities, asks about all or only the critical points, and records the answers. It can resolve minor points when the user delegates them. Trigger when the user says "clarify", "clarifica", "cierra los gaps", "resuelve los gaps", "grill me", "interrógame", "interrógate", "interrogatorio", "analiza gaps", "interrogate me", "analyze gaps", or invokes /aisy-clarify.
---

## Codex question fallback

For every question in Codex, use the native question tool that is callable in the current session and mode. Identify it by its capability, whether it is exposed as `request_user_input`, `ask_user_question`, or another native equivalent, including an asynchronous question tool. Pass the question and its options only to that tool. An accepted asynchronous request is still pending until the person answers. If the tool is unavailable in the current mode or definitively fails before presenting a question, use the conversational fallback.

In the fallback, present the complete question once as the user-facing reply. Give each option an explicit index and invite the person to reply with an index or free-form text. End that reply and wait. Progress updates may report counts or completed decisions, but must not preview, repeat or rephrase the pending question or its options. Once a native or conversational question has been presented, do not send it again through another channel.

Keep exactly one question pending at a time. In either channel, identify the options and explicitly invite the person to choose one or reply in their own words. Wait for and process its answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the person says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Respect the native tool's option limit. If the substantive choices fit but the explicit "decide later" choice does not, include the postponement in the same question as an accepted free-text answer when the tool supports it.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Purpose

`clarify` asks about open points in descending order of criticality. The person can delegate minor points or leave them open. Record decisions and unresolved points in the target file.

## Instructions

Follow these steps in order.

### Step 0 — Locate the file

A target file is mandatory: pasted text is not enough. The user may indicate it by path, file name, folder, or description (e.g. "the tech spec", "the auth requirements").

- **Path to a file** → use it directly.
- **Name, folder, or description** → search with `Glob` (inside the folder, if one was given) and match file and folder names.
  - **Exactly one candidate** → use it and tell the user which file was detected.
  - **Several candidates** → ask which file to use via `AskUserQuestion` in Claude Code or the Codex question flow above, with the candidate paths as options.
- **Nothing indicated** (including pasted content with no file) → ask the user which file to clarify and wait. Do not pick one yourself.
- **The file does not exist** (no candidate matches) → say so and stop.

If the user indicates several files, resolve each one this way and build **TARGETS** in the order given. A file that does not exist is reported and left out; stop if none remains.

#### Plan files

Classify every target named `plan.md` by its frontmatter:

- **`aisy_plan` greater than 1**: skip it with a warning, do not modify it, and leave it out of **TARGETS**.
- **v0 (no frontmatter)**: read it on a best-effort, read-only basis. With at least one `[ ]` task, offer the migration in Step 1m. Without pending tasks, or if the person declines, leave it unchanged.
- **v1 (`aisy_plan: 1`)**: edited under the protected rules in Step 1p.

**Select the working copy** (shared by Step 1m and Step 1p). Enumerate `git worktree list --porcelain` and resolve the declared branch (`branch` in v1, `Feature Branch:` otherwise); a copy read with `git show` is for consultation only. Three cases:

- **(a) A worktree has the declared branch checked out** → edit the plan there.
- **(b) The declared branch does not exist yet** (a freshly generated plan; it is created at implementation) → the working copy is the current checkout; announce its path. If another worktree listed by `git worktree list --porcelain` also contains `specs/{folder}/plan.md`, warn and ask which copy to edit before writing.
- **(c) The branch exists but has no worktree** → do not write into another tree's copy. Ask the person to check it out or create a worktree, or to explicitly confirm editing the current checkout; without either, stop without writing.

Locate the matching `requirements.md` in the same copy. Announce the effective path before reading for edit. If the folder, the requirements and Git leave several plausible branches, ask which one is correct before writing.

### Step 1 — Process each target sequentially

> Always sequential, never parallel — this step interrogates a human, so each file's rounds must finish (and the file must be saved) before the next one starts.

For each file in **TARGETS**: if it is a v0 plan with pending tasks, run Step 1m first. Otherwise, or after Step 1m finishes, continue with 1a only for a v1 plan (also applying 1p) or a non-plan file; a v0 plan stays unchanged unless Step 1m converted it.

#### 1a. Read the file and find the open points

Read the whole file. Look for issues in the content and collect existing open points:

- Unresolved `- [ ]` bullets under any `##` heading containing “gap” (case-insensitive).
- Every `[NEEDS CLARIFICATION: ...]` marker.
- In a v1 plan, unresolved checkboxes without `Txx`, such as `- [ ] Doubt: ...` under `## Dudas`. Never count task checkboxes as gaps.

Group all mentions of the same decision into one point, retaining their locations. Classify each distinct point at its highest applicable criticality and sort **OPEN_POINTS** from high to low:

| Criticality | Category | What it covers |
|---|---|---|
| High | **Blocking gaps** | Missing information without which the document cannot be acted on: undefined objective, target user or scope, a required technical decision. |
| High | **Inconsistencies** | Statements that contradict each other. |
| Medium | **Decisions not made** | Two valid options and neither chosen, e.g. "X or Y as appropriate" with no criterion. |
| Medium | **Implicit assumptions** | Things the author takes for granted that an outside reader could not infer. |
| Low | **Ambiguities and details** | Unclear scope boundaries, vague wording, minor edge cases. |

For this file, **X** is the number of distinct open points and **Y** the number classified High (critical). The remaining Medium and Low points are minor. If X = 0, tell the user, leave the file unchanged and continue to the next target or Step 2.

#### 1b. Choose the depth

Report X and Y. If X ≤ 4 or Y = X, select all X points for consultation (**All**) and go directly to 1c without a depth question.

Otherwise ask one single-select question about how to proceed. Use `AskUserQuestion` in Claude Code or the Codex question flow above. Present only the applicable column in the order shown. Substitute the counts and adapt the wording to the person's language and grammatical number.

| Mode | Mixed criticality (0 < Y < X) | No critical points (Y = 0) |
|---|---|---|
| All | Resolver los X puntos abiertos | Resolver los X puntos abiertos |
| Delegate | Resolver los Y más críticos y que la skill resuelva los menores | Que la skill resuelva los X puntos menores |
| Defer | Resolver los Y más críticos y dejar los demás pendientes | Dejar los X puntos pendientes |

Wait for a clear choice. Consult the person on all X points in **All**, or only on the Y critical points in **Delegate** and **Defer**. If there are no points to ask about, skip to 1e. Only **Delegate** authorizes the skill to resolve minor points for this file.

#### 1c. Build the questions

Prepare one question per point selected for consultation, in **OPEN_POINTS** order. For each question:

- Be direct: this is an interrogation, not a courtesy interview. Keep the document's wording; do not soften or generalize it.
- For an inconsistency, name both sides explicitly: "In section A the document says X, but in section B it says Y. Which one holds?"
- Propose 2-3 plausible, mutually exclusive options grounded in the document's context. The user can always answer via "Other".
- Offer “not sure yet / decide later” explicitly, following the Codex option limit above. A postponement always leaves the point open.

#### 1d. Launch the interrogation in rounds

Before the first round, briefly report counts by category and how many points will be consulted, delegated or deferred. In Codex this update contains counts only.

In Claude Code, ask **at most 4 independent questions per `AskUserQuestion` call** and wait for each round's answers. In Codex, ask one question at a time through the flow above. Process each answer before any dependent question. If the person defers a point or is unsure, keep it and any points that depend on the missing answer open. Continue with independent points only.

#### 1e. Fold the decisions into the document

Give each distinct point one outcome, subject to Step 1p for v1 plans:

- **Person.** Apply the person's explicit answer without adding assumptions.
- **Skill.** Only in **Delegate**, resolve minor points in this session when the evidence in the target or repository is sufficient and no reason below requires leaving them open. For each decision, cite the relevant section or repository path and explain how it supports the change.
- **Open.** Keep all postponed points open in every mode, including all minor points in **Defer**. Leave a delegated point open if it needs a material choice by the person, specific permission, missing information or stronger evidence. Record the reason for each pending point for the summary.

Apply each resolution at all relevant editable locations, removing its markers. Make confirmed assumptions explicit. If needed, add the decision to the most fitting section. Briefly identify who made each decision in the document and include the justification for each skill decision. In a v1 plan put these notes in the preamble.

Keep existing unresolved bullets or markers intact. Record any newly identified open point as a `- [ ]` bullet under the gap heading or, without one, a `[NEEDS CLARIFICATION: ...]` marker next to the affected text. For v1 plans use the open doubts rule in Step 1p instead.

#### 1f. Update the gap section and save

Remove resolved gap bullets and resolved v1 doubts without `Txx`. Remove a heading only if the section is empty. Never remove task blocks this way.

Check that each point is accounted for once and that all pending points remain visible. Apply Step 1p before saving a v1 plan. Write only changed target files with `Edit`/`Write`.

#### 1m. Migrate a pending v0 plan to v1

Use the plan v1 contract defined in `aisy-plan-feature` (frontmatter, batches, task lines, sub-lines and limits). Do not restate its patterns here. Until the final replacement the v0 file stays untouched; on any stop below, keep it as is and say so.

1. **Select the working copy** as defined in Step 0, and announce what will be converted. If the branch, its working copy or the creation date cannot be established, clarify that first.
2. **Ask for explicit authorization** (`AskUserQuestion`; in Codex, per the fallback above) before modifying anything. Propose the v1 `id` with the rule for a folder that is not a valid ID in `aisy-plan-feature` Step 1, and derive `issue`, `roadmap`, `branch`, `title` and `depends_on` using that step's migration rules. Keep the historical branch name and numbered path. Report existing execution conflicts by task or lot, including competing alternatives, and propose corrections separately. Authorization covers conversion alone. Without authorization, stop.
3. **Assign task IDs.** Reserve the `Txx` already present, give each task without one the first free ID from `T01` in reading order, and preserve order, agent, description, state and evidence. If a checkbox may be a task or an open doubt, ask before counting it as progress; doubts stay as checkboxes without `Txx`. When preserved text exceeds the v1 limits (a name over 80 characters or containing `:`, a description over 500, a sub-line over 300), keep the full original text in `design.md` under a heading per task (for example `## T03`), shorten the line to a faithful summary that links to it, and show these rewrites in the authorization proposal.
4. **Recover evidence.** For each `[x]`, find verifiable evidence (for example a link to an entry in `verification.md` or recorded results), and for each `[blocked]` or `[-]` its `Reason`. When something is missing, ask for it. Never downgrade the state, and do not call the migration finished while any is missing.
5. **Validate and replace.** Validate the whole serialized proposal with the `aisy-plan-feature` Step 5a v1 checks, including reading back the quoted historical `title` and validating the plan heading against it. Preserve an unnumbered requirements title during migration. Do not add a specification alignment task or `Spec alignment: required` during migration. For inherited execution conflicts, record the affected IDs, cause and pending decision in the preamble. These findings allow faithful format conversion only. Preserve both alternatives if present, all checks, reasons and evidence. Confirm that the source copy is still selected and unchanged, then replace it with the validated proposal. With no authorization, concurrent changes or unresolved conversion ambiguities, stop and keep the v0.

When the migration completes, report the new `id`, path and remaining conflicts. Identify where execution must stop. Continue with 1a on the converted plan only if the person asked to clarify it.

#### 1p. Protected editing of a v1 plan

Applies to every v1 `plan.md`, on top of 1a-1f. Use the contract in `aisy-plan-feature` Step 5a; do not restate its patterns here. If the working copy cannot be established (Step 0), stop without writing and say so.

- **Depth and authorization:** Step 1p takes precedence over 1a–1f. Delegation never authorizes choosing a plan alternative, simplifying a plan, adding or discarding tasks, or changing progress, evidence or reasons. Leave any such delegated or deferred choice as an open doubt and preserve the affected blocks. If a protected block prevents applying a decision, report it as pending.
- **Editable:** the preamble, the content of `[ ]` and `[blocked]` tasks, and new tasks. Keep the plan `id`, every existing `Txx` and its order, and every `[x]` task untouched (line and sub-lines, including `Evidence`); the only permitted change in a completed block is normalizing `[X]` to `[x]`.
- **Alternatives and simplification:** check `design.md`, the decision evidence and previously completed work. Ask for any missing choice within the consultation selected in 1b. Document options and the confirmed choice in `design.md` when targeted, otherwise request its inclusion before updating it. Obtain separate explicit authorization for the proposed simplification of a started plan. Identify each task to discard and ask for express permission with the proposed reason. Keep only the selected branch executable. If the choice conflicts with completed work, stop for reconciliation. Leave unresolved conflicts visible and preserve the affected blocks until authorized.
- **State changes:** clarifying a `[blocked]` task keeps it `[blocked]` and its `Reason`. Only on an explicit request from the person may a task change: an eligible task (`[ ]` or `[blocked]`) becomes `[-]` with a `Reason`, never deleted, or a `[blocked]` returns to `[ ]` (remove its `Reason`). Never infer either from an answer, and never touch a `[x]`.
- **Open doubts:** record them as checkboxes without `Txx`, outside any batch (under the gap heading if one exists, otherwise in a doubts section such as `## Dudas` after the batches), written as `- [ ] Doubt: {text}`. They are not progress and must not look like a task line.
- **New tasks:** each gets the highest existing `Txx` plus 1 within a batch (`[ ]`, no `Evidence` or `Reason`). If `T99` is already assigned, tell the person about the limit before adding anything and propose a separate plan for the new work, declaring the ID of this plan in its `depends_on` if it depends on it; keep all existing IDs unchanged.
- **Preserve the alignment marker and task.** If the preamble contains `Spec alignment: required`, keep that line and keep the specification alignment task last in the final batch. Place an authorized new task before the alignment task. An existing plan without the marker does not require either addition.
- **Preserve the visible title.** Keep the number of a numbered plan and accept an existing unnumbered title as historical.
- **Revalidate** the whole edited plan with the `aisy-plan-feature` Step 5a v1 checks before saving. Update conflict notes only for applied corrections. Report any remaining inherited execution conflicts as in Step 1m. If the edit introduces a conflict or fails the format checks, fix the edit within the authorized scope or leave the original intact and report the violation.

### Step 2 — Final summary

When all targets are processed, show:

```
## Clarify summary

| File | Open at start (X) | Resolved by person | Resolved by skill | Still open |
|---|---|---|---|---|
| {file} | {X} | {n} | {n} | {n} |
```

For each file, list the decisions by the person, the skill's decisions with their supporting references and reasons, and each pending point with its reason. Count only saved resolutions. The three outcome counts must sum to X.

### Step 3 — Next step

Only after a successful Step 2 summary with at least one processed file, determine the applicable options. Skip this step if interrupted or if the caller suppressed the closing.

- A applies only if points remain open. Offer ❓ {invoke aisy-clarify} again, listing and passing only files with open points in summary order.
- B comes from the furthest applicable row down the table among processed files. Use the actual path and context of that file. For several matches in that row, identify the first in summary order as the destination in option B.

| Clarified file | Option B line |
|---|---|
| `specs/product-spec.md` | 🏗️ {invoke aisy-tech-spec} to write the technical side: stack, architecture and decisions. |
| `specs/tech-spec.md` | 🗺️ {invoke aisy-roadmap} to turn the specs into a phased plan. |
| `specs/roadmap.md` or `specs/ui-spec.md` | 🎯 {invoke aisy-specify-feature} to turn what you want to build next into a feature spec. |
| `specs/{folder}/requirements.md` | 📋 {invoke aisy-plan-feature} specs/{folder}/requirements.md to break the feature into an ordered plan of tasks. |
| `specs/{folder}/plan.md` | 🚀 {invoke aisy-implement-feature} to run the plan and open the PR. |
| Any other file | None. |

With neither option, stop. With just one, show “✅ Done. Suggested next step” and that suggestion without a letter or “pick one”, then stop without asking or starting it.

With both, ask “How would you like to continue?” once as a single choice in the person's language, using `AskUserQuestion` in Claude Code or the Codex question flow above. Present A and B only in that question. Use `## Language` for both suggestions and questions.

Wait for one explicit choice. If unclear, keep the choice pending without starting anything. On cancellation or a request to finish, stop and preserve the result. Start only the chosen skill with the indicated context and follow its own checks, questions and authorization rules. For implementation, identify the plan as context and preserve plan discovery and selection. For a new clarification, determine depth afresh.

## Constraints

- **Never invent answers.** Require an explicit answer from the person or a justified minor decision under an explicit delegation in Step 1b. Never infer permission from silence or postponement.
- **Only the target files.** Other files may be read for context, but never edited. Exception: during an authorized Step 1m migration, `clarify` may create or extend `design.md` in the plan's folder, only with the rewrites shown in the authorized proposal, and replace the plan.
- **Sequential only.** Process one file at a time. Resolve delegated points yourself in this session.
- **Minimal diffs.** Limit edits to affected lines, attribution and justification, and gap or doubt entries. Step 1m is exempt: it replaces the plan as authorized.
