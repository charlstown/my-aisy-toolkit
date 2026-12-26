---
name: aisy-clarify
description: Critical interrogation of any file the user points to (tech spec, product spec, requirements.md or any other document). Locates it, finds its gaps, inconsistencies, open decisions, assumptions and ambiguities, interrogates the user to resolve them, and rewrites the file with the answers. Trigger when the user says "clarify", "clarifica", "cierra los gaps", "resuelve los gaps", "grill me", "interrógame", "interrógate", "interrogatorio", "analiza gaps", "interrogate me", "analyze gaps", or invokes /aisy-clarify.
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

- On entry send `{"event":"start","skill":"aisy-clarify","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- Re-read each processed target against this run's decisions, remaining gaps, protected plan edits and summary. Accept an unchanged target only after verifying that no edit was due.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

## Purpose

`clarify` takes a file, finds what is still open in it, interrogates the user from the most critical point down, folds each decision into the right part of the document, and leaves everything unresolved written in the file.

## Instructions

Follow these steps in order.

### Step 0 — Locate the file

A target file is mandatory: pasted text is not enough. The user may indicate it by path, file name, folder, or description (e.g. "the tech spec", "the auth requirements").

- **Path to a file** → use it directly.
- **Name, folder, or description** → search with `Glob` (inside the folder, if one was given) and match file and folder names.
  - **Exactly one candidate** → use it and tell the user which file was detected.
  - **Several candidates** → list them and ask which one via `AskUserQuestion`.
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

Read the whole file. Collect the gaps it already lists (every unresolved `- [ ]` bullet, not `- [x]`, under any `##` heading containing "gap", case-insensitively, e.g. `## DEFINITION GAP`; every `[NEEDS CLARIFICATION: ...]` marker; in a v1 plan, also every unresolved checkbox without `Txx`, such as `- [ ] Doubt: ...` under `## Dudas`) and analyze the content for more. Merge duplicates, classify each point, and order them by criticality as **OPEN_POINTS**:

| Criticality | Category | What it covers |
|---|---|---|
| High | **Blocking gaps** | Missing information without which the document cannot be acted on: undefined objective, target user or scope, a required technical decision. |
| High | **Inconsistencies** | Statements that contradict each other. |
| Medium | **Decisions not made** | Two valid options and neither chosen, e.g. "X or Y as appropriate" with no criterion. |
| Medium | **Implicit assumptions** | Things the author takes for granted that an outside reader could not infer. |
| Low | **Ambiguities and details** | Unclear scope boundaries, vague wording, minor edge cases. |

If there are no open points, tell the user, leave the file unchanged, and move on to the next target.

#### 1b. Choose the depth

Tell the user how many open points you found, then use `AskUserQuestion` (single question, single-select): "How deep do you want the interrogation to be?"

| Option | Description |
|---|---|
| `4 questions` | Only the most critical. |
| `6 questions` | Critical and important ones. |
| `12 questions` | Exhaustive, down to edge cases. |
| `All` | Every open point found. |

Take that many points from the top of **OPEN_POINTS**. If there are 4 or fewer, skip this question and ask them all.

#### 1c. Build the questions

One question per selected point, unless two are so tightly coupled that answering one trivially answers the other (then merge them and note it covers both). For each question:

- Be direct: this is an interrogation, not a courtesy interview. Keep the document's wording; do not soften or generalize it.
- For an inconsistency, name both sides explicitly: "In section A the document says X, but in section B it says Y. Which one holds?"
- Propose 2-3 plausible, mutually exclusive options grounded in the document's context. The user can always answer via "Other".
- **Always include an explicit "not sure yet / decide later" option.** If the user picks it, that point stays open.

#### 1d. Launch the interrogation in rounds

Before the first round, write a brief message: how many points of each category you found, how many you are going to ask (most critical first), and how many are left out.

Split the questions into rounds of **at most 4 per `AskUserQuestion` call** and wait for each round's answers before launching the next. Accumulate as **ANSWERS**.

