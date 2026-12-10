---
name: aisy-implement-feature
description: Orchestrator that reads one or multiple plan.md files, uses git worktrees for isolation, supports sequential or parallel (max 2 workers) execution, detects cross-plan dependencies, and marks tasks [x] or [blocked] with retry logic. Trigger when the user says "implement-feature", "develop plan", "ejecuta el plan", "implementa el plan", "desarrolla el plan", or invokes /aisy-implement-feature.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Instructions

You act as an **orchestrator**: you locate the plans, resolve the dependencies they declare, ask the user how to run them, create git worktrees to isolate each plan, dispatch subagents per task, update the files on disk after each result, and manage retries and blocks.

Each plan — even if there is only one — is always executed in an **isolated worktree**. Never touch the main working tree while there are tasks in flight.

---

### Step 0 — Verify worktree support and discover plans

#### 0a. Verify worktree support

```bash
git worktree list --porcelain
```

If it fails, tell the user that this skill requires git worktree support, show Git's output, and stop. There is no fallback: never run a plan in the main working tree.

`<R>`, the root of the main working tree, is the path in the first `worktree` entry of that output.

#### 0b. Discover the plans

Look for `specs/*/plan.md` in every listed worktree and pick one effective copy per plan `id` by following **Reading precedence** in the plan v1 contract (toolkit README, "Feature identity and plan format v1"): the worktree of the declared `branch`, then `git show <branch>:<path>`, then the main working tree. Read each plan and its `requirements.md` from that same copy, never combine states from different copies, and note its source: `worktree`, `branch` or `main`.

#### 0c. Classify each effective copy

A task is only a line with a `Txx` ID that follows the v1 task grammar (the Step 5a contract of `aisy-plan-feature`). Any other checkbox, such as `- [ ] Doubt: ...`, is a note and never counts. Pending tasks are those in `[ ]` or `[blocked]`.

| Effective copy | Action |
|----------------|--------|
| Valid v1 with at least one pending task (even if all of them are `[blocked]`) | Selectable |
| Valid v1 with no pending tasks | Not offered; still counts when evaluating dependencies |
| Invalid v1 | Report the violation and do not offer it; do not switch to another copy |
| v0 (no frontmatter) with pending tasks | List it as "requires migration" and refer the user to {invoke aisy-clarify}; never execute or migrate it here. Its `Feature Branch:` only serves to locate the copy you cite |
| `aisy_plan` greater than 1 | Skip it with a warning |

If no plan is selectable, report the ones you found and why none can run, then stop.

#### 0d. Make sure .worktrees/ is in .gitignore

Check whether `.worktrees/` appears in `<R>/.gitignore`. If it isn't, add it:

```bash
echo ".worktrees/" >> <R>/.gitignore
```

---

### Step 1 — Plan selection

**Always** present the plans with `AskUserQuestion` (multiSelect: true), even if there is only one. The user must explicitly confirm which plans they want to run.

**1. Present the selectable plans** with `AskUserQuestion`:

- `question`: `"Which plan(s) do you want to develop?"`
- `header`: `"Plans"`
- `multiSelect: true`
- Options: one option per selectable plan, with `label` = the plan folder name (e.g. `20261210-contrato-plan`) and `description` = `"{N} pending tasks ({B} blocked) — {relative path} — source: {worktree|branch|main}"`. Always add an extra option `"All"` with `description` = `"Run all listed plans"`.

If the user selects none (empty response), inform them: `"You didn't select any plan. You can run {invoke aisy-implement-feature} again whenever you want."` and stop.

**2. Resolve dependencies**, also when only one plan was selected. Dependencies between plans come only from `depends_on` in the frontmatter, a list of plan IDs; do not infer them from file paths, prose or batch names. Look up each ID among the effective copies from Step 0 and apply the first row that matches:

| State of the dependency | Effect on the plan that depends on it |
|-------------------------|----------------------------------------|
| Part of a dependency cycle | No plan in the cycle starts, nor any plan that depends on them |
| Absent: no valid v1 plan has that `id` | Does not start |
| Complete: at least one task and only `[x]` or `[-]` | Can start |
| Incomplete, selected and still waiting to run | Runs after it; re-evaluate when it finishes |
| Has a `[blocked]` task, or was stopped or could not start in this run | Does not start |
| Incomplete and not selected | Does not start; suggest adding it to the selection |

Re-evaluate right before starting each plan, reading the dependency's current effective copy. For every plan that does not start, tell the user which dependency prevents it and why, and count it as unfinished in the final summary. The other plans continue. If none can start, stop.

