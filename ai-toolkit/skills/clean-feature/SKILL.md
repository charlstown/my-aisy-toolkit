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

### Step 5 — Confirm before deleting

Present the inventory once, with the verified integration revision, the eligible folders and task counts, and the folders kept with the reason for each. The decision applies to all eligible folders as a group. If confirmation is needed, ask once before deleting. If the user rejects the proposal, preserve the folders and stop.

---

### Step 6.8 — Remove eligible folders

Use the eligible folders from Step 0 and the decision in Step 5. Before removing a folder, verify that its resolved path is the expected feature directory under `specs/`. Preserve local work and skip a folder whose path or content cannot be removed safely. Record each removal or the reason for keeping it for the final summary.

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
