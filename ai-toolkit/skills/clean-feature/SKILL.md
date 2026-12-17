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

### Step 0 — Classify plans in the integrated revision

Resolve the **Integration branch** and its integration remote before discovery. Use the remote named by repository policy, the branch's verified upstream in the integration repository, or the sole configured remote if it is that repository. If the destination cannot be resolved, stop and explain what is missing.

1. Query the exact remote branch with `git ls-remote --exit-code {remote} "refs/heads/{integration branch}"` and record its full advertised object ID. Fetch the exact branch with `git fetch --no-tags {remote} "refs/heads/{integration branch}"` and immediately resolve `git rev-parse --verify "FETCH_HEAD^{commit}"`. Require that commit to match the advertised object ID. If the branch moved between the two commands, retry this snapshot once. If lookup, fetch or verification still fails, report the reason and stop before deletion. A local checkout or cached remote-tracking ref cannot supply the snapshot.
2. Pin the verified full commit as `{integration_tip}`. Discover the plans with `git ls-tree -r -z --full-tree {integration_tip} -- specs/`, keeping only entries whose exact relative path is `specs/<folder>/plan.md`. Parse the NUL-delimited entries literally. For each folder, read its plan once using the regular-file blob ID from that tree and `git cat-file blob {blob}`. A symlink, other non-regular entry, failed read or uninterpretable text keeps the folder with the concrete reason. Local or feature-branch copies never contribute tasks to this inventory.
3. Classify each readable plan from that single read:
   - **v1:** for `aisy_plan: 1` apply the v1 task and batch grammar from Step 5a of {invoke aisy-plan-feature}, including normalization of `[X]` to `[x]`. A projection counts identified task lines with a `Txx` ID in a valid batch. Checkboxes without an ID, including doubts, are notes. If malformed task syntax, a task outside a batch or a duplicate ID makes the task inventory unreliable, keep the folder as unreadable and record the reason. Save the declared `branch` as written for worktree association.
   - **Legacy v0:** when the plan has no frontmatter, count every checkbox line as a task and normalize `[X]` to `[x]`. Keep the folder if any checkbox state is uninterpretable. Read a declared legacy branch from `Feature Branch:` if available. A missing branch does not disqualify an otherwise complete plan. Never migrate or rewrite a legacy plan here.
   - **Other format:** keep the folder if the version is unsupported or the frontmatter is malformed, missing its version or ambiguous. Report the reason instead of reinterpreting it as v0.
4. Save the folder path, format, declared branch if available, counts by state, and the identified `[-]` entries for possible follow-up. A plan is eligible only when it has at least one identified task and all identified tasks are `[x]` or `[-]`. Keep empty, pending and blocked plans, with their reasons. Report each kept folder and continue with the rest.

This inventory covers every eligible folder as a group. Use the integrated task states for eligibility without reconstructing rounds, resolving delivery diffs or dispatching agents. If there are no eligible folders, report the result and stop without asking for confirmation or opening a PR.

---

### Step 5 — Prepare one cleanup proposal

From the repository that supplied the integration snapshot, read `git worktree list --porcelain -z` and parse the NUL-delimited entries literally. Resolve the main worktree from the first record and record the absolute path and common Git directory of the cleanup checkout. Associate worktrees only by an exact match between the declared plan branch and the registered `branch refs/heads/<branch>`. A missing declaration, a detached checkout or a directory name that happens to match a plan does not establish an association. Keep the main worktree and the checkout used for the cleanup branch. Keep any unrelated, ambiguous, locked, prunable or uninspectable worktree. A worktree shared by plans with different eligibility or decisions is ambiguous and stays in place. These cases do not prevent cleaning an otherwise eligible folder safely.

For each remaining associated worktree, record its canonical absolute path, full checked-out ref, HEAD object ID, and common Git directory. Verify them in the worktree itself against the registry. Read `git --no-optional-locks -C {worktree} status --porcelain=v1 -z --untracked-files=all --ignored=traditional --ignore-submodules=none` and inspect the index, including staged versions and conflicts. Keep a worktree if an active Git operation, a submodule or nested repository with uninspected work, hidden index flags or another unreadable or unverifiable condition prevents a complete inventory. Record the status and the affected paths, including both paths for renames. For a worktree that can be offered for discard, record each affected path's index entries and working file type and content fingerprint, including symlink targets and paths of ignored and untracked files. Resolve paths literally within that worktree without following a symlink outside it. If the inventory reveals only a directory name for ignored or untracked contents, enumerate and fingerprint the actual files before offering discard. An incomplete inventory permits preserving the worktree only.

Immediately before cleanup, present one proposal showing the pinned revision, all eligible folders with task counts and their associated worktree paths, and all kept folders with reasons. Indicate the intended action for each worktree and list the affected files and their staged, unstaged, untracked or ignored states for each dirty worktree. Show the omitted tasks for each eligible folder that has them. The default accepted action is to remove the eligible folders, retire the eligible clean worktrees, keep dirty worktrees and remove plans with omissions directly. Offer a single response with these choices:

- **Reject the whole proposal** and preserve all folders and worktrees.
- **Accept the whole proposal** with the defaults.
- **Accept with explicit exceptions** and identify the folders for which to open a follow-up issue and the exact dirty worktree paths whose displayed changes may be discarded. Accept either exception independently, including opening follow-up issues while preserving all dirty worktrees.