**3. Ask for the execution mode** with `AskUserQuestion`, only if two or more plans can run:

```
How do you want to run the {N} selected plans?
```

Options:

| Option | Description |
|--------|-------------|
| **Parallel (2 workers)** | Runs up to 2 plans at a time in independent worktrees. A plan waits for its dependencies to complete. |
| **Sequential** | Runs one plan after another, dependencies first. Slower. |

Sharing files is not a dependency. If two plans without a dependency between them mention the same file paths, add to the parallel option: `"⚠ Risk of merge conflicts: both plans mention {list}"`. It does not change which plans run or their order.

---

### Step 2 — Create or reuse the worktree

Do this for each plan right before it starts, once its dependencies allow it.

The branch is always the `branch` value in the plan's frontmatter, used verbatim; never derive it from the folder name. `<folder>` is the plan's folder name under `specs/`.

Run `git -C <R> worktree list --porcelain` again and apply the first row that matches:

| Observed for `<branch>` | Action |
|-------------------------|--------|
| A worktree other than `<R>` shows `branch refs/heads/<branch>` | Reuse the path in its `worktree` line |
| `<R>` shows `branch refs/heads/<branch>` | Stop this plan and ask the user to switch `<R>` to another branch |
| `git -C <R> show-ref --verify --quiet refs/heads/<branch>` exits 0 | `git -C <R> worktree add "<R>/.worktrees/<folder>" "<branch>"` |
| The same command exits 1 | `git -C <R> worktree add -b "<branch>" "<R>/.worktrees/<folder>" HEAD`, and tell the user which commit the new branch starts from |

If `git worktree add` fails (for example, because the path already exists), stop this plan, show Git's output and leave the path untouched. Never fall back to switching branches in `<R>`.

Record the **absolute path** of the worktree (`{worktree_path}`) and the branch (`{branch}`) of each plan — all the subagents for that plan will receive this path as their working directory. Also record whether this run created the branch (the `-b` row).

---

### Step 2b — Import the plan folder

Do this for each plan after Step 2 and before dispatching its first task. The orchestrator does it in sequential mode. The plan's worker does it in parallel mode. Pass the selected plan's source and, when read from a branch, the commit used for discovery.

`<R>` is the main working tree, `<W>` is `{worktree_path}`, `<P>` is `specs/<folder>` and `{id}` is the `id` in the frontmatter. `git -C <W> symbolic-ref --short HEAD` must print `{branch}`; otherwise (it exits 1 on a detached HEAD or during a rebase) stop this plan.

The source `<R>/<P>` is frozen. Never write, stage or delete anything there. Record its existence, `git -C <R> status --porcelain=v1 -z --untracked-files=all -- <P>`, and the paths and hashes of `O` before any import. Compare them again when the plan ends and report any difference. Before copying, check that the source still matches the snapshot. If it changed, stop and rediscover the plan.

#### Source set and equality

The source set `O` is the union from `git -C <R> ls-files -z -co --exclude-standard -- <P>` minus the paths from `git -C <R> ls-files -z -d -- <P>`. Read the NUL-delimited paths literally and deduplicate them. This includes committed, modified and untracked files while excluding ignored untracked files and files deleted in the working tree. A missing source folder cannot be imported.

`<W>/<P>` **equals the source** when the same two commands run with `-C <W>` give exactly the files of `O` and the Git blob hashes match. In either checkout, hash each working file using `git -C <tree> hash-object --path=<f> -- <f>` so Git applies that checkout's filters. For a comparison with the committed copy, use the paths and blob hashes in `git -C <W> ls-tree -r -z HEAD -- <P>`. Read Git command failures as errors. They do not prove that a path is absent.

#### State of the copy

A copy is **complete** when its `plan.md` is valid v1, declares the selected `id` and `branch`, and its declared requirements file is present in the same copy. For a committed copy, check both files in the tree of the commit. There is a **protocol commit** when `git -C <W> log --format=%s -- <P>` includes the import subject `chore: {id} import <folder>` or a task result subject `{type}: {id} Txx {title}` for this plan. A mention of the ID elsewhere in a commit message is insufficient. Apply the first row that matches:

| State | Observed | Action |
|-------|----------|--------|
| Registered | The working copy and `HEAD` are complete, and either a protocol commit exists, the committed copy equals the source, or `HEAD` is the previously selected branch commit | **Reuse** |
| Import pending | The main-tree source is complete, and either this run created the branch and its plan folder is still unchanged from `HEAD`, or no folder exists at `<P>` in the worktree or in `HEAD` | **Import** |
| Copied, not registered | The main-tree source and worktree copy are complete and equal, the folder has changes to register, there is no protocol commit, and any plan already at `HEAD` has the same ID and branch | **Commit the import** |
| Not verifiable | Any other case, including a partial copy, a missing requirements file, an unresolved path, or conflicting plan identity | **Stop** |

