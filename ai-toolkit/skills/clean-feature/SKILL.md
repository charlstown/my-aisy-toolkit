---
name: aisy-clean-feature
description: Cleans up feature/fix folders whose plan.md is complete. For each folder, it audits and aligns the root specs (product-spec, tech-spec, css-spec, ui-spec, infra-spec, security-spec) with the changes introduced, updates the ones that are out of date, closes the associated GitHub issue (with a comment and a link to the integration branch), marks the linked roadmap row as Done and deletes the folder. It finishes with a cleanup commit published to the repository's integration branch following its policy (pull request or direct push). Trigger when the user says "clean-feature", "cleanup", "limpia las carpetas", "limpia los specs", "alinea los specs", "clean up the folders", "clean up the specs", "align the specs" or invokes /aisy-clean-feature.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Instructions

Follow these steps in order.

---

### Integration branch

Resolve `{integration branch}`, the branch deliveries are merged into, the first time a step needs it, and reuse it for the whole run. Use the first source that applies:

1. **Repository policy**: the branch declared by the repository's instructions (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md` or equivalent).
2. **Remote default branch**, only if the policy declares none, verified against the remote of the integration repository with `git ls-remote --symref {remote} HEAD` or `gh repo view {owner}/{repo} --json defaultBranchRef --jq ".defaultBranchRef.name"`. A cached `origin/HEAD` alone does not verify it.
3. **Ask the user** if neither gives a single answer. Do not act on any branch until they reply, and never assume a name.

---

### Step 0 — Locate folders with a completed plan

Use `Glob` to find all `specs/*/plan.md`. For each one:

1. Read it with `Read`, best effort and read-only. Do not validate or rewrite it: the v1 grammar is defined by the Step 5a contract of {invoke aisy-plan-feature}.
2. Read the frontmatter `aisy_plan`:
   - **Greater than 1**: skip the plan with a warning that its format is newer than this skill understands. Do not modify it.
   - **Absent (legacy v0 plan)**: continue in best-effort mode. A v0 plan has no task IDs to tell tasks from doubts, so every checkbox line counts as a task in the next step. Never migrate or rewrite it here; a v0 plan with pending work is migrated with {invoke aisy-clarify}.
   - **`1`**: continue.
3. Collect the identified tasks: in a v1 plan, the checkbox lines with a `Txx` ID inside a batch (`## ... N · ...`); in a v0 plan, every checkbox line. Normalize `[X]` to `[x]`. In a v1 plan, checkboxes without `Txx` (for example `- [ ] Doubt: ...` under `## Dudas`) are not tasks: ignore them for progress and completeness.
4. Count the identified tasks by state: `[x]` (done), `[-]` (dropped), `[ ]` (pending) and `[blocked]` (blocked).

**"Completed" criterion:** the plan has at least one identified task and every identified task is `[x]` or `[-]`. An empty plan (no identified tasks) is incomplete. A single `[ ]` or `[blocked]` task makes the plan incomplete.

For each incomplete plan, skip it completely: do not run Steps 2-8 for it, and keep its folder, its GitHub issue (do not close it) and its roadmap row state untouched. Report it in one line with the reason (empty, pending, blocked or unsupported version).

If there is no completed plan, inform the user and stop.

---

### Step 1 — Present and confirm with the user

#### If there is exactly 1 completed plan

Report: `"Completed folder found: {path} ({N} tasks completed{, M dropped if applicable})"`. Proceed automatically to Step 2.

#### If there are 2 or more completed plans

Use `AskUserQuestion` (multiSelect: true) to ask which ones they want to process:

```
Which completed folders do you want to clean up?
```

Options: one per folder (format `specs/{name}/ — {N} tasks completed`) + "All".

---

### Step 2 — Gather the delivery evidence for each selected folder

For each selected folder:

1. Read `specs/{folder}/requirements.md` (if it exists). If it has a `## Spec impact` section, save it as `spec_impact_{folder}`: bullets naming root spec sections (``specs/<file>.md#<Section heading>``, optionally marked `(new)`), or `None: <reason>` / `Unknown: <reason>`. It is optional context that guides the audit: older folders do not have it, and it never replaces or narrows the review of the delivery diff.
2. Read `specs/{folder}/plan.md`, and `design.md` and `verification.md` if they exist. List every architectural decision in `design.md` (stack, module boundaries, patterns, contracts, data formats, dependencies and their rationale) as `design_decisions_{folder}`.
3. **Resolve the delivery diff**: the complete set of changes that delivered this feature, implementation files included. A log or diff limited to `specs/{folder}/` is not the delivery diff. Try these sources in order:

   **a. The delivery PR.** It does not need the original branch to exist. Look for candidates by a PR URL recorded in the folder, by head branch (the plan's `branch` or the `Feature Branch:` header of `requirements.md`) and by the commits that touched the folder:
   ```bash
   gh pr list --state all --head "{branch}" --json number,url,title,state,headRefName
   git log --all --format=%H -- "specs/{folder}/"
   gh pr list --state all --search "{commit_sha}" --json number,url,title,state,headRefName
   ```
   A candidate corresponds to this feature only if its diff contains the work described by the plan. Discard PRs closed without merging and PRs that only write or clean up spec documents when the plan required other changes. Never pick a PR because a number in the prose of the folder matches it. If several PRs delivered parts of the feature, audit all of them; if you cannot tell which ones correspond, ask the user. Then read it:
   ```bash
   gh pr view {pr} --json number,url,state,baseRefName,baseRefOid,headRefName,headRefOid,mergeCommit,files
   gh pr diff {pr} --name-only
   gh pr diff {pr}
   ```
   If `gh pr diff` fails (for example, the diff is too large), read the same changes locally with `git diff {baseRefOid}...{headRefOid}`, running `git fetch origin pull/{pr}/head` first if the head commit is missing.

   **b. Verifiable base and head commits**, when there is no PR or `gh` / GitHub is unavailable. Take them from SHAs recorded in the folder, from the merge commit that integrated the feature (base = `{merge}^1`, head = `{merge}`), from `git merge-base {integration branch} {feature branch}` plus the tip of that branch if it still exists, or from the user. Verify them before use:
   ```bash
   git rev-parse --verify "{base}^{commit}"
   git rev-parse --verify "{head}^{commit}"
   git merge-base --is-ancestor {base} {head}
   git diff --name-status {base} {head}
   ```
   All commands must succeed, the diff must be non-empty and it must contain the work described by the plan. Do not guess the range from commit dates, commit messages or the first and last commits that touched `specs/{folder}/`.

   **c. Neither is available.** Ask the user once for the PR or the base and head commits. If they cannot provide evidence that passes the checks above, set `audit_status_{folder}` to `pending`, note what is missing, and skip the rest of this step and Steps 3-7 for this folder: keep the folder, edit no spec on its behalf, leave its roadmap row untouched and do not close its issue. Continue with the other folders.

   Save as `delivery_ref_{folder}` a reproducible reference (PR repository, number, URL, state, `baseRefOid`, `headRefName`, `headRefOid` and merge commit; or the base and head SHAs), and as `delivery_diff_cmd_{folder}` the command that prints the diff.

   **d. Verify batch approvals.** Apply the gate below to the verified delivery before using its context in the root spec audit. If `batch_review_{folder}` is `pending`, set `audit_status_{folder}` to `pending`, report the lot and missing or stale evidence, and continue with the other folders. Keep this folder, its issue and its roadmap row as they are.

4. Read the delivery diff, starting with every changed file outside `specs/`, and extract a **summary of changes**: which files were touched, what new behavior was introduced, what was fixed. Where the diff and the folder documents disagree, the diff is what was delivered. Synthesize it into 3-5 bullets. Save it as `context_{folder}` for the following steps. If the diff cannot be read in full, set `audit_status_{folder}` to `pending` and treat the folder as in 3c.
5. **Resolve the linked roadmap row** and save it as `roadmap_row_{folder}`. This only reads `specs/roadmap.md`; Step 6.7 is the only step that marks the row. The roadmap contract lives in the `roadmap` skill (`## Roadmap model`, `## Item identity` and `### Consumer model`).
   - If `requirements.md` has a `Roadmap Item:` header, look for the row with exactly that ID.
   - If it does not (older folders), look for the row whose `Issue` cell has exactly the canonical URL of `Source Issue:`.
   - Exactly one matching row is the linked row. Otherwise set `null` and record why: no `specs/roadmap.md`, row not found (including an ID listed only in `Closed phases`), or ambiguous (several rows match, or the ID and the `Source Issue:` URL point to different rows; report their IDs).
   - In a roadmap in the older format (columns `# | Feature | Depends on | Status | Notes`), link only by the ID in `Roadmap Item:`.
   - Never match a row by title, slug or numbers mentioned in the text.
6. **Resolve the associated issue** from these two sources only, in this order, and save its full URL as `issue_url_{folder}` and its number as `issue_num_{folder}`:
   - The URL in the `Source Issue:` header of `requirements.md`.
   - If that header is missing, the GitHub issue URL in the `Issue` cell of `roadmap_row_{folder}`.

   If neither provides it, both are `null`. Any other issue number or link in `requirements.md`, `plan.md`, commits or PRs is context and never identifies the issue. The `issue` field of the plan frontmatter is a copy of `Source Issue:`: if they disagree, or the `Issue` cell of the linked row differs from `Source Issue:`, the requirements prevail; report the discrepancy.

#### Batch review gate at the delivery revision

1. **Detect adoption in the verified delivery.** For `P = specs/{folder}`, inspect `plan.md` and `progress.md` in each verified delivery head and check that history for adoption of the selected plan. Use the exact PR `headRefOid`. If its object is missing, fetch `pull/{pr}/head` from the verified PR repository and compare the fetched commit with `headRefOid`. Use `git ls-tree {head} -- {P}/plan.md {P}/progress.md` to distinguish an absent path in a verified tree from a failed Git inspection. A failed inspection leaves the gate `pending`. If the selected local plan is unmarked and the verified delivery and its history show neither the exact preamble line `Batch review: required` nor a batch record for this plan, set `batch_review_{folder}` to `legacy` and use the existing cleanup rules. A marked local plan or evidence of adoption requires the checks below.
2. **Read the marked plan and progress at one verified feature tip.** Use the verified PR head whose `headRefName` matches the declared branch. Without a PR, use the feature tip established by the commit evidence in Step 2, source b. If that delivery diff comes from a merge commit, use the feature parent only when the evidence identifies it uniquely. Require the versions and modes of paths changed by the delivery merge, including deletions, to match the feature parent, excluding only the review record. When multiple PRs delivered the feature, use a verified feature tip that contains all audited delivery heads in its history. At that tip, read `git show {review_tip}:{P}/plan.md` and `git show {review_tip}:{P}/progress.md`. Require the plan's v1 `id` and declared `branch` to match the selected feature wherever known and its verified feature ref, require the committed plan itself to be complete under Step 0, and require the exact line `Batch review: required` in its preamble. Missing objects, an ambiguous tip, a missing marker after adoption or an unreadable review record leave the gate `pending`. Worktree files can provide audit context but cannot supply an approval.
3. **Check the active record for every nonempty lot.** Use the read-only approval contract in Step 4e of `aisy-implement-feature`. Require `Plan: {id}` in the progress header and exactly one `### Lote N` under `## Lotes` for each lot with identified tasks, even if they are all `[-]`. Match `Tareas` to the ordered `Txx` list. Require a positive `Ciclo`, `Estado: approved` and a final `Resultado: PASS` in one or two consecutive rounds of that cycle. A pending round, blocker or missing or duplicate record cannot pass. Read the feature's Git history to verify that this winning round was committed first as `in_progress` and then as `PASS` for the same lot, IDs, `Base`, `Punta` and `Requisitos`. Validate those full object IDs, require `Base` to be an ancestor of `Punta` and `Punta` an ancestor of `review_tip`, and verify that the ordered task IDs and resolved states at `Punta` match the reviewed lot. Resolve the candidate plan's declared requirements path at `Punta` and compare its blob ID with `Requisitos`.
4. **Verify diff coverage.** Reproduce each `Base` to `Punta` diff with `git diff --no-ext-diff --binary --full-index {base} {tip} -- . ":(top,literal,exclude){P}/progress.md"`. Verify the first base against the adoption or task-result history described in Step 4e of `aisy-implement-feature`. Walk the lots in plan order. Verify ancestry and that every intervening commit from an approved tip to the next base and from the last approved tip to `review_tip` changes only the literal progress path. Compare those intervals to the delivery ranges from Step 2. For each PR, use the merge base of the recorded base and head that defines its three-dot diff. For a merge-based fallback, check the feature-parent range from the verified common base in addition to the merge content check above. If the delivery range starts before the first reviewed base, inspect that prefix, allowing only the initial plan-folder preparation established by the import or adoption history. Implementation changes must be inside an approved interval. Later approved lots can change the same files again. Confirm every audited delivery is covered, then store `batch_review_{folder} = verified` with `review_tip` and the verified lot and round references. If any object, history, diff or identity check fails, set `pending` with its cause.

---

### Step 3 — Audit the alignment of the root specs

Audit each folder that has a delivery diff and a `verified` or `legacy` batch review outcome. Decide which rows below apply from that diff, using `plan.md`, `requirements.md` and `spec_impact_{folder}` as context. Always audit a root spec named in `spec_impact_{folder}` (even if it is not in the table), and `specs/tech-spec.md` when `design_decisions_{folder}` is not empty. A spec missing from `Spec impact` is still audited if the diff affects it.

`specs/roadmap.md` is not part of this audit or of the Step 4 updates, even if `spec_impact_{folder}` names it: its only change is the `Status` cell edit of Step 6.7.

Read the following root specs with `Read`:

| File | Audit when… |
|---------|-----------------|
| `specs/product-spec.md` | The plan added user-visible functionality (feat) |
| `specs/tech-spec.md` | The plan changed the stack, technical patterns, dependencies or architecture |
| `specs/css-spec.md` | The plan modified styles, UI components or visual tokens |
| `specs/ui-spec.md` | The plan added or changed screens, interactions or flows |
| `specs/infra-spec.md` | The plan touched vercel.json, env vars, build scripts or integrations |
| `specs/security-spec.md` | The plan modified auth, validations, proxies or permissions |

For `spec` ∈ `product-spec`, `tech-spec` only, track `spec_status_{spec}_{folder}` with these assignment rules: if the row above does not apply to this plan, or the spec file does not exist on disk (see the "Optional specs" note), set it to `not_applicable`; if the subagent responds "ALIGNED — no changes needed", set it to `aligned`; if the subagent finds one or more misalignments, set it to `pending` (resolved in Step 4). This tracking is scoped to `product-spec.md`/`tech-spec.md` only (FR-002); the other 4 specs (`css-spec`, `ui-spec`, `infra-spec`, `security-spec`) keep today's behavior with no status variable.

For each relevant spec, launch a `general-purpose` subagent with the following prompt:

```
You are a technical documentation reviewer. Your goal is to identify which sections of the spec are misaligned with the actual changes introduced by an already-completed plan.

## Spec to review
Path: {spec_path}
Full content:
---
{spec content}
---

## Changes introduced by the completed plan
Folder: specs/{folder}/
Summary of changes:
{context_{folder}}

Delivery diff ({delivery_ref_{folder}}), the primary evidence of what changed. Read it with:
{delivery_diff_cmd_{folder}}
Files changed outside specs/:
{list of files}

{if spec_impact_{folder} exists:}
Spec impact declared in the requirements (a starting point, check it against the diff):
{spec_impact_{folder}}

{if reviewing tech-spec.md and design_decisions_{folder} is not empty:}
Architectural decisions from design.md, which will be deleted after this review:
{design_decisions_{folder}}
Report as a misalignment every decision that applies to the delivered code and is not recorded in this spec, with the text to add (include its rationale; do not link to design.md). For each decision you consider not applicable (superseded or not implemented), say why.

Content of plan.md:
---
{content of plan.md}
---

{if requirements.md exists:}
Content of requirements.md:
---
{content of requirements.md}
---

## Your task
Identify ONLY the sections or lines of the spec that are misaligned with the actual changes. For each misalignment found, indicate:

1. **Affected section**: name of the section or exact line
2. **What it currently says**: literal excerpt
3. **What it should say**: proposed updated text
4. **Why**: in one line

If the spec is fully aligned with the changes, respond: "ALIGNED — no changes needed."

Do not propose cosmetic changes or improvements unrelated to the analyzed plan.
Be conservative: only flag as misaligned what contradicts or ignores what the plan implemented.
```

Collect the results. If the subagent responds "ALIGNED", mark it and move on to the next one. A review that errors, could not read the diff or returns no verdict is incomplete (see Step 4.5).

---

### Step 4 — Update misaligned specs

For each spec where the subagent detected misalignments, launch an available general-purpose subagent that can read and edit files with the prompt below. If the session cannot launch one, apply the same instructions yourself; the confirmation criteria after the prompt apply to your own result.

```
Update the spec {spec_path} to align it with the changes introduced by the completed plan.

## Changes to apply
{numbered list of misalignments detected in Step 3, with current text and proposal}

## Rules
- Use `Read` to read the file before editing it.
- Use `Edit` to make each change surgically — never rewrite entire sections unless strictly necessary.
- Update the `Updated` field in the spec's metadata block (format `YYYY-MM-DD`, today's date: {today}).
- Do not add or remove sections that are not in the list of changes.
- If the change is adding an item to a list, do it with a minimal Edit.
- At the end, confirm which lines you edited.
```

For the two specs (`product-spec`, `tech-spec`) whose `spec_status_{spec}_{folder}` was `pending`, resolve it now: if the subagent confirms all listed changes were applied, with the edited lines enumerated and no reported errors, set it to `updated`; if the subagent reports it could not apply a change, hits an error, or its final response does not confirm the edits, set it to `failed`. This resolution feeds Step 6.5's gate (FR-004, FR-005) and does not apply to the other optional specs.

---

### Step 4.5 — Record the audit result

For each folder that entered Step 3, first check the design decisions: re-read `specs/tech-spec.md` and confirm that every applicable entry of `design_decisions_{folder}` is recorded there. `design.md` must not be deleted before this check passes. Preserve the `pending` status and reason set in Step 2 for deferred folders.

Then set `audit_status_{folder}`:

- `approved`: every relevant review in Step 3 completed against the delivery diff, and every applicable design decision is confirmed in `specs/tech-spec.md` (or there is none).
- `failed`: a review in Step 3 is incomplete, or an applicable design decision could not be confirmed in `specs/tech-spec.md` (including when that file does not exist; suggest {invoke aisy-tech-spec}).
- `pending`: no verifiable delivery diff or required batch approval (set in Step 2).

Only `approved` folders continue to Steps 5-7. Keep every other folder and do not close its issue.

---

### Step 5 — Confirm before deleting

If any folder is eligible, first resolve the **Integration branch** and the publication route that Step 7 will follow, from the repository's instructions:

- **Pull request**: the policy requires pull requests or forbids direct pushes to `{integration branch}`, or the branch is protected.
- **Direct push**: otherwise. A repository with no remote only gets a local commit.

Before deleting the folders, show the user the summary of what was done:

```
## Summary before deleting

### Delivery audit
- specs/{folder-A}/ — approved — {PR #N (URL), base {sha}, head {sha} | base {sha}, head {sha}}
- specs/{folder-C}/ — {pending | failed}, folder kept — {missing evidence or unconfirmed decision}

### Updated specs
- specs/product-spec.md — {N changes}
- specs/tech-spec.md — ALIGNED
- ...

### Folders eligible for cleanup
- specs/{folder-A}/  ({N tasks completed)
- specs/{folder-B}/  ({N tasks completed})

### Publication
{pull request into {integration branch} titled "{title}" | direct push to {integration branch} | local commit on {integration branch}}
```

List under "Folders eligible for cleanup" only folders whose audit is `approved`. If there is none, show the summary and stop without asking.

Use `AskUserQuestion` to ask for confirmation:

```
Shall I record the deliveries, close the associated issues where applicable, remove the eligible folders, make the commit and publish it as shown above?
```

Options:
- **Yes, proceed** — Close the applicable issues and record the deliveries before deleting the folders, committing and publishing
- **Don't delete yet** — Close without deleting (the specs are already updated)

If the user chooses not to delete, report that the specs are updated and stop.

---

### Step 6 — Check which deliveries need a roadmap update

Only work on confirmed folders with an `approved` audit and a `verified` or `legacy` batch review outcome. After confirmation, verify that the delivery references still identify the same commits. If the review tip or audited delivery changed or cannot be reverified, mark the folder `deferred` and report the changed or missing evidence before closing any issue, marking the row or deleting the folder. Re-read `specs/roadmap.md` before closing issues. Record a roadmap outcome for each folder:

- `update_required`: the uniquely linked row has a writable `Status` cell and is eligible for recording a delivery.
- `not_required`: there is no linked row, or the linked row is already `Done` or `Dropped`. Record the reason and preserve the row as written.
- `deferred`: the association is ambiguous, a previously linked row can no longer be verified, or a linked row cannot be updated. Record the reason, preserve the folder and row, and skip its issue closure and deletion. Continue with the other folders.

---

### Step 6.5 — Close issues on GitHub

For each confirmed folder that was not deferred, record `issue_outcome_{folder}` for Step 6.7: `none` (no associated issue), `closed_now`, `already_closed` or `not_closed` (with the reason: alignment pending, state unreadable or close failed).

For each of those folders where `issue_url_{folder}` is not `null`:

0. **Alignment gate**: check `spec_status_product-spec_{folder}` and `spec_status_tech-spec_{folder}` for this folder. The issue may close only if **both** are in `{not_applicable, aligned, updated}`. If **either** is `failed`, skip steps 1-3 entirely for this folder, and instead append an entry to the `pending_alignment_folders` list (initialized empty once, before the per-folder loop) with the folder path, `issue_num_{folder}`, and the name(s) of the failed spec(s) (`product-spec.md` and/or `tech-spec.md`). Evaluate this gate independently for each folder. Its `not_closed` outcome defers a required roadmap update in Step 6.7, so that folder stays available for retry. If no status was assigned for a spec, treat it as `not_applicable`.

If the gate above passed for this folder, continue:

1. Check whether the issue is open:
   ```bash
   gh issue view {issue_url} --json state --jq '.state'
   ```
   If it returns `CLOSED`, set `already_closed` and skip steps 2 and 3. This avoids repeating a link or close comment during a retry. If the command fails, set `not_closed`, report the error and skip it.

2. If it is open, build the link to the integration branch on the integration repository: `{repo_url}/tree/{integration branch}`, taking `{repo_url}` from `gh repo view {owner}/{repo} --json url --jq ".url"`. If it cannot be obtained, name the branch without a link.

3. Close the issue with a comment that includes the summary of what was implemented:
   ```bash
   gh issue close {issue_url} --comment "$(cat <<'EOF'
   ✅ Implemented and closed.

   {context_{folder} — the 3-5 bullets of the summary of changes}

   Specs reviewed: `specs/{folder}/`
   Integration branch: [{integration branch}]({repo_url}/tree/{integration branch})
   Delivery:
   {delivery_ref_{folder}}
   EOF
   )"
   ```
   Set `closed_now` only if the command succeeds and the check of step 1 now returns `CLOSED`; otherwise set `not_closed`.

If the alignment gate blocked a folder, set `not_closed`. If any issue fails to close, report the error but continue with the rest.

---

### Step 6.7 — Record the delivery in the roadmap

Run this after Step 6.5, only for folders with an `update_required` roadmap outcome from Step 6. Each failure in this step sets the outcome to `deferred` with its cause. Keep the folder and its delivery evidence for a retry, and continue with other folders.

**1. Check that the row can be marked**, according to `issue_outcome_{folder}`:

- `closed_now`: yes.
- `not_closed`: defer the roadmap update and folder removal. Leave the row untouched.
- `already_closed` or `none`: verify that the delivery is in `{integration branch}` (see **Integration branch**). First resolve a verified `{integration_tip}`:
  - For a remote integration branch, use the remote named by repository policy, the branch's verified upstream, or the sole configured remote if it is the integration repository. Fetch the exact branch with `git fetch {remote} refs/heads/{integration branch}` and resolve `git rev-parse --verify "FETCH_HEAD^{commit}"` immediately. A failed fetch or an unresolved remote leaves integration unverified. Do not substitute a local branch or a stale remote-tracking ref.
  - If the repo has no remotes and local integration is supported, or repository policy explicitly identifies a local integration branch, resolve its exact local ref with `git rev-parse --verify "refs/heads/{integration branch}^{commit}"`. Use that commit only if the ref exists and the repository's rules permit local integration.

  Then check `delivery_ref_{folder}` using that tip:

  - With a PR, `gh pr view {pr} --json state,mergedAt,baseRefName,mergeCommit` must show `MERGED`. Verify that it merged directly into the intended integration branch on the integration repository, or that `git merge-base --is-ancestor {merge_commit} {integration_tip}` succeeds. Every delivery PR must pass.
  - With base and head commits, require `git merge-base --is-ancestor {head} {integration_tip}` to succeed.

  If the check fails or cannot be run, leave the row untouched and report that integration is not verified.

**2. Edit and verify only the `Status` cell.** Re-read `specs/roadmap.md` and check that the same row still resolves uniquely and remains writable. If it is already `Done` or `Dropped`, record `not_required` and preserve its status and date. Otherwise replace the eligible cell with `✅ Done YYYY-MM-DD` (today's date), using one minimal `Edit` per row and leaving every other cell, row, phase header and the `Updated` field unchanged. The same applies to a roadmap in the older format. Re-read the file and verify the saved `Done` cell before setting the outcome to `recorded`. If the link cannot be reverified or the change cannot be saved and confirmed, defer deletion with the reason.

---

### Step 6.8 — Remove folders whose delivery is recorded

Only remove confirmed folders with an `approved` audit and an outcome of `recorded` or `not_required`. For a linked row, re-read it before removing its folder and verify that it still resolves uniquely as `Done` or `Dropped`. Keep the folder and report what to retry if this check fails or its required roadmap update is deferred.

Before removing an eligible folder, verify that its resolved path is the selected feature directory under the repository's `specs/`. Keep a temporary copy of its audit inputs (`plan.md`, `requirements.md`, `design.md`, `verification.md` and `progress.md` when present) until removal is confirmed. If the copy cannot be made, keep the folder and report the failure. Run in **PowerShell**:

```powershell
Remove-Item -Recurse -Force -LiteralPath "specs/{folder}" -ErrorAction Stop
```

Confirm that the directory itself no longer exists, then discard the temporary copy. If removal fails or is partial, record the failure, preserve the `Done` row, and restore only the missing audit inputs without overwriting existing files so the folder can be retried. If restoration fails, keep the temporary copy and report its path. On a retry, do not repeat a successful issue close or rewrite a `Done` row.

---

### Step 6.9 — Offer to close the phase

Ask once, after recording deliveries and attempting to remove eligible folders. Ask only if a row marked in this run belongs to the phase whose `**Status**` is `🟢 Active` and that phase has no row left in `Planned` or `Specified`. This includes Phase 0 even though its heading uses `🧪`. A removal failure does not undo a verified `Done` write or suppress the question. If the phase closes, a retry treats an ID found only in `Closed phases` as having no linked row under Step 2. Carry on with removal after the usual audit and confirmation, preserving the history and skipping closure of an issue that is already closed. A retry without a newly marked row does not ask about closing the phase again. Do not ask for a roadmap in the older format. Use `AskUserQuestion`:

```
{Phase name} has no pending deliveries. Do you want to close it?
```

Options:
- **Close the phase** — Condense it into Closed phases
- **Keep it open** — Leave the phase active

If the user chooses to close it, run {invoke aisy-roadmap} in update mode with the user-selected `Close the active phase` action and the selected phase number. The roadmap skill skips action selection and presents its proposed file change for confirmation before writing. Then return here and continue with Step 7 without showing its next-step suggestion.

---

### Step 7 — Commit and publish

Build the commit message listing the deleted folders and the modified specs (including `specs/roadmap.md` if Step 6.7 edited it, even if a subsequent removal failed). If there are no cleanup changes, skip the commit and publication.

Before committing, make sure that only the cleanup will be published. With a remote, run `git fetch {remote} refs/heads/{integration branch}` and require `git rev-list FETCH_HEAD..HEAD` to print nothing. If the fetch fails or there are other commits, leave the changes uncommitted, report it and stop. Then, according to the route confirmed in Step 5:

- **Pull request**: create a working branch before committing, named as the repository's rules require (for example `chore/clean-specs-{YYYYMMDD}`): `git switch -c {cleanup_branch}`.
- **Direct push** or **local commit**: the current branch must be `{integration branch}`. If it is not, ask the user how to proceed before committing.

Add a `Co-Authored-By` trailer, as the last line after a blank line, only if the current session provides verifiable attribution for this execution (the exact name and email) and the repository's policy permits it. Otherwise omit it. Never guess a model name or email, or copy them from earlier commits.

Stage only what this run changed: the deleted folders that had tracked files, the specs edited in Step 4, and `specs/roadmap.md` if Step 6.7 or 6.9 edited it. Never run `git add -A` without paths or `git add .`: other untracked or modified files in the repository stay out of the commit. Before committing, `git diff --cached --name-only` must list only files under those paths; if it lists anything else, leave the index as it is, report it and stop.

```powershell
git add -A -- "specs/{folder-A}" "specs/{folder-B}" "specs/tech-spec.md"
git diff --cached --name-only
```

```powershell
git commit -m "$(cat <<'EOF'
chore: clean up completed folders and update specs

Deleted folders:
{list of folders, one per line with a dash}

Updated specs:
{list of modified specs, one per line with a dash; omit if none}
EOF
)"
```

In PowerShell, use a here-string `@'...'@`:

```powershell
git commit -m @'
chore: clean up completed folders and update specs

Deleted folders:
- specs/{folder-A}
- specs/{folder-B}

Updated specs:
- specs/tech-spec.md
- specs/infra-spec.md
'@
```

Then publish. A local commit needs nothing else.

**Direct push:**

```powershell
git push {remote} "HEAD:refs/heads/{integration branch}"
```

**Pull request:** push the working branch and open the PR against the integration branch:

```powershell
git push --set-upstream {remote} {cleanup_branch}
gh pr create --repo {owner}/{repo} --base "{integration branch}" --head {cleanup_branch} --title "{title}" --body-file {pr_body_file}
```

Take the title format from the repository's policy, using the prefix it assigns to maintenance changes (for example `chore: clean up completed folders and update specs` where `chore:` is defined, as in My AIsy Toolkit). The body lists the deleted folders and updated specs and cites each associated issue as `Refs #N` (full URL if it belongs to another repository), without closing keywords. Do not merge the PR. If it cannot be created, report the error with the pushed branch, base, title and body so the user can open it.

If a push fails (for example, due to divergence or branch protection), inform the user with the exact error and stop — do not do `--force`.

---

### Step 8 — Final summary

```
## Cleanup completed

Folders deleted: {N}
{list}

Folders kept for retry: {N}
{one line per folder with the deferred roadmap or removal reason, and recovery copy path if needed}

Delivery audit:
{one line per selected folder: "specs/{folder}/ — {approved | pending | failed} — {delivery_ref_{folder}, or what is missing}"}

Specs updated: {N} / {total audited}
{list with number of changes per spec}

Issues closed: {N}
{list: "#NNN — title"}

Specs pending alignment: {N}
{one line per entry: "specs/{folder}/ — issue #{issue_num} kept open — pending: {comma-separated failed spec names}"}

Roadmap:
{one line per selected folder: "specs/{folder}/ — {row ID} → ✅ Done YYYY-MM-DD" or "specs/{folder}/ — not marked — {audit not approved | no roadmap | no linked row | ambiguous row (IDs) | issue not closed | integration not verified | roadmap write not confirmed | row already Done or Dropped}"}
Phase: {closed: name | kept open by choice | no closing question}

Commit: {short hash} — {message}
Publication: {✅ {integration branch} updated | PR {url} into {integration branch}, awaiting merge | local commit only | pending — reason}
```

The "Specs pending alignment" section is populated from the `pending_alignment_folders` list built in Step 6.5; omit the section entirely when that list is empty. The "Issues closed" count must exclude any folder listed in "Specs pending alignment".

If the user chose not to delete in Step 5: omit the folders section and the commit.

After the summary, close with:

```
✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} {updated spec paths} to close gaps and sharpen the definition.
B) 🎯 {invoke aisy-specify-feature} to start the next feature.
```

Replace `{updated spec paths}` with the specs actually updated in this run. If none was updated, show only the B line, without its letter and without "pick one".

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

---

### Notes

- **Only delete what is fully resolved**: a plan with any `[ ]` or `[blocked]` task, or with no identified tasks, is never cleaned up (Step 0). A folder whose delivery audit is not `approved` is never deleted (Step 4.5).
- **Do not modify specs for changes that do not come from the plan**: the audit is surgical, not a general refactor.
- **Today's date**: get the current date with `Get-Date -Format "yyyy-MM-dd"` before starting.
- **Optional specs**: if any of the specs listed in Step 3 does not exist on disk, skip it silently.
- **One subagent per spec**: do not try to audit multiple specs in the same subagent.
- **Issue not found**: if there is no `issue_url` for a folder, silently skip the closing step for that folder. Its roadmap row can still be marked through the integration check of Step 6.7.
- **Roadmap edits**: this skill only changes the `Status` cell of the linked row (Step 6.7). Closing a phase belongs to the `roadmap` skill.
- **Alignment gate scope**: the Step 6.5 gate only blocks issue closing on an explicit `failed` status for `product-spec.md`/`tech-spec.md`. When issue closure is needed to record a linked row as delivered, this also defers that folder's deletion in Step 6.8.