An explicit earlier instruction can supply approval if it covers this verified proposal and the chosen actions. Even then, discard requires the user to specifically authorize the exact worktree and its displayed files after seeing them. Otherwise use this one confirmation and the native question mechanism above. Identify each choice and show how to reply with its identifier or free-form text. Never interpret an unspecified follow-up or discard as authorization. If the options cannot be resolved from the response, preserve what was not clearly approved and report why, without a second question. If the proposal is rejected or the group is not approved, stop before creating issues or removing anything.

---

### Step 6.8 — Apply the accepted decisions

1. **Prepare the removals.** Revalidate the integrated snapshot used by the cleanup checkout, each candidate folder's literal path, and the absence of local work the deletion would affect. Compare the folder's resolved location with the expected feature directory under `specs/`. Preserve a folder when its identity or contents cannot be verified or would discard local changes, and record the reason. A decision to discard changes in an associated execution worktree never applies to the cleanup checkout.
2. **Create or verify the chosen follow-ups before any removals.** Use the verified target repository. Open an issue only for a remaining eligible folder explicitly selected for follow-up. Include the omitted tasks, their available reasons, and the plan path at the pinned revision. For retry, use a stable marker keyed by the plan folder and its omitted task set in the issue body. Check existing issues for that exact marker and verify the repository, marker and task list before reusing one. A failed or ambiguous lookup or creation leaves that folder and its worktree in place, with the reason. Save verified URLs for the publication summary. The accepted direct-removal option needs no issue.
3. **Remove approved folders and retire their associated worktrees.** Remove eligible folders only in the cleanup checkout and only after their preflight and any chosen follow-up have passed. For a folder actually removed or already removed by a verified cleanup retry, re-read the worktree registry and the worktree's branch, HEAD, common Git directory and inventory immediately before removal. Compare these with the proposal, including staged entries and file fingerprints for approved discard. Preserve the worktree if registration, canonical path, branch, HEAD, lock, prunable state, contents or other safety conditions changed, or if verification fails. Run the removal from the main checkout without changing its branch, working files or index. Use `git worktree remove "{absolute worktree path}"` for a verified clean worktree. Use a single `--force` only for a verified dirty worktree with specific approval to discard its unchanged, fully enumerated inventory. A failed ordinary removal does not grant authorization to force it. Never delete the worktree directory manually or delete its branch. Verify removal through the registry and filesystem, then report any failure or unexpected state without escalating. Continue with unrelated folders whose verification is still valid.
4. **Carry results to publication.** Keep the pinned revision, each removed folder, and each kept folder with its reason. Include the associated worktree path, its verified outcome and reason when kept, and any verified follow-up URL. A kept worktree alone does not disqualify an independently safe folder deletion.

---

### Step 7 — Commit and publish

Build the commit message listing the deleted folders. If there are no cleanup changes, skip the commit and publication.

Before committing, make sure that only the cleanup will be published. With a remote, run `git fetch {remote} refs/heads/{integration branch}` and require `git rev-list FETCH_HEAD..HEAD` to print nothing. If the fetch fails or there are other commits, leave the changes uncommitted, report it and stop. Then, according to the repository policy:

- **Pull request**: create a working branch before committing, named as the repository's rules require (for example `chore/clean-specs-{YYYYMMDD}`): `git switch -c {cleanup_branch}`.
- **Direct push** or **local commit**: the current branch must be `{integration branch}`. If it is not, ask the user how to proceed before committing.

Add a `Co-Authored-By` trailer, as the last line after a blank line, only if the current session provides verifiable attribution for this execution (the exact name and email) and the repository's policy permits it. Otherwise omit it. Never guess a model name or email, or copy them from earlier commits.

Stage only what this run changed: the deleted folders that had tracked files. Never run `git add -A` without paths or `git add .`: other untracked or modified files in the repository stay out of the commit. Before committing, `git diff --cached --name-only` must list only files under those paths; if it lists anything else, leave the index as it is, report it and stop.

```powershell
git add -A -- "specs/{folder-A}" "specs/{folder-B}"
git diff --cached --name-only
```

```powershell
git commit -m "$(cat <<'EOF'
chore: clean up completed folders

Deleted folders:
{list of folders, one per line with a dash}
EOF
)"
```

In PowerShell, use a here-string `@'...'@`:

```powershell
git commit -m @'
chore: clean up completed folders

Deleted folders:
- specs/{folder-A}
- specs/{folder-B}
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

Take the title format from the repository's policy, using the prefix it assigns to maintenance changes (for example `chore: clean up completed folders` where `chore:` is defined, as in My AIsy Toolkit). The body lists the deleted folders and the kept folders with their reasons, with links to follow-up work when available. Do not merge the PR. If it cannot be created, report the error with the pushed branch, base, title and body so the user can open it.

If a push fails (for example, due to divergence or branch protection), inform the user with the exact error and stop — do not do `--force`.

---

### Step 8 — Final summary

Report the integration revision used for discovery, the folders removed, the folders kept and the reason for each, and the publication result with its PR URL when available.