#### Import

1. Preflight every path inside the relevant plan folder. Use literal paths and ensure they resolve within their respective checkouts. Stop if a destination would overwrite an ignored or untracked file, or if the worktree no longer matches the state classified above.
2. Copy every file of `O` from `<R>` to the same relative path in `<W>`. When importing over the clean inherited folder of a new branch, run `git -C <W> rm -- <f>` only for paths tracked in that inherited folder that the source removed.
3. Check that the source still matches the snapshot and that `<W>/<P>` is complete and equals it. If a copy or Git operation failed, or equality cannot be verified, stop before committing and show the error. Preserve the current contents and never use `--force`.
4. Commit the import.

#### Commit the import

```bash
git -C <W> add -A -- <P>
git -C <W> diff --cached --quiet -- <P>
```

Only if the second command exits 1:

```bash
git -C <W> commit -m "chore: {id} import <folder>" -- <P>
```

If the diff exits 0, proceed only if `HEAD` already contains the complete selected plan folder. An exit other than 0 or 1 stops the plan. After a successful commit, verify that `HEAD` has the complete copy and that its paths and blob hashes match the source snapshot. If staging, commit or verification fails, keep everything as it is, show Git's output and stop this plan.

#### Reuse

Copy nothing. From here on, read and update the copy in `<W>`. If the main-tree copy is absent or diverges, tell the user. When both folders exist, show `git diff --no-index --stat "<R>/<P>" "<W>/<P>"` as a diagnostic only. This command can include ignored files and may exit 1 when the paths differ. Then continue to the Task loop.

#### Stop: not verifiable

Write nothing. Show the difference or identify the missing or invalid file. Preserve both copies for reconciliation and stop before dispatching a task. A parallel worker returns `FINAL_STATUS: NEEDS_REVIEW` with the paths and the concrete reason. In sequential mode, ask the person to reconcile the copies and resume once the selected plan can be verified.

---

### Step 3 — Execution mode

#### SEQUENTIAL mode (one plan at a time)

For each plan, dependencies first: re-evaluate its dependencies (Step 1), set up its worktree (Step 2), import its folder (Step 2b) and run the **Task loop** (Step 4) until it is completed or blocked. Only when a plan is finished (or definitively blocked) do you start the next one.

#### PARALLEL mode (up to 2 simultaneous workers)

Split the plans that can start now into batches of 2. Set up the worktree of each plan (Step 2) before launching its worker; the worker imports the folder (Step 2b). For each batch:

1. **Launch 2 agents in the background** with `run_in_background: true` — one per plan:
   - `subagent_type`: `implementation-agent`
   - `description`: `"Plan {folder}: run all tasks"`
   - `prompt`: the **Worker Prompt** (see below)

2. Wait for both agents to complete (you will be notified automatically).

3. After receiving the results, process each worker's summary and update the state in the respective `plan.md`.

4. Re-evaluate the dependencies of the remaining plans (Step 1) and move on to the next batch if any can start.

**Worker Prompt** (for each plan in parallel mode):