#### 1e. Fold the decisions into the document

For each answered point:

1. Rewrite the part of the document it applies to with the decision made, removing any marker. A confirmed assumption becomes an explicit statement.
2. If it doesn't map to an existing line, add the decision to the most fitting section.
3. Do not invent extra detail beyond what the user answered.

Every point left unresolved, whether answered "not sure yet" or not asked because of the chosen depth, must remain in the document. Keep an existing gap bullet or marker unchanged. Record a point that wasn't written down yet (in a v1 plan, as Step 1p defines) as a `- [ ]` bullet under the gap heading if there is one, or otherwise as a `[NEEDS CLARIFICATION: ...]` marker next to the affected text.

#### 1f. Update the gap section and save

- **If every item in the gap section was resolved** → delete the entire gap heading and its bullets from the file.
- **If some items remain open** → keep the heading with only the still-open bullets.
- **v1 doubts without `Txx`** → remove each resolved doubt and keep the open ones; if its doubts section is left empty, delete that heading too. Never touch tasks with `Txx` this way.

Write the file with `Edit`/`Write`.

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

- **Editable:** the preamble, the content of `[ ]` and `[blocked]` tasks, and new tasks. Keep the plan `id`, every existing `Txx` and its order, and every `[x]` task untouched (line and sub-lines, including `Evidence`); the only permitted change in a completed block is normalizing `[X]` to `[x]`.
- **Alternatives and simplification:** check `design.md`, the decision evidence and previously completed work. Ask for any missing choice. Document options and the confirmed choice in `design.md` when targeted, otherwise request its inclusion before updating it. Obtain separate explicit authorization for the proposed simplification of a started plan. Identify each task to discard and ask for express permission with the proposed reason. Keep only the selected branch executable. If the choice conflicts with completed work, stop for reconciliation. Leave unresolved conflicts visible and preserve the affected blocks until authorized.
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

| File | Points resolved | Still open | Of which not asked |
|---|---|---|---|
| {file} | {n}/{total} | {n} | {n} |
```

Below the table, briefly list the points still open.

### Step 3 — Suggest the next step

Option A applies when a file still has open points: running `clarify` on it again. Option B is the next skill in the chain, according to the clarified document:

| Clarified file | Option B line |
|---|---|
| `specs/product-spec.md` | 🏗️ {invoke aisy-tech-spec} to write the technical side: stack, architecture and decisions. |
| `specs/tech-spec.md` | 🗺️ {invoke aisy-roadmap} to turn the specs into a phased plan. |
| `specs/roadmap.md` or `specs/ui-spec.md` | 🎯 {invoke aisy-specify-feature} to turn what you want to build next into a feature spec. |
| `specs/{folder}/requirements.md` | 📋 {invoke aisy-plan-feature} specs/{folder}/requirements.md to break the feature into an ordered plan of tasks. |
| `specs/{folder}/plan.md` | 🚀 {invoke aisy-implement-feature} to run the plan and open the PR. |
| Any other file | None. |

```
✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} {file} to resolve the points still open.
B) {option B line}
```

If only one option applies, show it alone, without its letter and without "pick one". If neither applies, or the run stopped before processing any file, show no block. With several files, list in A every file with open points and take B from the one furthest down the table.

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

## Constraints

- **Never invent answers.** Every resolved point must trace back to an explicit user answer in this session.
- **Only the target files.** Other files may be read for context, but never edited. Exception: during an authorized Step 1m migration, `clarify` may create or extend `design.md` in the plan's folder, only with the rewrites shown in the authorized proposal, and replace the plan.
- **Sequential only.** Do not dispatch parallel subagents for this skill; the interrogation requires the user's live input file by file.
- **Minimal diffs.** Only touch the gap section and the lines where a decision is folded in or an open point is recorded — do not rewrite unrelated parts of the document. Step 1m is exempt: it replaces the plan as authorized.
