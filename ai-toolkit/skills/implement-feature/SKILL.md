---
name: aisy-implement-feature
description: Runs plans in isolated Git worktrees by default (up to 2 workers), or sequentially outside Git or in the current checkout on request. Resolves dependencies, retries tasks, and reviews lots. Git delivery includes specification alignment before publication, retains the worktree for review, and links the verified source issue for closure on merge when applicable. Trigger when the user says "implement-feature", "develop plan", "ejecuta el plan", "implementa el plan", "desarrolla el plan", or invokes /aisy-implement-feature.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Optional local observability

Only the orchestrator starts and ends capture in a trusted Windows Git worktree confirmed by Step 0a. Skip capture for a local folder. Preserve unattended permissions and command rules. Keep `.aisy/execution` independent. Use `git rev-parse --path-format=absolute --git-common-dir` to locate the installed `<git-common-dir>/aisy/observability/Observe.ps1`. Require `"enabled": true` in adjacent `config.local.json`. The writer checks runtime and worktree exclusions. Never enable capture, request access for it or write logs directly. If unavailable, denied, failing or missing an ID, silently continue without capture.

Check the first six lines of the installed writer for `-Signal` or `-Invocation` support (it uses `$args`, invisible to `Get-Command`). Skip capture if the installed writer lacks both switches. In Codex with `-Signal`, send each signal in order as a separate PowerShell command in its originating worktree. Use this exact single line with compact ASCII JSON and absolute paths using `/`. No variables, wrappers or other commands.

```powershell
'<json>' | powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '<writer>' -Runtime codex -Signal
```

Replace both placeholders. Skip capture if the writer path contains a single quote. Use the start receipt's `AISY2` JSON `invocation_id`. PostToolUse persists metadata asynchronously. If the receipt is missing, silently continue without capture. For Claude Code or an older Codex writer, require `-Invocation` and send each UTF-8 JSON object via stdin to `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<writer>" -Runtime claude -Invocation` (use `-Runtime codex` for older Codex writers). Exclude conversation, secrets, arguments and tool I/O.