```
You are a development task orchestrator. Your goal is to run ALL the pending tasks of the given plan, in the assigned git worktree.

## Plan to run
Plan path: {worktree_path}/specs/{folder}/plan.md
Plan ID: {id}
Worktree path: {worktree_path}
Branch: {branch}
Main working tree (read-only source): {main_root}
Branch created in this run: {yes: new import | no: verify the existing copy}
Discovery source and branch commit, if applicable: {plan_source_and_commit}

## Import (before any task)

Follow this protocol. You cannot ask the user: where it requires a decision, stop and return FINAL_STATUS: NEEDS_REVIEW.

{full text of Step 2b, copied verbatim}

## Instructions

1. Read the plan.md with the Read tool.
2. Extract the pending tasks: the lines with a `Txx` ID in `[ ]` or `[blocked]`. Checkboxes without `Txx` are not tasks.
3. For each task, in order:
   a. If the tag is `@human` (write/migration/deletion on PROD, the merge that triggers the deploy, go/no-go, or a read only possible from a dashboard): do NOT dispatch a subagent nor write to PROD. In parallel mode the worker cannot pause for interaction, so stop the worker and return in the summary that there is a `@human` task pending user action (FINAL_STATUS: BLOCKED, reason: pending human action).
   a-bis. For the rest: dispatch a subagent (Agent tool) with the type indicated by @tag or `general-purpose`.
   b. The subagent must work in the directory: {worktree_path}
   c. The prompt to the subagent includes: task, batch, plan excerpt, and working directory.
   d. If the subagent responds COMPLETED → edit plan.md: `- [ ]` → `- [x]`.
   e. If it is BLOCKED → retry once. If it fails again → `- [blocked]` + reason. Stop.
   f. After completing the last pending task of a batch → git add -A && git commit (working from {worktree_path}).

4. When all tasks are done:
   - Push the branch from the worktree:
     cd {worktree_path} && git push -u origin {branch}
   - Create the PR against dev with gh pr create.
   - Remove the worktree:
     git worktree remove {worktree_path} --force
   - Read the plan's requirements.md (if it exists) and close the linked issue.

5. Return a final summary with:
   - Completed tasks: N
   - Blocked tasks: N (with reasons)
   - PR URL (or the reason it wasn't created)
   - FINAL_STATUS: COMPLETED | BLOCKED | NEEDS_REVIEW
```

---

### Step 4 — Task loop (sequential mode / single plan)

> This step applies to the current plan in its worktree. The **working directory** for all git commands and subagents is the **worktree path**, not the main repo.

Read the worktree copy, `{worktree_path}/specs/<folder>/plan.md`, with `Read`. Extract the pending tasks: the lines with a `Txx` ID in `[ ]` or `[blocked]` (checkboxes without `Txx` are not tasks). Tell the user how many tasks there are in total and how many are already completed.

Repeat the sub-steps for each pending task in order:

#### 4a. Build the context for the subagent

Prepare a prompt that includes:

1. **The specific task** — exact text (without `- [ ]` or the `@` tag)
2. **The batch it belongs to** — title of the `##` under which the task sits
3. **Plan context** — first 40 lines of the plan.md
4. **Working directory** — absolute path of the **worktree** (not the main repo)
5. **Completion instruction** — clearly indicate whether it is `COMPLETED` or `BLOCKED: <reason>`

```
Task to perform:
"{exact task text}"

Belongs to batch: "{batch title}"

Plan context (excerpt):
---
{first 40 lines of the plan.md}
---

Working directory: {worktree_path}

When you finish, indicate in your final response:
- COMPLETED — if you performed the task successfully
- BLOCKED: <reason> — if you cannot complete it
```

#### 4a-bis. Intercept `@human` tasks (NEVER executed by the agent)

**Before dispatching anything**, look at the task's tag. If it is `· @human` (write/migration/deletion on PROD or its hosting/database dashboard, the merge that triggers the deploy, go/no-go decisions, or reads only possible from a web dashboard):

- **Do not dispatch any subagent** (not even `general-purpose`) — see `CLAUDE.md` § "Production data safety". It is an operation that only the human executes.
- **Present the exact steps to the user** (the plan itself details them) and **pause**, waiting for their confirmation.
- If the user confirms they did it → mark `- [ ]` → `- [x]` and continue. If they postpone it or can't → mark `- [blocked]` with `  - Reason: pending human action` and stop the loop (what follows usually depends on it).
- **Never** write/migrate/delete on PROD yourself to "unblock" the task.

Only if the task is **not** `@human`, continue with 4b.

#### 4b. Dispatch the subagent (first attempt) — non-`@human` tasks only

Invoke with `Agent`:
- `subagent_type`: agent detected by `@tag` or `general-purpose`
- `description`: short text ≤ 60 characters
- `prompt`: the prompt from 4a

#### 4c. Evaluate the result

| Result | Criterion |
|-----------|----------|
| **Completed** | Contains `COMPLETED` or clearly describes that the work was done |
| **Blocked** | Contains `BLOCKED:` or the agent couldn't make progress |
| **Failed** | No useful result — treat the same as blocked |

#### 4d. If COMPLETED

Edit the `plan.md` with `Edit`: `- [ ] {text}` → `- [x] {text}`.

**Commit when closing each batch:** if there are no pending tasks left in the same batch, run from the worktree:

```bash
cd {worktree_path} && git add -A && git commit -m "{type}: {batch-slug}"
```

In PowerShell:
```powershell
Set-Location {worktree_path}; git add -A; git commit -m "{type}: {batch-slug}"
```

#### 4e. If BLOCKED or FAILED — retry

Inform: `"Task blocked, retrying: {text}"`.

Repeat 4b with the same prompt plus:

