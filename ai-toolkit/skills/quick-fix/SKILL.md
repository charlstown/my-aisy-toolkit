---
name: aisy-quick-fix
description: Delivers a small, reproducible bug fix from a description or existing issue. Checks whether the fix is localized and verifiable, works on a branch, captures reproduction and verification evidence, and follows the repository's delivery policy. Trigger with /aisy-quick-fix in Claude Code or $aisy-quick-fix in Codex CLI.
---

## Codex question fallback

When running in Codex, use the native question tool when available. Otherwise, ask in conversation. Present exactly one pending question at a time. When offering choices, index them and explicitly invite the user to answer with an index or their own words. Wait for the answer before taking any step that depends on it. If a necessary decision is still open, record it and continue only with independent work.

## Language

Use the language of the user's most recent message throughout the interaction. Render skill suggestions for the active runtime, such as `/aisy-specify-feature` in Claude Code or `$aisy-specify-feature` in Codex CLI. If the runtime is unknown, give the skill name and its `SKILL.md` path.

## Optional local observability

On invocation in a trusted Windows Git worktree, use `git rev-parse --path-format=absolute --git-common-dir` to locate the installed `<git-common-dir>/aisy/observability/Observe.ps1`. Require `"enabled": true` in adjacent `config.local.json`. The writer checks runtime and worktree exclusions. Never enable capture, request access for it or write logs directly. If unavailable, denied, failing or missing an ID, silently continue without capture.

Check the first six lines of the installed writer for `-Signal` or `-Invocation` support (it uses `$args`, invisible to `Get-Command`). Skip capture if the installed writer lacks both switches. In Codex with `-Signal`, send each signal in order as a separate PowerShell command in its originating worktree. Use this exact single line with compact ASCII JSON and absolute paths using `/`. No variables, wrappers or other commands.

```powershell
'<json>' | powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '<writer>' -Runtime codex -Signal
```

Replace both placeholders. Skip capture if the writer path contains a single quote. Use the start receipt's `AISY2` JSON `invocation_id`. PostToolUse persists metadata asynchronously. If the receipt is missing, silently continue without capture. For Claude Code or an older Codex writer, require `-Invocation` and send each UTF-8 JSON object via stdin to `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<writer>" -Runtime claude -Invocation` (use `-Runtime codex` for older Codex writers). Exclude conversation, secrets, arguments and tool I/O.

- On entry send `{"event":"start","skill":"aisy-quick-fix","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- Verify this run's localized fix against the original reproduction, required checks, final diff and authorized delivery under repository policy. A scope transfer alone cannot establish a fix.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

## 1. Identify and reproduce the bug

1. Take a description or an existing issue reference from the invocation or conversation. Resolve an issue number against the target repository and verify the host and repository of a supplied URL. Use the issue text as context for the bug. If the issue is inaccessible, continue from the user's description when it is sufficient to reproduce the bug. Otherwise, ask for the missing information.
2. Read the host repository's instructions for its integration branch, working branches, worktrees, issues, pull requests, verification, and closure. An issue is required only when the repository's policy requires one. Use the supplied issue when appropriate. If the policy requires an issue and none is available, resolve that requirement before delivery and obtain authorization before creating one.
3. Use a focused test or a safe local reproduction with representative input. Record the command and exit status or the actions and observed result, along with the expected behavior and any relevant environment details. A report alone is insufficient. If the bug cannot be reproduced, report what was tried and the missing evidence, and leave the fix open.

## 2. Establish the scope and work on a branch

Use this route only when the bug is reproducible and the proposed correction is localized and verifiable. The fix must leave architecture, public contracts, data, and permissions unchanged. Check this at the start, as the investigation identifies the cause, and before delivery. Use the affected behavior and its dependencies to judge scope.

Before editing the fix, identify the integration branch from repository policy. Verify the default remote branch if the policy leaves it unspecified. Ask if the target is still ambiguous. Use a working branch that follows the host's naming and base rules. Use a worktree when the repository requires one or it is needed to isolate the work. Preserve pre-existing changes and limit the fix and any commit to the files that belong to this correction.

Apply the smallest correction that addresses the reproduced failure. Use the existing test or reproduction when it can verify the fix, and run any checks required by the repository. Record the command, outcome, and exit status or the observed behavior for a manual check. Report failures or unavailable checks accurately and keep the fix pending when its behavior remains unverifiable.

### Transfer when the scope grows

If the correction requires broader work or changes to architecture, public contracts, data, or permissions, stop the quick delivery flow. Preserve the branch, diff, and evidence. Give the user the current branch and affected files, what was reproduced and tried, and the finding that requires broader work. Pass that context to the complete feature workflow starting with `aisy-specify-feature`. Run the dependent work only after the user authorizes the broader scope.

An eligible fix takes this route directly. Skip `aisy-specify-feature`, `aisy-clarify`, and `aisy-plan-feature` and deliver without creating `requirements.md` or `plan.md` as prerequisites.

## 3. Deliver and handle the issue

1. Inspect the final diff and recheck eligibility. Include the branch, reproduction evidence, verification and outcome, and any unverified checks in the delivery summary or pull request. Cite the associated issue when available.
2. Follow the host policy for commits, PRs, and integration. In My AIsy Toolkit, use a PR with a `fix:` title for changes going to `main`. Apply all required review and integration checks. Publish or integrate only within the authorization for this fix.
3. Keep the associated issue open while the change awaits integration. Use a non-closing reference such as `Refs #123` to avoid an automatic closure during delivery. Verify integration into the required branch before handling the issue's closure according to the host policy and the user's authorization. If integration or closure is unconfirmed, report the issue as still pending and provide the available link.