- After Step 0a send `{"event":"start","skill":"aisy-implement-feature","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- In interactive Git runs require Step 5 checks and verified PRs for all selected plans. A stop after a verified task delivered here is partial work. In unattended mode use its own verified `done` gate, treat verified `continue` progress as partial and preserve the exact response format.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

If available directly from the runtime, include `session_id` and `execution_id` (Codex turn ID or Claude prompt ID) on `start` and each related activity. Add `parent_id` on a nested start only for a verified calling invocation. Never infer ownership from a shared turn, timing or name.

Send `{"event":"activity","invocation_id":"<id>","activity":"<category>"}` with the indicated fields per activity. For each direct call use `tool` with `tool_call_id` or `agent` with `agent_id`. Require native IDs tied to this invocation. Skip capture calls and leave uncertain links unattributed.

Use each verified v1 `plan` ID, numeric `batch` and `task` (`Txx`) as applicable. Use positive integers for ordinals and full verified Git IDs for `commit`. Omit missing fields. Only the plan writer sends execution, review and delivery activities, from its own `<W>`. Workers use the supplied invocation ID for activities only. Never relay an excluded worktree's activity through another checkout. Capture never gates work or changes permissions, retry budgets, records, prompts to the user or output formats.

For questions use `clarification`, for a required human handoff `intervention`, for a confirmed choice `decision`, and for work actually resumed after that input `resume`. Assign a distinct positive integer `decision` to each exchange in this invocation. Reuse it across its signals. After a stop use a fresh invocation ID and link resumption only by verified plan, task or review evidence. None of these signals implies a defect.

## Instructions

As the **orchestrator**, select the environment before discovering plans, select the plans, resolve their declared dependencies, dispatch subagents per task, persist each result and manage retries and blocks.

Use an **isolated worktree** per plan by default, even for one plan. Only interactive runs may use the **current checkout** on explicit request or a verified **local folder** outside Git. Both exceptions run sequentially.

---

### Unattended mode (explicit opt-in, one session)

Use this mode only when the invocation explicitly asks for unattended mode and gives the path to one `plan.md`. Never infer it, for example from a non-interactive session. This section overrides the steps below where they differ. In particular, every commit and git command follows **Unattended commits** at the end of this section.

**No interaction.** Ask no questions and never wait for a reply. Whenever a step would ask, pause for confirmation, stop for review or report `NEEDS_REVIEW` or `PENDING_HUMAN`, preserve the current state and end with `blocked`. Do the same if task agents or the native judge cannot be dispatched, or a required permission is denied. For an `@human` task, leave it unchanged and put its exact pending steps in the reason.

**Registro de ejecución.** La línea exacta `Registro de ejecución: activado` en el prompt del runner habilita las comprobaciones del registro de Step 4 en esta sesión. Sin esa línea, omite también las comprobaciones del registro. Solo en Claude Code desatendido, esa señal fija la suscripción para toda la sesión. Usa la misma activación para el inicio y el cierre. El runner aplica la baja al iniciar la siguiente sesión. La sesión es el único emisor en desatendido. Las tareas `@human` en este modo no generan eventos. Todas las comprobaciones y escrituras del registro son opcionales ante la regla de permisos requeridos. Aplica la regla de silencio de Step 4 también al campo `reason`.

**Setup.** The given path must be `<W>/specs/<folder>/plan.md`, a valid v1 plan in a linked worktree `<W>` (not `<R>`) that has its declared `branch` checked out; otherwise end with `blocked`. Run Step 0a, check `depends_on` with the table in Step 1 (any dependency that is not complete means `blocked`), and run Step 2b as the sequential writer, treating `HEAD` at session start as the selected branch commit. Skip plan discovery and selection, the mode question and Steps 0d, 2 and 2a: never create, switch or remove a worktree.

For optional v2 invocation capture, independent of the v1 execution record, use only already permitted commands and stdin. If unavailable, omit capture silently. When setup verifies the supplied plan, send `selection` with `plan`. Before the final answer send `delivery` with `plan` and the checked `commit` only for `done`.

**At most one task per session.** Apply the recovery, selection, task and review rules of Step 4. The session's single task is whichever of these it dispatches first:

- one plan task through Steps 4a–4d, including its single retry; or
- the correction of one finding of the latest `CHANGES_REQUESTED` round, as routed in Step 4e. If the attempt leaves no change under the conditions in Step 4e, add `Corrección: sin cambios. <reason>` under that finding using **Commit review updates**, so later sessions do not dispatch it again.

Recovery, record commits (including the blockers of an exhausted review) and judge reviews do not count as the task. After it, still run any lot review that is due, including the next round once every finding has its correction commit or no-change note. End the session before dispatching a second task or correction.

**No delivery.** Skip Steps 5 and 6: do not push, open a PR or remove the worktree. A later interactive run can finalize the completed plan.

**Final answer.** Return only a JSON object with exactly `status` and `reason` (a string):

- `done`: every identified task in `HEAD` is `[x]` or `[-]`, Step 4e verifies every required approval at `HEAD`, and the worktree is clean. A plan that already meets this needs no task.
- `continue`: the results of this session are committed, the worktree is clean, and a task, correction or review remains that can proceed without a person.
- `blocked`: anything else, including a task or lot recorded as blocked in this session. `reason` must state what the person needs to resolve.

#### Unattended commits

This protocol **replaces Commit a validated tree** (Step 2b) and every instruction in this skill that uses `GIT_INDEX_FILE`, `git write-tree` or `git --literal-pathspecs`; run none of those in this mode. It applies to every commit: import, task result, review correction, adoption mark, batch record, recovery and progress reconciliation. The other checks of those steps (attribution, approved content, subject, resulting records) still apply. Where they inspect a staged tree, inspect the index.

**Command form**, for every git command in the session: one plain, literal `git` command per tool call, with `<W>` as the current directory (the session starts there). Where this skill writes `git -C <W> ...`, run `git ...`. Use no environment variables, `$VAR`, `$(...)`, `&&` or other chaining, pipes, redirections or heredocs. Only the read-only inspections of the source in `<R>` (Step 2b) keep `-C <R>`.

Fix the approved branch, baseline commit, exact file paths with their intended content, and subject. The subject is a single line in double quotes that contains no `$`, backticks or double quotes; drop those characters from a task title, also when matching that subject during recovery.

1. Verify that `git symbolic-ref --short HEAD` prints the branch and `git rev-parse HEAD` the baseline.
2. Require `git ls-files --unmerged` and `git diff --cached --name-only --no-renames` to print nothing. The only exception is for entries staged by a recovered operation or by the `git rm` of an import: each must be an approved path whose staged content (`git diff --cached -- <path>`) matches the approved content. If anything else is staged or conflicted, abort without touching the index or files.
3. Run `git add -A -- <approved paths>`, naming each file. Never run `git add -A` without paths or `git add .`, and never pass a directory. Double-quote each path and prefix it with `:(literal)` if it contains `*`, `?` or `[` or starts with `:`. A path containing `$`, a backtick or a double quote cannot be committed in this mode. Omit paths whose approved deletion is already staged.
4. Require `git diff --cached --name-only --no-renames` to list exactly the approved paths, and `git diff --name-only -- <approved paths>` to print nothing.
5. Commit without a pathspec or staging options and with hooks active (never `--no-verify`): `git commit -m "<subject>"`
6. Verify the branch, the subject (`git log -1 --format=%s`), that the sole parent is the baseline (`git log -1 --format=%P`), that `git diff --name-only --no-renames <baseline> HEAD` lists exactly the approved paths, that their content in `HEAD` is the approved content, and that `git status --porcelain=v1 --untracked-files=all` is empty.

On any mismatch, failed command or permission denial, preserve the index, files and any created commit, and end with `blocked`, naming the command and Git's output. Never retry with another command form to get around a denial.

**Reduced guarantee.** The temporary index of the interactive protocol fixes the tree that gets committed. Here `git commit` records whatever the real index holds when it runs: a change staged by another process between step 4 and the commit is included, and step 6 can only detect it afterwards.

**Required permissions.** The user must configure the Claude Code allow rules `Bash(git add *)` and `Bash(git commit *)`. This skill and the runner never create or edit permission settings. Any other command that a step or task runs and the session does not already allow (such as tests, builds or `git rm`) needs its own rule.

**Codex CLI is not supported** in unattended mode: its `workspace-write` sandbox cannot create `index.lock` in `<repo>/.git/worktrees/<name>`, which is outside the worktree, so the session cannot commit.

---

### Step 0 — Select the environment and discover plans

#### 0a. Select the environment before discovery

Record the absolute starting directory. In unattended mode require the linked worktree and declared branch from **Setup** and go directly to the worktree list below. Any failure means `blocked`.

For interactive runs, check for the Git executable in the starting directory's execution environment.

1. If available, run `git rev-parse --is-inside-work-tree` there. On success with `true`, resolve the checkout root with `git rev-parse --show-toplevel`. Use the **current checkout** only if the user explicitly requested working here without another worktree. Otherwise select **isolated**. Both Git routes use the read-only worktree list below.
2. Only a confirmed missing executable or an unambiguous Git diagnostic that no repository was found permits a filesystem check for **local** execution. Inspect the starting directory and every ancestor through the filesystem root, including hidden entries. Check for a `.git` directory, file (including a linked worktree pointer), symlink or other repository indicators such as a bare repository layout or an explicit `GIT_DIR`. Require a complete inspection with no such indicators. An inaccessible path or broken link cannot establish absence.
3. On any other result, including `false`, a launch or permission error, an unverifiable repository indicator or an ambiguous check, stop before discovery. Report the failing command or path, the cause and any Git diagnostic. Never treat a nonzero exit alone as evidence of a local folder.

**Local folder.** Before discovery and any dispatch, warn the user that local observability and parallel execution via worktrees are unavailable and that tasks will run sequentially in the starting directory. Disable the execution log for this route. Continue directly to Step 0b without Git commands.

**Git worktree list.** Run `git worktree list --porcelain`. Take `<R>` from the first `worktree` entry and match the current checkout root to its registration. If the command fails or the registration cannot be verified, show the diagnostic and stop. Never switch environments after a failure.

#### 0b. Discover the plans

For a local folder, read only `specs/*/plan.md` and the corresponding requirements under the starting directory. Label the source `local` and report duplicate IDs as ambiguous. Skip the Git lookup below.

For both Git routes, use the following reading precedence. A discovery source does not change the selected execution directory.

Look for `specs/*/plan.md` in every listed worktree and pick one effective copy per plan `id` by following **Reading precedence** in the plan v1 contract (toolkit README, "Feature identity and plan format v1"): the worktree of the declared `branch`, then `git show <branch>:<path>`, then the main working tree. Read each plan and its `requirements.md` from that same copy, never combine states from different copies, and note its source: `worktree`, `branch` or `main`.

#### 0c. Classify each effective copy

A task is only a line with a `Txx` ID that follows the v1 task grammar (the Step 5a contract of `aisy-plan-feature`). Any other checkbox, such as `- [ ] Doubt: ...`, is a note and never counts. Pending tasks are those in `[ ]` or `[blocked]`.

For local discovery, offer unambiguous valid v1 plans with pending tasks or outstanding recovery or review. Retain completed plans for dependency checks. Apply the invalid and unsupported format rules below, skipping all commit, branch and publication checks.

For a valid v1 plan in a Git worktree, also check whether the plan file differs from its committed copy in `HEAD`. Check the index and the working file. In interactive Git runs, a pending Step 2b staging record for this plan also requires execution-mode recovery, even on clean HEAD. A changed tracked plan needs recovery even if its final task already shows `[x]`. A complete-looking worktree plan with no committed copy does not establish a completed dependency.

For a complete plan recorded on its declared branch, check the batch review gate in Step 4e against that commit. If a marked plan still needs a review or a recorded batch is blocked, offer it in execution mode for review or recovery, even when all tasks are resolved. Report inconsistent review records for intervention. Once the gate passes, use the read-only checks in Step 5 against the target base, PR and remote branch. If delivery is unverified, keep the plan selectable for finalization when its worktree is clean or its existing branch can be checked out in a worktree. Record the exact completed commit for a finalization-only selection.

| Effective copy | Action |
|----------------|--------|
| Valid v1 with at least one pending task (even if all of them are `[blocked]`) | Selectable |
| Valid v1 worktree copy with a tracked plan changed relative to `HEAD` and no pending tasks | Selectable for recovery |
| Valid v1 with no pending tasks, but no committed copy | Not offered. Report the missing committed copy. |
| Complete v1 requiring batch review or recovery | Selectable in execution mode. Resume review before any publication. |
| Complete v1 with verified batch gate and delivery | Not offered. Counts when evaluating dependencies. |
| Complete v1 clean on its existing declared branch, with delivery unverified | Selectable for finalization only. Use its recorded result to resume push and PR checks. |
| Other valid v1 with no pending tasks | Not offered. Report why it cannot start or finalize. |
| Invalid v1 | Report the violation and do not offer it; do not switch to another copy |
| v0 (no frontmatter) with pending tasks | List it as "requires migration" and refer the user to {invoke aisy-clarify}; never execute or migrate it here. Its `Feature Branch:` only serves to locate the copy you cite |
| `aisy_plan` greater than 1 | Skip it with a warning |

If no plan is selectable, report the ones you found and why none can run, then stop.

#### 0d. Make sure .worktrees/ is in .gitignore (isolated only)

Check whether `.worktrees/` appears in `<R>/.gitignore`. If it isn't, add it:

```bash
echo ".worktrees/" >> <R>/.gitignore
```

---

### Step 1 — Plan selection

**1. Select from the plans offered by Step 0.** With no selectable plans, report what was found and why none can run, then stop as described in Step 0. With exactly one selectable plan, select it automatically in its classified mode (including recovery or finalization only) and proceed to dependency resolution without asking for selection or confirmation. With multiple selectable plans, ask which to run with `AskUserQuestion`:

- `question`: `"Which plan(s) do you want to develop?"`
- `header`: `"Plans"`
- `multiSelect: true`
- Options: one option per selectable plan, with `label` = the plan folder name (e.g. `20261210-contrato-plan`) and `description` = `"{N} pending tasks ({B} blocked) — {relative path} — source: {worktree|branch|main|local}"`. Indicate when recovery or finalization only is needed. Always add an extra option `"All"` with `description` = `"Run all listed plans"`.

If the user selects none (empty response), inform them: `"You didn't select any plan. You can run {invoke aisy-implement-feature} again whenever you want."` and stop.

With capture active the coordinator sends `selection` per selected `plan` with the selection's `decision` number if applicable and any verified `issue` (positive integer) and `roadmap` ID. Include `commit` only for an exact match to the selected revision. Omit plans merely discovered or consulted as dependencies.

**2. Resolve dependencies**, also when only one plan was selected. Dependencies between plans come only from `depends_on` in the frontmatter, a list of plan IDs; do not infer them from file paths, prose or batch names.

**Local folder.** Replace the table with a recursive check of every declared ID against Step 0's local plans, including unselected and apparently finished dependencies. Require exactly one valid v1 match per ID. Track the current traversal path to detect cycles. A missing, ambiguous or invalid ID, a cycle or an unverifiable result stops all affected dependents. Wait for selected unfinished prerequisites in dependency order. Immediately before starting a plan, refresh the lookup and require every prerequisite to pass **Local completion** (Step 5) read-only. Report the failing chain and reason, count skipped plans as unfinished and continue with independent selections in sequential mode.

For Git, look up each ID among the effective copies from Step 0 and apply the first row that matches:

| State of the dependency | Effect on the plan that depends on it |
|-------------------------|----------------------------------------|
| Part of a dependency cycle | No plan in the cycle starts, nor any plan that depends on them |
| Absent: no valid v1 plan has that `id` | Does not start |
| Has a `[blocked]` task, a recorded batch blocker, or was stopped or could not start in this run | Does not start |
| Complete: at least one task, only `[x]` or `[-]`, and the completed state and any required reviews are committed and verified in the effective copy | Can start |
| Tasks complete and required batch reviews pending | Wait if that plan is selected for execution. Otherwise report the missing review and do not start its dependents. |
| Shows complete but its current result is uncommitted | Wait if that plan is selected for recovery. Otherwise report the missing recorded result and do not start its dependents. |
| Incomplete, selected and still waiting to run | Runs after it; re-evaluate when it finishes |
| Incomplete and not selected | Does not start; suggest adding it to the selection |

Re-evaluate right before starting each plan, reading the dependency's current effective copy. For every plan that does not start, tell the user which dependency prevents it and why, and count it as unfinished in the final summary. The other plans continue. If none can start, stop.

**3. Choose the execution mode.** For local and current-checkout runs, use sequential mode even when the user selects all plans. Skip the mode question. Only in isolation, ask with `AskUserQuestion` if two or more plans can run and parallel dispatch is available in this session (Step 3). If the runtime cannot support it, explain the limitation and use sequential mode.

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

### Step 2 — Select the working directory

For the current checkout, preserve the selection once before preparing any plan, even if the first plan only needs finalization. Then prepare each plan right before it starts, once its dependencies allow it.

Use the absolute execution directory as `<W>` and `{worktree_path}` for every agent. For **local** execution use the starting directory and skip Steps 2a and 2b. For the **current checkout** use the verified checkout root from Step 0a. Neither route may create, attach or remove a worktree.

The branch is always the `branch` value in the plan's frontmatter, used verbatim; never derive it from the folder name. `<folder>` is the plan's folder name under `specs/`. For a finalization-only selection, run the pre-setup checks from Step 2a before creating or attaching anything. Use its existing declared branch and recorded plan, stopping for review if either has changed or is missing.

**Solo copia actual — preparar un plan cada vez**

Antes de modificar nada, avisa de que se pierde el aislamiento y de que los cambios de rama, archivos, índice y commits afectarán a la copia actual. Conserva su ruta absoluta incluso si es un worktree vinculado. Ante cualquier fallo, ambigüedad o cambio inesperado, muestra la causa y detente conservando los archivos y el índice. Nunca fuerces el cambio, guardes cambios en stash ni restaures la copia automáticamente.

Antes de preparar el primero, fija por ID la fuente efectiva de Step 0, carpeta, rama declarada y referencia y commit de origen de **todos** los planes seleccionados, incluidos los que esperan dependencias. Para cada fuente de ejecución en la copia actual, guarda y verifica ahora su instantánea de Step 2b. Para fuentes de rama y finalizaciones conserva el commit verificado con la carpeta completa y sus requisitos. Si alguna fuente no se puede preservar o verificar, detente antes del primer cambio. Después, para cada plan:

1. En `<W>`, verifica la rama de partida y el commit de `HEAD`. Repite `git worktree list --porcelain` y confirma el registro de la copia. Si otra entrada ocupa `refs/heads/<branch>`, detente. Comprueba la referencia local exacta con `git show-ref --verify --quiet refs/heads/<branch>` y distingue existencia (0), ausencia (1) y error. Si existe, fija su commit y comprueba que sigue correspondiendo a la selección. Si falta, solo para ejecución, identifica la base según las instrucciones del repositorio o la elección expresa del usuario y verifica su commit exacto. En ausencia de base indicada aplica la resolución de Step 5a. Nunca supongas que la rama activa o la del plan anterior es la base.
2. Sin escribir, inspecciona `git --no-optional-locks status --porcelain=v1 -z --untracked-files=all`, los diffs del índice y de la copia, y los conflictos. Exige ambos limpios y ninguna operación Git en curso. Para ejecución admite únicamente una importación completa verificada según Step 2b o, ya en la rama declarada, una recuperación verificable según Steps 4 y 4e. Atribuye cada ruta y versión, incluidas las preparadas y sin seguimiento, al mismo resultado, revisión o importación. La ubicación bajo `specs/<folder>` por sí sola no acredita la autoría. Ante cambios ajenos o dudosos detente antes de cambiar de rama o registrar nada.
3. Para ejecutar, recupera por ID la fuente fijada y revalídala según Step 2b. Contrasta el árbol de destino con la selección y exige que el plan se pueda reutilizar o importar íntegro. Si hay una importación pendiente en la propia copia, exige que el cambio deje intactos sus archivos y entradas de índice. Si el commit de destino (punta verificada de la rama existente y libre o base verificada de la rama nueva) carece de `<P>`, identifica los archivos limpios registrados en origen que retirará este cambio o que ya retiró un cambio verificado anterior en esta ejecución y comprueba que podrás recuperarlos de la instantánea sin colisiones. Revalida el registro, las referencias, el estado y la fuente justo antes de actuar. Si la rama declarada está activa, reutilízala sin cambiar nada. Si existe y está libre, usa `git switch --no-guess --no-overwrite-ignore <branch>`. Si falta, informa de la base verificada y usa `git switch --no-overwrite-ignore -c <branch> <base-commit>`. Registra si creaste la rama.
4. Verifica que `git symbolic-ref HEAD` devuelve `refs/heads/<branch>`, que `HEAD` coincide con el commit previsto y que la copia y el índice conservan el estado esperado. Continúa con Step 2a para finalizar o Step 2b para ejecutar. Omite las instrucciones de aislamiento.

**Isolated only — create or reuse the worktree**

Run `git -C <R> worktree list --porcelain` again and apply the first row that matches. If the list or branch lookup fails unexpectedly or is ambiguous, show the diagnostic and stop this plan without changing environments.

| Observed for `<branch>` | Action |
|-------------------------|--------|
| A worktree other than `<R>` shows `branch refs/heads/<branch>` | Reuse the path in its `worktree` line |
| `<R>` shows `branch refs/heads/<branch>` | Stop this plan and ask the user to switch `<R>` to another branch |
| `git -C <R> show-ref --verify --quiet refs/heads/<branch>` exits 0 | `git -C <R> worktree add "<R>/.worktrees/<folder>" "<branch>"` |
| The same command exits 1 | `git -C <R> worktree add -b "<branch>" "<R>/.worktrees/<folder>" HEAD`, and tell the user which commit the new branch starts from |

If `git worktree add` fails (for example, because the path already exists), stop this plan, show Git's output and leave the path untouched. Never fall back to switching branches in `<R>`.

Record the **absolute path** of the worktree (`{worktree_path}`) and the branch (`{branch}`) of each plan — all the subagents for that plan will receive this path as their working directory. Also record whether this run created the branch (the `-b` row).

---

### Step 2a — Verify a finalization-only selection

This is a read-only check. Before worktree setup, verify that the existing declared branch still points to the exact completed commit recorded in Step 0. Read the plan and its requirements from that commit. The plan must have the selected ID and branch, be valid v1, and have at least one identified task with every task in `[x]` or `[-]`. If a worktree is already registered for the branch, verify it below before continuing. Otherwise Step 2 may attach the verified existing branch to a worktree.

After obtaining the worktree, and before publication, the writer verifies the checked-out branch and `HEAD` against the selection, confirms that the working plan and requirements still match that commit, and requires `git --no-optional-locks -C <W> status --porcelain=v1 --untracked-files=all` to be empty. On any mismatch, failed check or drift, stop for review and preserve the worktree. If a pending Step 2b staging record is found, stop for execution-mode recovery before publication. This mode skips Steps 2b and 4 entirely. It does not import, update or stage a plan, recover a result, or dispatch a task.

---

### Step 2b — Import the plan folder

Do this for each execution-mode plan after Step 2 and before dispatching its first task. The orchestrator does it in sequential mode. The plan's worker does it in parallel mode. Pass the selected plan's source and, when read from a branch, the commit used for discovery.

`<R>` is the main working tree, `<W>` is `{worktree_path}`, `<P>` is `specs/<folder>` and `{id}` is the `id` in the frontmatter. `git -C <W> symbolic-ref --short HEAD` must print `{branch}`; otherwise (it exits 1 on a detached HEAD or during a rebase) stop this plan. Record `git -C <W> rev-parse HEAD` as the import baseline.

Para cada fuente de la copia actual, antes de preparar el primer plan guarda fuera de la copia, en un directorio privado nuevo, los bytes completos de cada archivo de `O` según **Source set and equality**. Registra rutas literales, modos Git, hashes de blob, eliminaciones y procedencia (rama y commit de origen, selección y cambios locales verificados). Comprueba los bytes guardados contra la fuente, los archivos registrados limpios contra su árbol y cada excepción contra Step 2. Verifica identidad, requisitos y entradas preparadas antes del cambio. Conserva la instantánea hasta verificar la importación o reutilización de ese plan y, ante fallo, indica su ubicación y detente sin restaurar nada.

En la copia actual, antes de cada cambio comprueba que las fuentes pendientes siguen intactas o que su ausencia corresponde a un cambio verificado de esta ejecución. Antes de cambiar de rama, identifica en el árbol de destino todas las rutas pendientes que desaparecerán y comprueba que son archivos limpios registrados y recuperables de sus instantáneas. Contrasta las retiradas previstas con el estado posterior y regístralas por ID y ruta. Antes de usar cada fuente, revalida su referencia original, commit, árbol, identidad, requisitos y contenido guardado. Si la propia ejecución avanzó la rama de origen, exige la cadena de commits validados desde el origen y que el árbol del plan pendiente siga idéntico. Ante deriva o retirada sin justificar, detente y conserva las instantáneas pendientes.

Si `<R>` y `<W>` coinciden, usa la instantánea del ID seleccionado o su árbol de rama fijado para todas las comprobaciones de origen. Nunca compares la carpeta consigo misma, la copies sobre sí misma ni ejecutes `git rm` para importarla. Sustituye la tabla **State of the copy** por estas reglas y omite los diagnósticos entre carpetas de **Reuse**.

- Si el commit de destino contiene la selección completa y coincide con la instantánea o es el commit verificado de la rama seleccionada, reutilízalo. Comprueba cualquier recuperación en Step 4 antes de despachar.
- Para importar, exige una fuente completa, identidad compatible en destino y ausencia de commit de protocolo. Si el commit de destino carece de `<P>` y cambiaste a una rama existente y libre o a una recién creada, revalida la referencia y el commit de origen, el contenido guardado, la rama activa y el índice según **Preflight the index**. Exige que `HEAD` siga en el commit de destino fijado antes del cambio. Usa ese commit como base de la importación y único padre del registro. Antes de escribir, comprueba todas las rutas dentro de `<W>/<P>`. Rechaza enlaces, redirecciones, colisiones y archivos inesperados, incluidos los ignorados. Conserva intactos los artefactos pendientes verificados. Crea exclusivamente los archivos ausentes cuya retirada verificaste en este cambio o en uno anterior, con los bytes y modos guardados, sin sobrescribir nada.
- En toda importación exige que la copia sea completa y coincida con la instantánea en rutas, bytes, blobs, modos y eliminaciones. Si difiere del commit de destino, sigue **Commit the import**. Comprueba también los modos de las entradas preparadas, del árbol validado y del commit resultante contra la instantánea. Ante discrepancias detente antes de avanzar.
- Ante cualquier otro estado detente. Tras el registro trabaja sobre la copia activa y omite la comparación final con la fuente inicial.

For separate checkouts, the source `<R>/<P>` is frozen. Never write, stage or delete anything there. Record its existence, `git -C <R> status --porcelain=v1 -z --untracked-files=all -- <P>`, and the paths and hashes of `O` before any import. Compare them again when the plan ends and report any difference. Before copying, check that the source still matches the snapshot. If it changed, stop and rediscover the plan.

#### Source set and equality

The source set `O` is the union from `git -C <R> ls-files -z -co --exclude-standard -- <P>` minus the paths from `git -C <R> ls-files -z -d -- <P>`. Read the NUL-delimited paths literally and deduplicate them. This includes committed, modified and untracked files while excluding ignored untracked files and files deleted in the working tree. For a current-checkout snapshot, compute `O` once at selection in the source checkout. Never recompute it from a later branch. Only the current-checkout route may import a missing source folder from a verified snapshot after a confirmed removal.

`<W>/<P>` **equals the source** when the same two commands run with `-C <W>` give exactly the files of `O` and the Git blob hashes match. In either checkout, hash each working file using `git -C <tree> hash-object --path=<f> -- <f>` so Git applies that checkout's filters. For a comparison with the committed copy, use the paths and blob hashes in `git -C <W> ls-tree -r -z HEAD -- <P>`. Read Git command failures as errors. They do not prove that a path is absent.

#### State of the copy

A copy is **complete** when its `plan.md` is valid v1, declares the selected `id` and `branch`, and its declared requirements file is present in the same copy. For a committed copy, check both files in the tree of the commit. There is a **protocol commit** when `git -C <W> log --format=%s -- <P>` includes the import subject `chore: {id} import <folder>`, a task result subject `{type}: {id} Txx {title}`, or the adoption subject `chore: {id} batch review required` with its verified preamble change for this plan. A mention of the ID elsewhere in a commit message is insufficient. Apply the first row that matches:

| State | Observed | Action |
|-------|----------|--------|
| Registered | The working copy and `HEAD` are complete, and either a protocol commit exists, the committed copy equals the source, or `HEAD` is the previously selected branch commit | **Reuse** |
| Import pending | The main-tree source is complete, and either this run created the branch and its plan folder is still unchanged from `HEAD`, or no folder exists at `<P>` in the worktree or in `HEAD` | **Import** |
| Copied, not registered | The main-tree source and worktree copy are complete and equal, the folder has changes to register, there is no protocol commit, and any plan already at `HEAD` has the same ID and branch | **Commit the import** |
| Not verifiable | Any other case, including a partial copy, a missing requirements file, an unresolved path, or conflicting plan identity | **Stop** |

#### Import

1. Apply the index preflight below before copying or running `git rm`. Preflight every path inside the relevant plan folder. Use literal paths and ensure they resolve within their respective checkouts. Stop if a destination would overwrite an ignored or untracked file, or if the worktree no longer matches the state classified above.
2. Copy every file of `O` from `<R>` to the same relative path in `<W>`. When importing over the clean inherited folder of a new branch, run `git -C <W> rm -- <f>` only for paths tracked in that inherited folder that the source removed.
3. Check that the source still matches the snapshot and that `<W>/<P>` is complete and equals it. If a copy or Git operation failed, or equality cannot be verified, stop before committing and show the error. Preserve the current contents and never use `--force`.
4. Commit the import.

#### Commit the import

1. **Preflight the index.** Check the branch, import baseline and source snapshot again. Inspect `git -C <W> diff --cached --name-only --no-renames -z HEAD --` for all staged paths and `git -C <W> ls-files --unmerged -z` for conflicts. Stop if there are conflicted index entries, any staged path outside `<P>`, or any staged change inside `<P>` whose blob or deletion differs from the intended source snapshot. Protect those existing staged changes as well as worktree files.
2. **Stage and validate the snapshot.** Run `git -C <W> add -A -- <P>`, then obtain the immutable indexed tree with `git -C <W> write-tree`. Compare that tree to the baseline using `git -C <W> diff --name-only --no-renames -z <baseline> <tree> --`. Every changed path must be within `<P>`. Check `git -C <W> ls-tree -r -z <tree> -- <P>` against the source snapshot for the exact path set and blob hashes, and confirm the indexed plan and requirements are complete. If the tree equals the baseline tree, proceed only after verifying that the committed copy matches the snapshot.
3. **Commit the import.** Use **Commit a validated tree** below with the subject `chore: {id} import <folder>`. Check the source snapshot and its match with the worktree folder before the commit and after verifying it.

#### Interactive staging for Step 4d

Only the interactive Git writer uses this protocol for results staged through Step 4d. In unattended mode follow **Unattended commits** exclusively. The staging retry is independent of the agent retry in Step 4c.

1. Before staging or accepting a recovered result, look up the plan's pending record in the directory returned by `git -C <W> rev-parse --absolute-git-dir`, private to this worktree and outside the tracked tree. Save the plan ID, result (task ID or finding identity), branch, baseline commit, exact approved snapshot relative to it (paths, blob IDs, modes and explicit deletions), full prior index (`git -C <W> ls-files --stage -z`) and exact authorized command including working directory and ordered literal arguments. Initialize separate staging and commit attempt histories, both empty. On recovery compare against the stored approval. Never replace a pending record or reset the budget by changing the snapshot, command or session.
2. Persist each transition atomically using a unique sibling temporary file and atomic rename under exclusive writer ownership. Before **each staging** invocation append its number (1 or 2) and mark it in flight. Require that write to succeed before launching Git. Immediately persist the outcome, exit status if available and diagnostic evidence. An unfinished staging attempt, conflicting record or uncertain read or write requires review.
3. Only a recorded first failure with proof that Git ran **and** Git or OS diagnostics identifying transient I/O during writing (such as an interrupted write or temporary sharing violation) permits a retry. A generic exit code or `Permission denied` alone is insufficient. A denial by the execution environment always stops the plan.
4. Immediately before retrying, including on resume, verify the same authorization, branch, baseline HEAD and exact working changes against the saved approval. Include untracked files, check every blob and mode and confirm each deletion. Compare the entire conflict-free index to its saved state. Each entry must be unchanged or match the approved path, blob and mode exactly, with absence allowed as a change only for an approved deletion. If the full approved tree is already staged, proceed directly to validation. Otherwise repeat the identical command once. Never change permissions, arguments or command form.

On denial, unclassified failure, second failure, conflict, concurrent change, mismatch or inconclusive check, persist a terminal stop if possible. Report the cause, command and available diagnostics, preserve files, index, commits and record, and stop for human review before further work. Apply these stops before any resume or skip. A recorded success requires full staged validation without another add. Retire the record only after verifying the resulting commit.

#### Commit a validated tree

The import, task-result, batch-review and recovery paths use this protocol after validating the full indexed tree. In unattended mode, use **Unattended commits** instead. Keep the approved branch, baseline commit, tree ID, subject and working snapshot for the operation.

1. Reserve a unique temporary index path outside the worktree, with no file at that path. Set `GIT_INDEX_FILE` only for `git -C <W> read-tree <tree>` and the commit command below.
2. With the original Git environment, verify that the branch and baseline are unchanged, the real indexed tree is the approved tree, and the caller's working snapshot is unchanged. Stop if anything differs. With the temporary index environment, commit without a pathspec or staging options. Keep the normal Git hooks active.

   ```bash
   git -C <W> commit -m "<subject>"
   ```

3. With the original Git environment, verify the resulting commit has the expected branch, sole parent, tree and subject. Check again that the real index and the caller's working snapshot match. On any failure or unexpected difference, including a concurrent edit or a hook changing the tree, stop for review. Report what Git recorded and preserve the real index, files and any created commit. Remove only the temporary index created for this operation and restore the original process environment, including on failure.

#### Reuse

Copy nothing. From here on, read and update the copy in `<W>`. If the main-tree copy is absent or diverges, tell the user. When both folders exist, show `git diff --no-index --stat "<R>/<P>" "<W>/<P>"` as a diagnostic only. This command can include ignored files and may exit 1 when the paths differ. Then continue to the Task loop.

#### Stop: not verifiable

Write nothing. Show the difference or identify the missing or invalid file. Preserve both copies for reconciliation and stop before dispatching a task. A parallel worker returns `FINAL_STATUS: NEEDS_REVIEW` with the paths and the concrete reason. In sequential mode, ask the person to reconcile the copies and resume once the selected plan can be verified.

---

### Step 3 — Execution mode

Each plan has one writer who updates `plan.md` and `progress.md` and, on Git routes, records those updates in Git. Task agents edit the files assigned to their task and return a report to the writer. The plan and its progress record are read-only for task agents.

#### SEQUENTIAL mode (one plan at a time)

The orchestrator is the writer. Re-evaluate dependencies (Step 1) and select the working directory (Step 2). In the current checkout, carry the preserved sources across iterations. Use each pending plan's original selection and the latest verified results on declared branches for completed dependencies. For local execution, go directly to the task loop and local finalization (Steps 4–5). For Git execution, run the applicable import or reuse checks (Step 2b), task loop (Step 4) and finalization (Step 5). For a finalization-only plan, verify Step 2a and go directly to Step 5. Wait for each task and its result to be recorded before dispatching the next eligible task. Only when a plan finishes or stops do you start the next one.

#### PARALLEL mode (isolated only, up to 2 simultaneous workers)

Only use parallel mode when the active runtime exposes background plan workers and lets those workers dispatch task agents and the native judge. Check the actual capabilities of the session. If worker dispatch is unavailable or cannot be verified, explain the limitation and use sequential mode on the same isolated worktrees.

For up to two eligible plans at a time:

1. The coordinator resolves dependencies and sets up each worktree (Steps 1–2), then starts one background worker per plan with the **Worker prompt**. Use an available general-purpose worker of the active runtime that can dispatch task agents and the native judge. Antes de iniciar cada worker de ejecución, el coordinador comprueba si existe el directorio de suscripción con las reglas de Step 4 y comunica el resultado como `activado` o `desactivado`. Si omite la comprobación o no puede verificar el directorio, comunica `desactivado`. El coordinador no emite eventos del registro de ejecución v1.
2. The worker is the sole writer for its plan. Pass the explicit mode and recorded completed commit when applicable. It applies Steps 2b, 4 and 5 for execution, or verifies Step 2a and goes directly to Step 5 for finalization only. Each execution-mode worker dispatches one task agent at a time.
3. Wait for the workers to finish. The coordinator reads the reports and, when needed, the plan's persisted state. It never uses the reports to rewrite `plan.md` or `progress.md`, stage or commit a worker's changes, or publish a worker's branch.
4. Re-evaluate dependencies before launching another worker. If a worker reports that task-agent dispatch is unavailable, wait until the worker has ended before transferring ownership. Finish waiting for other active workers, explain the fallback and use sequential mode. Read the persisted plan in the existing worktree before resuming.

With capture active the coordinator links each worker dispatch via `agent` and its `plan`. Include the invocation ID and the Optional local observability section in the worker prompt only when available. Do not copy them into task or judge prompts.

**Worker prompt** (one per plan in parallel mode):

```
You are the sole writer for one plan. Run its pending tasks in order in the assigned worktree. Only you may update its plan and progress files and record them in Git. Each task agent edits its assigned files and returns a report.

Plan path: {worktree_path}/specs/{folder}/plan.md
Plan ID: {id}
Plan mode: {execute_or_finalize_only}
Selected completed commit for finalize_only: {completed_commit_or_none}
Worktree path: {worktree_path}
Branch: {branch}
Main working tree (read-only source): {main_root}
Branch created in this run: {yes_or_no}
Discovery source and branch commit, if applicable: {plan_source_and_commit}
Registro de ejecución: {activado_o_desactivado}
{optional invocation ID and observability instructions for activities only}

Use the explicit mode. For finalize_only, verify Step 2a first and go straight to Step 5. Stop with NEEDS_REVIEW if the selected commit, plan, branch or worktree state differs. For execute, apply Steps 2b, 4 and 5 in order. When a step requires a decision from the person, stop and report NEEDS_REVIEW, or PENDING_HUMAN for an @human task. Leave the task for the person. If an execution-mode session cannot dispatch task agents, stop with NEEDS_REVIEW and the reason "task-agent dispatch is unavailable".

{verbatim Steps 2a, 2b, 4 and 5 from this skill}

Return the task IDs and their persisted states, the commit references for recorded results, the PR URL or the reason it was not created, and the worktree path and disposition.
FINAL_STATUS: COMPLETED | BLOCKED | NEEDS_REVIEW | PENDING_HUMAN
```

---

### Step 4 — Shared task loop

> Dispatch from the absolute directory selected in Step 2. For Git, run the loop below starting at the optional execution log.

En la copia actual, justo antes de cada despacho, incluidos reintentos, correcciones y juez, verifica de nuevo la ruta, `git -C <W> symbolic-ref HEAD` contra `refs/heads/<branch>` y el commit esperado para ese despacho. Si no coinciden, detente y conserva la copia. Mantén los commits de árbol validado, la revisión por lote y la entrega por PR de Steps 4–5.

#### Local folder only — record and review without Git

The sequential orchestrator alone writes `<P>/plan.md` and `<P>/progress.md` in the starting directory. This section replaces the log, Git recovery and all branch, index, history and commit operations in Step 4. Use the shared rules referenced here with verified local files in place of committed copies. Proceed directly to Step 5 after this loop.

**Capture a new lot.** Check existing records first using the resume rules below. Before adoption or any work on a new lot, inventory the starting directory by relative path, type, mode and SHA-256 of file bytes or link target, without following links. Exclude only this plan's `progress.md` and the writer's private snapshot storage. Keep immutable copies sufficient to reconstruct both sides of every change, including deletions and binary files, in protected local storage outside the working files. Record the storage reference and digest of the ordered manifest as `Base` under the Step 4e lot record in `progress.md`. Use Step 4d's header and sections from the first write. Verify readability and digests before relying on any snapshot. Never substitute today's files for a missing historical base.

**Resume before dispatch.** On entry and before each new task, correction or review, reread both records and verify the plan ID, ordered lots and tasks, states, reasons, evidence and review history against the saved snapshots and actual files. Replay recorded changes from each base in order, checking before and after digests, including absence. Check earlier versions at their recorded boundaries and the latest expected versions on disk. Check linked artifacts and requirements too. For an interrupted attempt, partial write, missing baseline for prior work, conflicting records, unexplained change or stale verdict, preserve everything, identify the discrepancy and ask for review before repeating work or advancing. Never silently reset a task or renew an approval. Handle an intact interrupted round as described below.

**Run and record one task.** Follow Step 4e's adoption and lot order, adding `Batch review: required` once before the first task and recording the edit against the first base. Use the persisted base on resume. Start each subsequent lot from the previous approved content. Apply **Check execution conflicts** before each task, retry, correction or lot review, including on resume. Follow **Select the next pending task** and Steps 4a–4c for context, human handoff, evidence and the single retry. Give agents the verified local progress as read-only context. Persist the task ID and starting snapshot before dispatch. After each attempt check that both records remain untouched and inspect all differences against that snapshot. Preserve the same baseline and existing work on retry. Stop for review on uncertain attribution.

Apply Step 4d's v1 block edits and **Record task memory** using direct file comparisons. Under the lot, append the task ID, result, evidence or blocker and exact changes (paths, before and after references, additions, deletions or explicitly no changes). For `[-]` require explicit authorization and a concrete `Reason`, recording both with the ID. Keep prior attempts and cycles. Save the resulting snapshot and verify the intended edits and files by rereading them before advancing. Stop on a blocker. Review every resolved nonempty lot, including an entirely dropped lot, before the next one.

**Review local content.** Use Step 4e's native judge, round limits, verdict validation, correction routing and reopening rules. Replace commit references with verified local snapshots. Persist each `in_progress` start with lot, cycle, round, ordered IDs, unchanged `Base`, candidate manifest reference and digest as `Punta`, and exact requirements path and digest as `Requisitos`. For every round, consolidate the applicable Review entries, validation scope and task checks from the verified local candidate plan by task ID or lot, including shared criteria once as in Step 4e. Give the read-only judge those criteria, recorded evidence and skip reasons in one invocation with those inputs, the requirements contents and the complete base-to-candidate diff, including the plan and all corrections, even if empty. Recheck the start record and inputs against disk before attaching the report, findings and result to that same round. A mismatch prevents approval and requires review. An interrupted start consumes a round. Recover only a completed native report for those exact inputs, otherwise record `invalid` with its reason.

Record each correction against its finding with the same change and evidence checks as a task, or its verified no-change reason. Recheck the entire lot from its original base. Only a verified `PASS` sets `approved`. Persist exhausted blockers and any attributable task blocks before stopping. Keep previous rounds and cycles in `progress.md`.

For local verification, use **Local completion** in Step 5 in place of Step 4e's **Verify approvals at a commit**. The rest of Step 4 describes the Git workflow and the shared rules referenced above.

#### Preparar el registro de ejecución opcional

El registro solo se aplica con Git. Solo el escritor puede emitir el [registro de ejecución v1](../../README.md#registro-de-ejecución-v1) de su plan. Aplica estas comprobaciones al llegar a un punto de emisión, antes de crear cualquier directorio, marcador o evento del registro.

En paralelo, la línea del coordinador refleja la presencia de la suscripción al iniciar el worker. El worker comprueba su presencia en cada punto de emisión, incluso si recibió `Registro de ejecución: desactivado`, y vuelve a comprobarla antes de cada escritura. Si se instala la suscripción durante la sesión, el worker puede emitir a partir del siguiente inicio de tarea. En secuencial interactivo decide el propio escritor y comprueba la suscripción antes de cada escritura. En desatendido, el escritor aplica estas comprobaciones solo si recibió la línea exacta de activación del runner. Solo en Claude Code desatendido con esa señal, da por verificada la suscripción, omite los puntos 1 y 2 y empieza por la guarda de archivos versionados del punto 3. No consultes el directorio de suscripción por ningún medio en ese modo, tampoco al cerrar un inicio.

1. Identifica el directorio Git común a partir de información Git ya verificada o de los metadatos del checkout consultados con la herramienta nativa de ficheros. Para un worktree vinculado, sigue el puntero `gitdir:` de `<W>/.git` y resuelve el fichero `commondir` de ese directorio Git. Resuelve cada ruta relativa respecto al directorio del fichero que la declara. Si no puedes identificar el directorio común con certeza, omite el registro.
2. Justo antes de cada escritura, comprueba con la herramienta nativa que `<git-common-dir>/aisy/execution/` existe como directorio. Comprueba solo su existencia, sin abrir ni modificar su contenido. Si no existe, omite la escritura. Sin suscripción, el flujo sigue sin comandos adicionales, mensajes, preguntas ni permisos.
3. Con la suscripción confirmada, antes de preparar rutas o emitir, ejecuta `git ls-files -- .aisy` desde `<W>`. Si hay alguna entrada o Git falla, desactiva el registro para el resto de la sesión. Usa únicamente rutas bajo el `<W>` verificado y el ID validado del plan. Comprueba que las rutas de escritura siguen dentro del worktree, que los directorios existentes son reales y que ningún componente es un enlace simbólico, una unión de directorios ni una redirección equivalente. Usa solo la herramienta nativa de ficheros del runtime para crear directorios y ficheros. Como único escritor, verifica inmediatamente antes de cada creación que el destino está libre. Si no puedes comprobar las rutas o efectuar la creación nativa tras verificar la ausencia, desactiva el registro. No uses shell, scripts, hooks, PID ni variables de entorno para emitir.
4. Antes de crear el directorio del plan o cualquier evento, verifica que `<W>/.aisy/execution/.gitignore` es un fichero regular con una única línea `*` (con o sin el salto de línea final). Si no existe, crea primero ese marcador con la regla `*`. Si existe con otro contenido o tipo, desactiva el registro y consérvalo.
5. Para un inicio, usa solo los nombres de las entradas `NNNN-start.json` y `NNNN-end.json` de `<W>/.aisy/execution/<plan-id>/` al reservar rutas. Cuenta los nombres ocupados aunque su contenido esté incompleto. Asigna el máximo ordinal de cuatro dígitos más uno, o `1` si no hay entradas, y verifica que los dos destinos estén libres. Si no puedes determinarlo con certeza, el número supera `9999` o hay una colisión, desactiva el registro. Conserva `exec` en memoria para su cierre. Los nombres sirven solo para reservar rutas de escritura. Nunca leas el contenido de los eventos ni uses el registro para decidir sobre el plan.

El registro es de escritura única. Si una comprobación o escritura del registro falla o se deniega, desactívalo en silencio para el resto de la sesión, sin reintento ni limpieza de lo que ya exista. Omite cualquier explicación de la omisión o del fallo en los mensajes, informes y el `reason` del resultado desatendido. Conserva el motivo real de intervención si lo hay. Continúa el flujo normal con los mismos permisos, resultado, reintentos, prompts, códigos de salida y status. Los eventos existentes permanecen intactos.

#### Emitir los eventos del registro

Cada fichero de evento contiene una sola línea JSON con `aisy_execution: 1`, `kind: "task"`, `event` (`"start"` o `"end"`), `plan` (ID v1), `exec` (entero) y `task` (`Txx`). El fichero se llama `NNNN-start.json` o `NNNN-end.json`, con `exec` rellenado a cuatro dígitos. Usa solo los campos del contrato publicado. El mtime del fichero indica la hora aproximada del evento.

- Inicio. Tras las comprobaciones de 4a y en el punto indicado por 4a-bis o 4b, aplica la preparación del registro y crea `NNNN-start.json` con `event: "start"` y `baseline` igual al ID completo del commit base verificado en 4a. Puedes incluir `agent` con la etiqueta del plan sin `@` y `mode` con `"sequential"`, `"parallel"` o `"unattended"` cuando proceda. Solo si la herramienta confirma la creación, conserva en memoria el inicio pendiente de cierre y su identidad.
- Cierre con resultado. Tras la verificación completa del commit en 4d y antes de avanzar o devolver un bloqueo, intenta un cierre de ese inicio con `outcome: "completed"` para `[x]` o `outcome: "blocked"` para `[blocked]`. Incluye `commit` con el ID completo del commit de resultado verificado.
- Cierre al parar. En cualquier salida controlada del escritor tras un inicio pendiente, si consta que no se creó un commit de resultado, intenta un cierre con `outcome: "stopped"`. Puedes incluir `cause` con el valor enumerado que mejor corresponde a la decisión de parar. Usa `"review_required"` para una parada para revisión, `"dispatch_unavailable"` si el ejecutor no está disponible, `"result_unverified"` si falla el registro o la verificación del resultado, `"permission_denied"` si se deniega un permiso requerido por la tarea, u `"other"` para otra parada controlada. Si un commit de resultado pudo crearse pero quedó sin verificar, conserva el inicio abierto.
- Para cualquiera de los cierres, usa la identidad guardada en la sesión, aplica las comprobaciones del registro de nuevo y verifica por nombre que existe su fichero de inicio y que la ruta de cierre está libre. Crea `NNNN-end.json` con `event: "end"` solo si se confirmó el inicio en esa sesión. No recrees un inicio desaparecido ni vuelvas a intentar un cierre omitido o fallido.

Los reintentos comparten el inicio de la primera ejecución. La recuperación de resultados, la revisión de lotes y sus correcciones, las tareas `[-]`, la adopción, la importación, la finalización y la limpieza carecen de eventos propios. Una interrupción abrupta puede dejar un inicio abierto.

#### Optional invocation activity in Git

The following signals go only to `Observe.ps1`. The two subscriptions are independent. Never inspect, create or change execution records for capture. Capture failures never affect v1. Include `exec` only from a v1 start this writer confirmed for that task in this session. Otherwise omit `exec` and keep sending verified activities. Recovery does not replay prior calls or results.

- At the first Step 4b dispatch or interactive sequential Step 4a-bis handoff send one `task`, for example `{"event":"activity","invocation_id":"<id>","activity":"task","plan":"<v1 ID>","batch":1,"task":"T01","exec":3}`. Use the actual IDs. For a pending `@human` task in parallel or unattended mode send only `intervention`.
- Send `retry` for an actual Step 4c retry, keeping the task identity. Link each agent call separately. A verified Step 2b staging retry is a distinct `retry` with its own `tool_call_id` when known. Neither consumes a review round.
- After Step 4d verifies the result commit, send `artifact` with `artifact` set to `plan`, absolute `artifact_file`, `plan`, `batch`, `task`, verified `commit` and eligible `exec`. The committed task block determines its result. Count only newly verified work towards a partial delivery.

#### Recover a pending correction or task result before dispatch

After import or reuse in Step 2b, verify that the worktree is still on the selected branch. Read the plan and, if present, its progress record, both at `HEAD` and in the working copy. Inspect `git -C <W> status --porcelain=v1 -z --untracked-files=all`, `git -C <W> diff --unified=0 HEAD -- <P>/plan.md` and the staged changes. Check the literal progress path separately for ignored content or an unexpected file type. Stop for review on either of those findings or on a branch mismatch, an unreadable or invalid copy, an unresolved conflict, an in-progress Git operation or a failed inspection.

In interactive Git runs, before any review recovery, applying the table (even on clean HEAD), repairing memory or dispatching any agent or judge, look for the pending record from Step 2b. Resolve a finding record through **Reconcile a correction** in Step 4e first, then repeat the inspection from the verified HEAD. Stop for review and preserve the record on unreadable, conflicting or incomplete evidence. Without a record, never infer a pending correction from paths alone.

For an interactive task record with a commit attempt, including one still in flight, inspect branch history first. Never stage or commit that result again. Require a single commit at HEAD on the saved branch with the saved baseline as sole parent, validated tree and exact subject. Repeat the post-commit checks in Steps 2b and 4d against the saved approval, including the task block and progress entry. A hook rejection, recorded failure, terminal stop, missing commit or unresolved uncertainty requires human review under Step 2b even with a fully staged index. Only after successful verification retire the record, reuse the commit and resume inspection from clean HEAD.

For an interactive task record without a commit attempt, complete these read-only checks before any reconstruction, repair or other write. Apply Step 2b's stops and check the staging attempt history first. Even on clean HEAD or with a fully staged index, verify the authorization, branch, baseline, exact working snapshot (including plan and progress) and full index against the saved record as for a retry. On any discrepancy or uncertainty, follow Step 2b's stop procedure. A missing or reverted approved progress entry is a concurrent change. Only on a match, verify the pending task result below without editing it and resume **Commit and verify** in Step 4d with that record, bypassing ordinary recovery.

Apply the review-specific recovery rules in Step 4e when the changes are the adoption mark, a batch record or a task blocker derived from a committed review.

| What the writer can verify | Action |
|---|---|
| Worktree and index are clean and `HEAD` contains the current plan state | Read the recorded state and verify its memory as described below. If an earlier attempt may already have committed a particular task, its exact result subject in the plan's path history and its recorded block in `HEAD` confirm that result. A result recorded with memory also requires its matching entry in that commit. Do not replay an already committed `[x]`. |
| The working plan is valid v1, and its only differences from `HEAD` are a result checkbox and sublines in the first pending task's block | Verify the specific result, its memory entry and all remaining changes as described below. If verified, finish recording that result through Step 4d without dispatching the task again. |
| The plan is unchanged but the worktree or index is dirty, or anything else is ambiguous | Preserve the worktree and index and stop for review. |

A pending result must be `[x]` with the evidence required in Step 4c or `[blocked]` with a concrete `Reason`. The ID, assignment, title, description and `Check` must match the block at `HEAD`. Inspect the staged and unstaged diffs and untracked paths. All changes must be attributable to that same task and consistent with its evidence or blocker. If a staged version differs from the intended working version of a file, or attribution cannot be established, stop for review. If the progress entry already matches the pending result, keep it and check that all other progress content matches `HEAD`. Only when there is no persisted approval and the progress file is either absent in both copies or unchanged from `HEAD`, reconstruct that entry from the verified pending block using Step 4d. Preserve a partial or conflicting edit for review. Reuse **Commit and verify** in Step 4d with the current `HEAD` as the baseline. Do not re-edit the checkbox or dispatch the task to recreate the result. If the commit fails, preserve the current files and index and stop with Git's output.

When resuming from clean `HEAD`, validate the progress identity and task entry structure using Step 4d. Compare each recorded task entry to the committed plan. The plan is authoritative for state and evidence. A plan with no previous progress record can start recording on its next result. If an existing entry disagrees with a verifiable committed result, repair that entry from the committed block using the format in Step 4d, preserving other entries and the lot section. Record the repair in a `chore: {id} reconcile progress` commit with a validated tree that changes only `<P>/progress.md`, using Step 2b. If a previously committed progress file is missing, identity, history or evidence is ambiguous, or the repair fails, stop for review before dispatch.

When stopping for review, report the worktree path, `git -C <W> status --short` and the plan diff that makes the case ambiguous. Ask the person to reconcile it before resuming in sequential mode. In parallel mode return `FINAL_STATUS: NEEDS_REVIEW` with that information and let the coordinator report it. No writer change, checkout, reset or overwrite is implicit in this handoff.

#### Select the next pending task

After resolving any interrupted result, read `{worktree_path}/specs/<folder>/plan.md` again from the same worktree and adopt it for batch review using Step 4e. Count only lines with a valid `Txx` ID. Tell the user how many tasks there are in total and how many are completed. Use Step 4e to select the first lot in file order that still needs work or approval. Within it, choose the first `[ ]` or ordinary `[blocked]` task. A recorded `[blocked]` remains pending on a new run and its `Reason` is part of the task context. For a judge blocker, follow the reopening rules in Step 4e first. If recovery just committed a `[blocked]` result, stop this run without dispatching it. If there are no pending tasks, complete any pending reviews before finalization.

#### Specification alignment in Git execution

Recheck the committed plan under **Identify the specification-alignment task** below before task selection and review. For a plan with an alignment task, schedule it in file order as the last task of the last lot. Run it on the declared feature branch through Steps 4a-4d, after the earlier tasks have resolved. Use the committed requirements' `Spec impact` inventory as a starting point. Compare the changes actually implemented with the product and technical specifications, the linked roadmap item and any other affected specifications. Resolve the roadmap row by its stable `Roadmap Item:` ID or, for a historical feature without that header, by an exact and unique match to its canonical issue URL. If the delivered work completes that item, update only its `Status` cell to `✅ Done YYYY-MM-DD` on the feature branch. Preserve any existing `Done` or `Dropped` status and date. Record the updates and evidence of documents already aligned or the reason a linked item is absent or ambiguous. Require a verified `[x]` result for the task and include its changes in the final lot review. If the task is missing when required, misplaced or marked `[-]`, apply **Resolve an alignment inconsistency** below. A plan with verified historical provenance may start or resume its existing tasks and reviews under the usual Step 4 rules. Check that all identified tasks are resolved at finalization.

**Identify the specification-alignment task (read-only).** Read the plan and requirements at the checked commit. Identify the task by its required work, independent of title or task ID. Apply the same position, scope and evidence checks to a plan containing that task even if it has no marker. If the current preamble contains the exact line `Spec alignment: required`, require it exactly once and require the task. Also inspect reachable Git versions of this plan on the declared branch by its path and ID, following a verified prior path or committed import source when applicable. If a prior version of the same plan adopted the marker, a missing current marker is an inconsistency. Stop for plan correction. A prior alignment task in the same plan also prevents treating a version that lacks that task as historical.

A plan with neither the marker nor the task qualifies for the historical exception when its origin is verifiable through either route:

- **Historical v1.** Identify a reachable revision of the same plan from before the alignment contract. Verify the bundled planner at that revision where the project and toolkit share repository history, or use committed provenance that ties that plan revision to an identifiable release or commit of the old planner. Inspect the planner revision to confirm that the alignment requirement was absent.
- **Migrated v0.** Identify the source v0 and the resulting v1 migration in Git history, or use committed migration evidence that identifies the source contents and the authorized conversion. Verify continuity using the feature branch, plan folder and requirements. Compare the source and converted tasks as in `aisy-clarify` Step 1m, including retained order, states and mapping to `Txx`. A faithful migration following Step 1m qualifies even when performed after the alignment contract took effect.

For either route, trace the verified origin to the plan at the checked commit. Confirm that existing tasks remain identifiable in order and that later changes to their text, states or evidence and any added tasks are supported by task results or documented authorized edits. A date, a missing marker by itself, or an unsupported migration or version label is insufficient. Report the verified origin and planner or migration revision when applying the exception.

**Resolve an alignment inconsistency.** If the marker, task or provenance cannot be verified, preserve the current plan and report the concrete discrepancy. In interactive mode obtain explicit authorization for the correction. Use {invoke aisy-plan-feature} to regenerate an entirely pending plan when its regeneration rules allow it. For a started plan, use {invoke aisy-clarify} Step 1p to restore the missing marker or task from verified history or to add the required marker and a final pending alignment task, as applicable. Preserve existing IDs, task order, completed task blocks and evidence. If restoring the task cannot meet those rules, stop for reconciliation. Revalidate the authorized correction in the committed plan and recheck affected lot approvals before resuming. In parallel return `FINAL_STATUS: NEEDS_REVIEW` for the coordinator to obtain authorization. In unattended mode return `blocked` with the reason.

#### Check execution conflicts

On every run and resumption, before acting on the next task, retry, correction or Step 4e review, compare it with the current plan across lots, requirements, any `design.md`, recorded decisions and completed work. Check for execution conflicts defined in Step 5a of `aisy-plan-feature` even without a migration warning. Allow earlier independent work in file order. Stop this plan at the first affected action, without skipping ahead or changing task states. Other plans still use only Step 1's explicit `depends_on` rules.

- Stop before dispatching a task or `Check` that repeats the lot judgment under any name or expects a native `VERDICT` through Step 4c. Propose moving its criteria to the lot's Review entry.
- Allow a separate opinion only if the plan cites a requirement or project policy mandating an independent decision and defines its scope, distinct criteria and effect on delivery for each outcome. Otherwise treat it as a duplicate. Use Steps 4a–4d for ordinary evidence tasks and Step 4a-bis for human decisions. Verify the decision evidence and apply the specified effect before advancing. Only Step 4e can approve the lot.
- For exclusive alternatives, count completed work when checking that only the confirmed branch can run. Stop before either option if the choice is missing, contradictory or both branches remain executable. A scheduled `@human` decision itself follows Step 4a-bis. Include the exact choice in its confirmation. Hold the affected lot's review until the choice is reflected in the plan and `design.md`.
- Report the affected IDs and required correction. In interactive mode ask for the missing decision and direct protected edits to {invoke aisy-clarify} Step 1p. A parallel worker returns `FINAL_STATUS: NEEDS_REVIEW` for the coordinator to ask, or `PENDING_HUMAN` for an `@human` task. In unattended mode return `blocked` with the reason. A choice alone never authorizes cancellation. Resume affected work only after verifying the authorized correction in the verified local plan for local execution or the committed plan for Git.

Repeat Steps 4a–4d for each pending task in the selected lot. After each result, return to lot selection so a completed lot is reviewed before starting another.

#### 4a. Build the context for the subagent

Before the first attempt for a task, verify that `git -C <W> symbolic-ref --short HEAD` matches `branch` and `git -C <W> status --porcelain=v1 --untracked-files=all` is empty. If either check fails, stop and report the branch or changes. Record the current `HEAD` as the task baseline. Read the first pending task in file order from the active plan and use its agent tag for routing.

Extract the v1 frontmatter, the preamble between the closing frontmatter delimiter and the first lot, the current lot heading, and the exact task line with its contiguous sublines. Include any existing `Reason` so a retry can address it. Exclude all other lot bodies and task blocks. Resolve the `requirements` field to an absolute path within this worktree. Include the current committed contents of `<W>/<P>/progress.md` and its absolute path as read-only context. If there is no record yet, say that there are no recorded task results. Use the same progress snapshot on retry.

```
Plan frontmatter:
{complete v1 frontmatter}

Plan preamble:
{text before the first lot, after the frontmatter}

Current lot:
{lot heading}

Task to perform:
{exact Txx line and its contiguous sublines}

Working directory: {worktree_path}
Requirements: {absolute_requirements_path}
Progress file (read-only): {absolute_progress_path}

Progress context:
{committed progress.md contents or no recorded task results}

Use the progress record as context for previous results. Implement only this task in the assigned worktree. You may write its files and verification artifacts. Leave the active plan, progress file and Git state to the writer. Do not edit either record, change branches, stage, commit, push or manage worktrees. If the task requires a disposable test repository, keep test operations isolated from the plan's worktree and other real worktrees.

End your final response with exactly one status line and one evidence line:
STATUS: COMPLETED
EVIDENCE: {identifiable command and result, or link to a verification artifact in the plan folder}

If you cannot finish, use STATUS: BLOCKED: {specific reason}. Give any evidence available, or EVIDENCE: none if no evidence was obtained.
```

#### 4a-bis. Intercept `@human` tasks (NEVER executed by the agent)

**Before dispatching anything**, look at the task's tag. If it is `· @human` (write/migration/deletion on PROD or its hosting/database dashboard, the merge that triggers the deploy, go/no-go decisions, or reads only possible from a web dashboard):

- Leave the task to the person.
- In parallel mode, stop without processing or changing the task and return `FINAL_STATUS: PENDING_HUMAN` with its exact steps. The coordinator reports the pending action without updating the worktree. El worker no emite eventos v1 para esa tarea.
- In sequential mode:
  - En modo interactivo con Git, emite el inicio del registro justo antes de presentar la acción a la persona, siguiendo las comprobaciones del registro opcional.
  - **Present the exact steps to the user** (the plan itself details them) and **pause**, waiting for their confirmation.
  - If the person explicitly confirms they performed the step, pass `[x]` and their confirmation to Step 4d. Record who or what role confirmed it, the date and the step they confirmed, without inventing details.
  - If they postpone it or cannot perform it, pass `[blocked]` with the reason `pending human action` to Step 4d. Never dispatch or retry an `@human` task through an agent.

Only if the task is **not** `@human`, continue with 4b.

#### 4b. Dispatch the subagent (first attempt) — non-`@human` tasks only

Solo con Git, emite el inicio del registro justo antes de la primera invocación, siguiendo las comprobaciones del registro opcional.

Invoke with `Agent`:
- `subagent_type`: agent detected by `@tag` or `general-purpose`
- `description`: short text ≤ 60 characters
- `prompt`: the prompt from 4a

#### 4c. Evaluate the result

After each agent report and before any edit or retry, verify the recorded branch and `HEAD` are unchanged. Verify that `git -C <W> diff --cached --quiet HEAD --` and `git -C <W> diff --quiet HEAD -- <P>/plan.md` both exit 0. If the task agent touched the plan, changed Git state, or these checks failed, preserve the worktree and index, report what changed, and stop for review. A failed check is not a task result to commit.

A `STATUS: COMPLETED` report qualifies only with a usable `EVIDENCE:` value:

- An identifiable command and its exit code or explicit result, relevant to the task's expected outcome.
- A relative Markdown link to an existing artifact inside `<W>/<P>`, optionally with an anchor pointing to the pertinent entry. Resolve its path within the plan folder and confirm the artifact records the claimed result.
- For an `@human` task, the explicit confirmation obtained in Step 4a-bis. A task agent cannot supply this confirmation.

Examples:

```text
STATUS: COMPLETED
EVIDENCE: git diff --check: exit 0.

STATUS: COMPLETED
EVIDENCE: [Installation matrix](verification.md#installation-matrix)

STATUS: BLOCKED: The test repository has no authorized remote.
EVIDENCE: none
```

Check that the reported result supports the task. Free-form claims, missing or contradictory fields, nonexistent or external artifacts and irrelevant evidence are insufficient. Do not treat an unverified claim as a command you ran.

| Report | First attempt | Reattempt |
|---|---|---|
| `STATUS: COMPLETED` with usable evidence | Record `[x]` in Step 4d | Record `[x]` in Step 4d |
| `STATUS: BLOCKED: <reason>` with a concrete reason and an `EVIDENCE:` line | Give the agent the blocker and retry once | Record `[blocked]` with the blocker in Step 4d |
| Unusable report, including missing output | Identify the missing or unusable entry and use the retry to verify the existing work and correct the report. Ask for the missing evidence without repeating work that can already be verified. | Record `[blocked]` with the concrete reason the result remains unverifiable in Step 4d |

There is a single retry shared by both failure categories. For the retry, keep the same task and baseline, use the same context from Step 4a, and add the specific failure or missing field. Keep and inspect the existing task changes. Do not require a clean worktree before retrying the same task. Evaluate the new report with the checks above.

#### 4d. Persist and commit the task result

Only the writer edits `<W>/<P>/plan.md` and `<W>/<P>/progress.md`. Before recording a new result, confirm both files still match the task baseline in the worktree and index, including expected absence of `progress.md`. Check the literal path for unexpected untracked or ignored content. If either record was changed by another process or the agent, preserve the changes and stop for review. In `plan.md` change the checkbox and sublines of this `Txx` block only. Preserve the title, description, any `Check`, the preamble and all other task blocks.

- For `[x]`, write one `  - Evidence: <verified result>` and remove any previous `Reason` in that block.
- For `[blocked]`, write or replace the single `  - Reason: <specific blocker>`. An old `Evidence` from a different result must not be presented as evidence of completion.
- Each subline must fit the v1 limit of 300 characters. Put evidence that requires more detail in a verification artifact in the plan folder and link to it. Keep the blocker concrete in the plan and use the artifact for any longer notes.

Validate the new plan against the v1 rules in Step 5a of `aisy-plan-feature`. Compare it with the baseline using `git -C <W> diff --unified=0 HEAD -- <P>/plan.md`. Only the target block's checkbox and sublines may differ. If either check fails, preserve the worktree and index and stop for review.

**Record task memory**

Create `<W>/<P>/progress.md` on the first recorded result. Use `# Progreso`, `Plan: {id}`, `## Tareas` and `## Lotes` as the file heading, identity and sections. Under `## Tareas`, insert or replace a single `### {Txx}` entry for the recorded task. Continue to identify it by `Txx` when retrying a blocked task, regardless of report wording. Leave other entries and `## Lotes` intact. Use this entry format:

```markdown
### T01

Estado: x
Resumen: Se verificó el registro en un repositorio de prueba.
Evidencia: [verification.md](verification.md)
```

Other steps, skills and tools match the literal tokens of this file and of the Step 4e records, so never translate them, whatever the language rule in `## Language` says: `# Progreso`, `Plan:`, `## Tareas`, `## Lotes`, `### Txx`, `Resumen:`, `Evidencia:`, `### Lote N`, `Tareas:`, `Base:`, `Ciclo:`, `Estado:`, `#### Ronda N`, `Punta:`, `Requisitos:`, `Resultado:`, `Motivo:`, `Corrección: sin cambios.`, the values `x`, `blocked`, `pending`, `approved`, `in_progress`, `PASS`, `CHANGES_REQUESTED` and `invalid`, and the plan line `Batch review: required`. Free text such as summaries, reasons and findings follows the language rule.

Use `Estado: x` for a verified completion, with a brief summary of the verified change and an evidence link to its verification artifact or to `plan.md` naming the task ID. Use `Estado: blocked` for a blocked result, with its concrete `Reason` as `Resumen` and a link to the plan block where it is recorded. Keep each field on one line and write it from the verified result. Check that the progress header identifies the plan, task headings are unique, the target entry matches the updated block, and all content outside that entry is unchanged from the baseline. For a new file, verify the expected heading, identity, sections and only the new entry. On inconsistency stop for review and preserve the files and index.

**Commit and verify**

Commit the plan block, its progress entry and the task's changes together. Confirm the branch and baseline still match. On interactive recovery with a pending task record, reuse the approval checked in Step 4 without replacing it. Otherwise record the approved snapshot as the exact path set changed by this task relative to the baseline, including the verified plan block, the verified progress record and each intended blob, file mode or deletion. Inspect the worktree and index, using NUL-delimited paths and `--no-renames` when listing differences. Stop without staging if attribution is ambiguous, there are conflicts, or the index contains a path or version outside that snapshot. In recovery, accept prior staged entries only when they match the approved snapshot. The clean baseline from Step 4a applies across both attempts.

In interactive Git runs, apply **Interactive staging for Step 4d** in Step 2b, including on recovery. Consult the record before accepting a recovered snapshot. Stage only the approved literal paths, including deletions, with `git --literal-pathspecs -C <W> add -A -- <approved-paths...>`. Omit already staged deletions when fixing the initial command. If the full approved tree is already staged, skip the command. After staging or skipping, run `git -C <W> write-tree` and check its full difference from the baseline. The staged path set, blobs, modes and deletions must match the approved snapshot. Check the plan block and its progress entry from the staged tree again. A new staged path, changed content or concurrent change stops the plan before any commit.

Use **Commit a validated tree** in Step 2b with the subject `{type}: {id} {Txx} {title}`. Use the repository's commit type appropriate to the task, or `chore` if it only records progress. Use the task title before `:` and render any `#N` in it as `issue N` to avoid issue-closing syntax. On a staging stop or any commit failure, report Git's output, retain the worktree and index as they are, and stop before dispatching or finalizing. Do not retry the task to solve a commit failure.

For interactive task results, immediately before invoking `git commit` in Step 2b, atomically mark the sole commit attempt in flight in the pending record with the validated tree ID and exact subject. Do not launch it if the write fails. Immediately persist the outcome, available exit status and diagnostics atomically. Inspect history as in Step 4 even on failure. Preserve the record for human review on any failure, including an uncertain write.

After committing, confirm the subject with `git -C <W> log -1 --format=%s`, check the recorded block and matching progress entry with `git -C <W> show HEAD:<P>/plan.md` and `git -C <W> show HEAD:<P>/progress.md`, and require an empty `git -C <W> status --porcelain=v1 --untracked-files=all` before proceeding.

Después de verificar el commit, emite el cierre con su resultado si hay un inicio pendiente en esta sesión, siguiendo las comprobaciones del registro opcional.

After a verified `[x]` commit, return to lot selection. A verified `[blocked]` commit ends this plan's task loop. Report the task ID, commit and blocker and retain the worktree. When Step 4e needs to record blockers for several tasks from the same committed verdict, finish those records one task per commit before returning the blocked result.

#### 4e. Review each lot before advancing

**Adopt the plan and resolve the review range**

After recovery and before the first task dispatch, add the exact line `Batch review: required` to the v1 plan preamble if this is its first execution under this protocol. Preserve the plan's frontmatter and task blocks. Commit the preamble change alone with the validated-tree protocol below. A missing mark is an inconsistency if the plan's branch history already contains the mark or a batch record for this plan. Leave an older plan unmarked when only inspecting a dependency or finalizing a delivery.

Identify each nonempty lot by the number in its v1 heading and its ordered list of `Txx` IDs. A lot with identified tasks all marked `[-]` still requires review. Start with the first lot whose approval is pending, invalid or blocked. Keep its tasks in file order. Once they are all `[x]` or `[-]`, review the lot before dispatching any task in a later lot. Resume an existing review or block before selecting another lot.

Use the persisted `Base` when resuming. For the first new lot, use the parent of the adoption commit if the plan has no earlier results. For a plan with results already present at adoption, before recording the mark identify the parent of the earliest verifiable task-result commit in the first lot with prior work. Check the task IDs, result blocks and ancestry in the 005 history. Account for all existing results and their lot boundaries. For each later lot use the last approved lot's tip as its base so that any intervening changes outside `progress.md` are included. If an earlier lot must be reviewed after later lots have already committed results, use its historical tip only when that boundary is verifiable and all later changes can be assigned to their own lots. Stop for review when the history or a correction cannot be separated this way.

**Commit review updates**

Only the writer updates the marker or a review record. Start from the verified branch and clean baseline. For a marker change validate the exact preamble edit and the full plan under the v1 rules. For a review change validate the identity and the targeted lot or round change and preserve all task entries and other lot records. Use the `progress.md` header and sections from Step 4d if the first record is a review. Stage only the approved literal path, run `git write-tree`, verify the full tree difference and its blob against the intended change, and use **Commit a validated tree** in Step 2b. Use `chore: {id} batch review required` for adoption and a `chore: {id} batch {N} {transition}` subject for review updates. Confirm the committed change and clean worktree before proceeding. If a write or commit fails, report it and preserve the worktree and index.

Under `## Lotes`, store one active record per `### Lote N`, with `Tareas: T01, T02` using the ordered task IDs, `Base: <commit>`, `Ciclo: <positive integer>` starting at `1`, and `Estado: pending`, `Estado: approved` or `Estado: blocked`. Within this record store numbered `#### Ronda 1` and `#### Ronda 2` in order, as used in the active cycle. Each round has `Punta: <commit>`, `Requisitos: <blob>` and `Resultado: in_progress`, `PASS`, `CHANGES_REQUESTED` or `invalid`. Use full object IDs. For an invalid result or a blocked lot include `Motivo: <specific reason>` at the appropriate level. Record each blocking finding under its round with its location, problem and required correction, and its `Txx` when attribution is verified. Record reasons without creating additional lot or round headings from report text. Git history retains previous versions and cycles.

**Run the native judge**

From the plan at the candidate tip, combine the lot's applicable Review entries, validation scope and task checks into one set of criteria keyed by task ID or lot. Include shared criteria once and identify the recorded evidence and reasons for skipped tasks. Send these criteria with the inputs in point 2 in a single native invocation per round, including on re-review. Round 1 is the only initial review of the cycle. Process the judge's report here, without requesting ordinary task `STATUS` or `EVIDENCE`.

Count the committed starts in the active cycle before dispatching. Only start round 1 or 2. Once both starts exist, resolve any outstanding result before determining approval or exhaustion.

1. With the verified branch and a clean worktree, fix the candidate tip to the current commit for the active lot or to its verified historical tip. Confirm the base is an ancestor of the tip, both are in the declared branch's history, and the plan at the tip contains this lot's ordered IDs with resolved states. Resolve the requirements path from the candidate plan and obtain its exact blob from the tip. Obtain the complete diff with `git -C <W> diff --no-ext-diff --binary --full-index <base> <tip> -- . ":(top,literal,exclude)<P>/progress.md"`. Retain the range even for a lot without implementation changes.
2. Before dispatch, commit this round's `in_progress` record with the base, tip, requirements blob and ordered IDs. Use the native `judge` profile of the active runtime, with `<W>` as working directory. Supply the lot and IDs, base and tip, the exact requirements blob contents and the full diff. If the runtime requires the judge to read these inputs itself, give it the object IDs and exact read commands for the same contents. Ask the judge to report the native verdict and each blocking finding's location, problem and required correction. For a historical candidate, read file versions from the tip and use a disposable copy of that tip for any checks that need files on disk. Keep the assigned worktree read-only for the judge.
3. Accept exactly one explicit `VERDICT: PASS` or `VERDICT: CHANGES_REQUESTED` on the first line of the native final report. Allow the Markdown emphasis used in the native contract. A `PASS` can include non-blocking observations. An error, missing final response, contradictory report or `CHANGES_REQUESTED` without actionable blocking findings is `invalid`. Before recording the verdict, confirm the round-start commit is still present, the branch and clean worktree match the invocation, and any commits since round start affect only `<P>/progress.md` and preserve the exact round identity. If another change or unverified state intervened, preserve the worktree and stop. The persisted start counts on resumption and its stale verdict cannot authorize the new diff.
4. Commit the outcome for the same round and references. Set `Estado: approved` only for `PASS`. On any other outcome keep `Estado: pending` if a round remains, otherwise set `Estado: blocked` and record the reason. Count rounds by persisted starts. An invalid result consumes its round. Before round 2 for `CHANGES_REQUESTED`, route corrections as below. The next invocation reviews the entire interval from the same base with its new candidate tip and requirements blob. A verified `PASS` advances the scheduler to the next lot.

For capture, link the judge's `agent` activity to `plan`, `batch`, `cycle` and `round` from the committed start. Carry those fields through every signal for this round. After verifying the verdict commit, send one `review` with that `commit` and one `finding` per committed blocker with that `commit` and its positive `finding` ordinal in the report. The committed `progress.md` determines the verdict. Re-reading a round creates no new review.

**Route corrections and record exhausted reviews**

Attribute a finding to a `Txx` only when its requested behavior, the task scope and the committed changes identify one owner. For an attributable finding, give that task's agent the finding and the context in Step 4a for the actual task. For a lot-level finding, route it to the agent responsible for the affected files or requirement and give it the lot context. Choose an available implementation agent when the responsible profile is read-only. Leave `@human` changes for the person, with the same handoff as Step 4a-bis. Require the status and evidence from Step 4c. On re-entry, use a verified correction commit for the same finding and current history, or its committed `Corrección: sin cambios.` note from unattended mode, to avoid redispatch. Where a correction attempt leaves no change, continue to the remaining review if the worktree is clean and the report gives a concrete reason.

Verify the changes against the finding. Use `fix: {id} batch {N} cycle {C} round {R} finding {i}` with the finding's ordinal in the committed report. Require `<P>/plan.md` and `<P>/progress.md` unchanged in files, index and commit. In unattended mode use **Unattended commits** and stop on uncommitted changes at re-entry.

In interactive Git runs, after verification and before staging, atomically create the **Interactive staging for Step 4d** record in the directory returned by `git -C <W> rev-parse --absolute-git-dir`. Alongside the plan, branch, correction baseline HEAD, approved changes, prior index and command, save the lot, cycle, round, finding ordinal and exact finding, verdict commit and `<P>/progress.md` blob at that commit, expected subject and initially empty add and commit attempts. Apply **Reconcile a correction** immediately and on resume.

For capture, retain each finding's identity through routing. Send `correction` only for a verified fix, with its own `commit` and the original `finding` ordinal. Use `iteration` for a verified no-change attempt. On `finding` and `correction` include the affected `task` only for a verified owner. Set `reason` from documented evidence to `requirements`, `planning`, `implementation`, `verification`, `environment` or `unknown`. Include `source_invocation_id` only when the finding or fix proves the exact causal invocation. The affected task, file or reviewer alone cannot establish cause. Never send report text.

**Reconcile a correction** (interactive Git only)

1. Check the saved verdict against the latest committed `CHANGES_REQUESTED` for the active pending lot. Verify its start and verdict in branch history through the correction baseline, ordered tasks, cycle, round, Base, Punta, Requisitos and exact finding at that ordinal. Require the same report at HEAD and a unique attribution. Reject a prior resolution at the baseline, a conflicting note or any unexplained intervening change.
2. If a commit was attempted, inspect history first, even for an in-flight attempt. Never stage or commit again. A failed hook, recorded failure, missing commit or uncertain outcome requires review even if the index looks complete. Otherwise go directly to step 4 below.
3. Otherwise require the saved branch and baseline HEAD. Apply all Step 2b staging stops and verify the working snapshot and entire index against the record as for a retry. Skip add for the exact approved index. Otherwise use the original authorized command for the first attempt or the single eligible retry, counting all sessions. Run `git -C <W> write-tree` and verify the full baseline diff against the approved paths, blobs, modes and deletions as in Step 4d, excluding both metadata files from the approval. Use **Commit a validated tree**. Before invoking commit atomically mark the attempt in flight with its validated tree and subject. Persist its outcome and diagnostics atomically as soon as available.
4. Require exactly one matching commit after the verdict, at HEAD on the saved branch, with the correction baseline as sole parent, the exact finding subject and validated tree. Recheck the full approved diff, unchanged plan and progress, real index, files and clean status. Only then retire the record and continue with the remaining findings and normal review schedule. Recovery dispatches no task or judge and consumes no round.

On any discrepancy, failed check or uncertain write, report the cause and any recorded commit, preserve files, index, history and record for human review and stop as in Step 2b.

If the second review still requests changes and every blocking finding has a verified task owner, record `[blocked]` and a concrete `Reason` for each responsible task through Step 4d, using the committed verdict as evidence for attribution. Each task's previous `Evidence` remains available in Git history. Do this one task at a time and use an already recorded matching blocker on re-entry. If any finding is at lot level, or the review ended without a usable verdict, the committed lot blocker suffices. Preserve the task blocks and their evidence in that case. Stop the plan, report the lot, cycle, last round and reason, and keep the worktree.

**Resume review**

Check the committed lot record before dispatching anything. An interrupted `in_progress` consumes that round. Recover its verdict only from a completed native response tied to the exact invocation and unchanged reviewed input. Otherwise write `invalid` and its reason and use the remaining round, or register the exhausted lot blocker. If a review-only update failed before its commit, recover it only when the exact edit and attribution can be verified against `HEAD` and the saved invocation, committed review record or verified first adoption. Use **Commit review updates** with the approved paths and preserve a differing staged version. If Step 4d was interrupted while recording a judge-attributed blocker, the committed exhausted review identifies the affected task even when it was previously `[x]`. Verify that only its block and matching progress entry changed and reuse Step 4d's commit protocol. Keep all other uncommitted states for review under Step 4.

To reopen an exhausted lot, require an identifiable committed correction that addresses its blocker or the person's explicit approval to retry after resolving a transient failure. Without either, return the recorded blocker. A parallel worker reports a required decision to the coordinator. Record a new cycle on the same base and preserve the prior cycle in Git. For judge-attributed blocked tasks, resolve the recorded blockers through Steps 4a–4d before the new review. A lot-level blocker with resolved tasks returns directly to review. If committed changes after the last approved lot belong to that lot, start a new cycle on its verified base to review the updated range. When a change invalidates an earlier lot, re-review it only if its range and all later boundaries can still be established.

**Verify approvals at a commit**

Use this read-only check for discovery, dependencies and publication. Read the plan and progress from the same commit on the declared branch. An unmarked plan with no evidence of adoption keeps its legacy behavior. A missing mark after adoption, malformed or missing required record, or unverifiable history is insufficient to pass. In the active cycle of each nonempty lot, require `Estado: approved`, one or two consecutive rounds and a final `Resultado: PASS` with no blocker. Verify the exact ordered IDs against the plan and confirm in branch history that the winning round began as `in_progress` and was committed as `PASS` in order with identical base, tip, requirements blob and IDs. Check that the base and tip are reachable ancestors of the checked commit in the expected order, the plan at the tip has the same lot composition with resolved states, and that its requirements path resolves to the recorded blob.

Walk the approvals in lot order. The first base must be the verified pre-work baseline described above. For each subsequent base, the previous approved tip must be an ancestor with no changes outside `<P>/progress.md` in between. Require the same condition from the last approved tip to the checked delivery commit. Compare each gap using the same literal exclusion as the judge diff, checking both ancestry and the paths changed by intervening commits. This admits later lots that modify files touched in an earlier lot while requiring review coverage for every delivery change after the first base. Report the affected lot and missing or stale evidence whenever the gate cannot pass. Resume review when the range and its remaining rounds are verifiable, or leave the plan for review when they are ambiguous.

---

### Step 5 — Finalization of each plan

**Local completion.** For local execution and Step 1 dependency checks, apply the following read-only gate instead of Steps 5a–5d. Reconcile the local records and files as in Step 4. Require a valid v1 plan with at least one identified task, every task either `[x]` with verified Step 4c evidence or `[-]` with recorded authorization and reason, and no outstanding blocker. For each required review verify the active cycle's ordered starts and final `approved` / `PASS` against the same lot IDs, base, candidate, requirements and native report. A lost adoption marker or a gap in review coverage fails the check. Verify the chain of lot boundaries and the latest content of all recorded changes, plan, requirements and evidence. Unrelated files created by other plans do not invalidate a finished dependency.

Report the local plan ID, directory, outcome, task counts, evidence links or command results, lot verdicts and any missing proof or blocker. Keep the files in place. For one plan stop here. For several continue to Step 6 after processing the selection.

**Git execution**

The plan's writer handles this step in both modes. Resolve the real plan from its worktree. For an execution-mode plan with separate checkouts, compare the main-tree source with the snapshot taken in Step 2b and report any divergence. For a finalization-only plan, recheck Step 2a before publishing.

#### 5a. Check readiness and the delivery destination

Only publish when the declared branch is checked out, the valid v1 plan in `HEAD` has at least one identified task, all identified tasks are `[x]` or `[-]`, and Step 4e verifies any required approvals at `HEAD`. The index and working tree must be clean according to `git -C <W> status --porcelain=v1 --untracked-files=all`. If a task or review is pending or blocked, a commit failed, or there are local changes, keep the worktree and report the condition without publishing.

Apply Step 4's **Identify the specification-alignment task** at the delivery commit. For a plan with that task, verify its committed `[x]` result and Step 4c evidence. Its evidence must account for the product and technical specifications, the linked roadmap item and any other affected specifications, including documents already aligned and any absent roadmap link. Verify that every required update is included in the reviewed delivery commit and the PR diff. For a plan with verified historical provenance and no alignment task, require at least one identified task, every identified task resolved and any required reviews verified at the delivery commit. Report the provenance evidence for the exception in the delivery summary. This check is read-only, including during discovery and finalization-only selection.

Resolve the push remote, target repository, PR base and allowed title prefixes from the repository's instructions and any base explicitly selected for this delivery under those rules. If the repository does not specify a base, verify the target remote's default branch on the remote itself; a cached `origin/HEAD` alone does not verify it. For example, on GitHub use `gh repo view <target-repo> --json defaultBranchRef --jq ".defaultBranchRef.name"`. Check that the selected base exists on the target remote and differs from the plan's `branch`. If the default branch cannot be verified or any destination is ambiguous, ask before pushing or opening a PR in sequential mode or return `FINAL_STATUS: NEEDS_REVIEW` in parallel mode. Keep the worktree.

For the discovery check in Step 0, use only read operations and skip any prompt. A verified delivery is an open PR with compliant title and body, the correct repository and base and the completed commit as its head, with the same commit at the published branch. A merged PR for the completed commit into that base also verifies delivery when the head branch has been removed. Apply the Step 5b issue-link check to an open PR. For a historical merged PR, recognize the previous non-closing convention when the recorded PR otherwise verifies delivery. Otherwise leave delivery unverified.

#### 5b. Publish the branch and open or reuse its PR

Take the PR title from the plan's `title` with the prefix required by the repository for this change. In My AIsy Toolkit the prefixes are `release:`, `feature:`, `fix:` and `chore:`, and changes go to the integration branch through a PR. Prepare the body with the completed lots, a commit-pinned link to `<P>/plan.md`, the delivered specification updates or their evidence, and links to any recorded follow-ups for deferred checks or work. Keep these delivery and follow-up references readable after the plan folder is removed. Use ordinary references for issues that this PR leaves open.

When `issue` is non-null, read the canonical `Source Issue:` URL from the committed requirements and verify the issue's repository and number against that URL and the plan's frontmatter. Report missing or mismatched linkage and stop for review. In the PR body, add `Closes #N` for an issue in the target repository or `Closes OWNER/REPO#N` for a verified issue in another GitHub repository. On GitHub, verify that the PR base matches the repository's default branch, including when the base was specified explicitly, because GitHub interprets these keywords only on PRs targeting that branch. For a base or host where closure on merge cannot be verified, report that limitation and stop for review. When there is no canonical issue, omit the closing reference. Inspect the outgoing commits for closing references and stop if any would close an issue outside the verified delivery scope.

1. Check for an existing PR for this exact head repository and branch against the resolved base. For GitHub use `gh pr list --repo <target-repo> --head <branch> --state all --json number,state,headRefName,headRepository,headRepositoryOwner,headRefOid,baseRefName,closingIssuesReferences,title,body,url` and compare the returned repositories and refs. Reuse an open PR with the correct base and a compliant title. If its body needs the delivery details or the canonical closing reference, preserve existing content and update only those details. Stop for review if the existing PR has conflicting closing references. If a PR for the completed commit is already merged into that base, report its URL, keep the worktree and stop without recreating a deleted branch. If the existing PR has a conflicting base or the PR for this commit was closed without merging, report it and keep the worktree for review.
2. Push only the declared feature branch and record its upstream. Verify that `git -C <W> rev-list --count "@{u}..HEAD"` returns `0` and that the remote branch points to the completed commit. Use a push without force.

   ```bash
   git -C <W> push --set-upstream <push-remote> "refs/heads/<branch>:refs/heads/<branch>"
   git -C <W> ls-remote --exit-code <push-remote> "refs/heads/<branch>"
   ```

3. If there is no matching PR, open one with the explicit head and base. Use the already pushed branch as the head.

   ```bash
   gh pr create --repo <target-repo> --head <head> --base <base> --title "<type>: <title>" --body-file <pr-body-file>
   ```

4. For both newly created and reused PRs, verify the URL, repository, head, base, head commit and body. Confirm that GitHub reports the canonical issue in `closingIssuesReferences` when one is expected and that this delivery creates no unexpected closing links. Use the same repository and issue number for all comparisons. Report the PR URL and the issue that will close on merge, when applicable. If push, PR lookup, update, creation or verification fails, stop before the next operation. Report the exact failure and leave the worktree available.

With capture active, after Step 5 verifies a new, reused or already merged PR, send `delivery` once for that `plan` with the verified head `commit` and numeric `pr`. Never claim delivery from a push alone. The orchestrator evaluates all selections after workers finish, including plans that could not start.

#### 5c. Keep the execution worktree for PR review

After verifying publication, preserve the execution directory and its Git worktree registration in both isolated and current-checkout modes. Report the absolute path for review. Once the feature PR is merged, `aisy-clean-feature` handles removal of eligible plan folders and associated worktrees.

#### 5d. Final summary (per plan)

```
## Result: {folder}

- Tasks completed in this session: N
- Tasks already completed previously: N
- Blocked tasks: N (with the reason)
- Remaining pending tasks: N
- PR: {url or the reason it is pending}
- Issue: {canonical issue that closes on merge, or linkage status}
- Worktree: {retained path and reason}
```

If this was the only plan in the run, close with the next-step block described at the end of Step 6. Print it once, after the plan is complete and its PR is verified.

---

### Step 6 — Global summary (if multiple plans were run)

For a local folder, summarize each plan's local outcome, completed, dropped, pending and blocked counts, evidence and review references, and any dependency that prevented execution. Stop here without publication, worktree cleanup or a PR-based next step.

After processing all the selected plans, show a consolidated summary:

```
## Global summary

| Plan | Completed | Blocked | PR |
|------|-----------|---------|----|
| {folder-A} | N/M | N | {url or —} |
| {folder-B} | N/M | N | {url or —} |

Issues closing on merge: {canonical issues by plan, where applicable}
Worktrees retained: {paths and reasons}
```

If any plan remained blocked: `"Review the blocks and run {invoke aisy-implement-feature} again to continue."`

Show the block below exactly once per run after the global summary for multiple plans, or after the Step 5d summary for a single plan. Show it when every selected plan is complete and has a verified PR. If a plan is blocked, failed or still pending, use the continuation line above.

Then close with:

```
✅ Done. Suggested next step:

🧹 After the feature PR is merged, run {invoke aisy-clean-feature} to remove completed plan folders and their eligible execution worktrees.
```

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

---

### Notes for the orchestrator

- **Environment**: keep the Step 0a selection throughout the run. In isolation, leave the main working tree untouched while tasks are in flight. In the current checkout or local folder, run one plan and one task at a time.
- **Working directory**: always give subagents the absolute path selected in Step 2.
- **Do not edit code directly**: you are the orchestrator. Delegate to subagents.
- **One task = one subagent**: do not group tasks.
- **One writer per plan**: the sequential orchestrator or the assigned parallel worker persists the state in `plan.md` after each task. The coordinator only summarizes recorded outcomes.
- **Worktree failures**: report the original diagnostic and stop as described in Steps 0a and 2. Never fall back to another environment.
- **If the subagent_type does not exist**: use `general-purpose` and mention it in the summary.
- **`@human` tasks**: only the user performs these actions. Follow Step 4a-bis for the active mode.
- **Parallel with shared paths**: if the user chooses parallel despite a conflict risk warning, proceed; if there are merge conflicts, report them clearly at the end.