```
⚠ First attempt failed. Reason: {reason}.
Try to resolve the block or find an alternative path.
```

#### 4f. Evaluate the retry

- **COMPLETED**: edit the plan (`- [x]`), continue.
- **Fails again**:
  1. `Edit` in plan.md: `- [ ]` → `- [blocked]`, add a line `  - Reason: {reason}`
  2. Inform the user of the definitive block.
  3. **Stop the loop.**

---

### Step 5 — Finalization of each plan

> Always run from the **worktree path**, not from the main repo.

#### 5a. Clean up development ports

```powershell
# Windows
foreach ($port in @(3000, 3001, 4000, 4321, 5173, 8080)) {
  $conn = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
  if ($conn) { Stop-Process -Id $conn.OwningProcess -Force -ErrorAction SilentlyContinue }
}
```

#### 5b. Push, PR and worktree cleanup

**If the plan is 100% completed** (all tasks in `[x]`):

1. Push from the worktree:
   ```bash
   cd {worktree_path} && git push -u origin {branch}
   ```

2. Create a PR against `dev`:
   ```bash
   gh pr create --base dev --title "{type}: {clean plan title}" --body "$(cat <<'EOF'
   ## Changes
   {list of completed batches as bullet points}

   ## Plan
   Generated from `{plan.md path}`

   🤖 Generated with [Claude Code](https://claude.com/claude-code)
   EOF
   )"
   ```

3. Show the PR URL to the user.

4. Close the linked issue (if `requirements.md` contains `> GitHub: #{number}`):
   ```bash
   gh issue comment {number} --body "Implemented in PR {url}. Closing."
   gh issue close {number}
   ```

5. **Remove the worktree** (from the main repo):
   ```bash
   git worktree remove {worktree_path} --force
   ```

**If the plan ended with blocks**: do not create a PR. Remove the worktree anyway:
```bash
git worktree remove {worktree_path} --force
```

#### 5c. Final summary (per plan)

```
## Result: {folder}

- Tasks completed in this session: N
- Tasks already completed previously: N
- Blocked tasks: N  ← with reason if applicable
- Remaining pending tasks: N
- PR: {url or "Not created — plan with blocks"}
```

If this was the only plan in the run, close with the next-step block described at the end of Step 6 (print it once, and only if this plan finished with all its tasks done).

---

### Step 6 — Global summary (if multiple plans were run)

After processing all the selected plans, show a consolidated summary:

```
## Global summary

| Plan | Completed | Blocked | PR |
|------|-----------|---------|----|
| {folder-A} | N/M | N | {url or —} |
| {folder-B} | N/M | N | {url or —} |

Worktrees removed: {list}
```

If any plan remained blocked: `"Review the blocks and run {invoke aisy-implement-feature} again to continue."`

Show the block below exactly once per run, never once per plan (D-07): print it here, right after this Step 6 global summary, when several plans were run. When only one plan was run and Step 6 is skipped, print it right after that plan's 5c final summary instead, still only once, not after every 5c in a multi-plan run.

Show it only when every plan in the run finished successfully, meaning every plan completed with all its tasks done. If any plan ended with blocked, failed or still pending tasks, show nothing: the "Review the blocks and run {invoke aisy-implement-feature} again to continue." line above is what the user sees instead, not this block.

Then close with:

```
✅ Done. Suggested next step:

🧹 {invoke aisy-clean-feature} to sync the specs, close the issue and delete the feature folder.
```

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

---

### Notes for the orchestrator

- **Worktree always**: even if it's a single plan. Never touch the main working tree while there are tasks in flight.
- **Worktree path**: always use the absolute path to the worktree as the working directory in the prompts to subagents.
- **Do not edit code directly**: you are the orchestrator. Delegate to subagents.
- **One task = one subagent**: do not group tasks.
- **Persist the state to disk after each task**: edit the `plan.md` immediately.
- **If git worktree is unavailable or fails**: inform the user and stop as described in Steps 0a and 2. Never run a plan without its worktree.
- **If the subagent_type does not exist**: use `general-purpose` and mention it in the summary.
- **`@human` tasks = never a subagent**: write/migration/deletion operations on PROD, the merge that triggers the deploy, and go/no-go decisions are executed **only by the user** (see `CLAUDE.md` § "Production data safety"). The orchestrator presents the steps, pauses, and waits for confirmation; it never delegates them nor executes them itself.
- **Parallel with shared paths**: if the user chooses parallel despite a conflict risk warning, proceed; if there are merge conflicts, report them clearly at the end.
