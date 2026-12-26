---
name: aisy-constitution
description: Bootstraps a project's foundational specs in one motion — runs `product-spec` first to establish the what/why, then `tech-spec` once it's finished (tech-spec's own Phase 0 already reads the freshly written specs/product-spec.md), then `roadmap` once tech-spec is finished (roadmap's own Phase 0 reads both specs/product-spec.md and specs/tech-spec.md on its own). Trigger when the user says "constitution", "constitución", "funda el proyecto", "bootstrap specs", "crea la constitución del proyecto", or invokes /aisy-constitution.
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

- On entry send `{"event":"start","skill":"aisy-constitution","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- Include this run's ID as `parent_id` in each child's start when available. Re-read all specs due under Step 0 and verify each was written in this run and passed its own checks. Nothing due means no delivery.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

## Purpose

A project's "constitution" is its pair of root specs: `specs/product-spec.md` (the what and the why) and `specs/tech-spec.md` (the how). This skill is a thin orchestrator — it does not interview the user itself. It simply runs `product-spec` to completion, then `tech-spec` to completion, then `roadmap` to completion, in that fixed order, because `tech-spec`'s own Phase 0 reads `specs/product-spec.md` to condition its technical questions, and `roadmap`'s own Phase 0 reads both `specs/product-spec.md` and `specs/tech-spec.md` on its own to condition its phased plan. Running them out of order (or in parallel) defeats that.

## Instructions

### Step 0 — Check what already exists

Use `Glob` to check for `specs/product-spec.md`, `specs/tech-spec.md`, and `specs/roadmap.md`.

| product-spec.md | tech-spec.md | roadmap.md | Action |
|---|---|---|---|
| Missing | Missing | Missing | Go straight to Step 1 (run all three, no question needed) |
| Exists | Missing | Missing | Ask (see below) — likely just needs Step 2 |
| Missing | Exists | Missing | Ask (see below) — unusual; likely tech-spec is stale or hand-written |
| Missing | Missing | Exists | Ask (see below) — unusual; likely roadmap is stale or hand-written |
| Exists | Exists | Missing | Ask (see below) — likely just needs Step 3 |
| Exists | Missing | Exists | Ask (see below) — unusual; likely tech-spec is missing or stale while roadmap exists |
| Missing | Exists | Exists | Ask (see below) — unusual; likely product-spec is missing or stale while the others exist |
| Exists | Exists | Exists | Ask (see below) — likely a re-run |

If **any file already exists**, use `AskUserQuestion`:

- Question: "product-spec.md, tech-spec.md and/or roadmap.md already exist. What do you want to do?"
- Options:
  - `Regenerate all` — description: "Re-run product-spec, tech-spec, and roadmap in order, updating all three files. An existing roadmap is updated in `roadmap`'s update mode, keeping its history, not recreated from scratch"
  - `Only run what's missing` — description: "Skip any of product-spec, tech-spec, or roadmap that already exists and only generate the missing one(s)"
  - `Cancel` — description: "Don't touch the existing specs"

If the user cancels, stop here.

If **only what's missing** was chosen and all three files already exist, tell the user there is nothing to bootstrap and stop — point them to {invoke aisy-product-spec}, {invoke aisy-tech-spec}, or {invoke aisy-roadmap} directly if they want to update an existing one. For a feature in progress, its delivery plan includes a final task to align the affected specifications.

When **only what's missing** is chosen and at least one file is missing, run only the Steps whose corresponding file is absent, in strict order (Step 1 → product-spec, Step 2 → tech-spec, Step 3 → roadmap), skipping any Step whose file already exists. For example, if only `specs/roadmap.md` is missing, skip straight to Step 3 without re-running Steps 1 or 2.

### Step 1 — Run `product-spec`

Unless Step 0 determined `specs/product-spec.md` already exists and should be kept as-is, run the `product-spec` skill now, in full — its own interview, its own file write. Wait for it to completely finish and confirm `specs/product-spec.md` was written before moving on.

### Step 2 — Run `tech-spec`

Run the `tech-spec` skill now, in full. Its Phase 0 will read the `specs/product-spec.md` written (or already present) from Step 1 on its own — do not pass it manually, and do not summarize product-spec's content into the tech-spec prompt yourself. Wait for it to completely finish and confirm `specs/tech-spec.md` was written.

### Step 3 — Run `roadmap`

Unless Step 0 determined `specs/roadmap.md` already exists and should be kept as-is (`Only run what's missing`), run the `roadmap` skill now, in full:

- If `specs/roadmap.md` does not exist, run it in creation mode — its own interview (its 3 questions), its own file write.
- If `specs/roadmap.md` already exists (the user chose `Regenerate all`), explicitly request `roadmap`'s update mode (`## Update mode` in its skill). Never recreate the file from scratch and do not run the creation-mode interview; the lifecycle question and the file edit belong to `roadmap`'s update mode, which keeps the history and IDs.

Do not present any `AskUserQuestion` of your own (`constitution`'s) before or after invoking `roadmap` — the entire interview belongs to `roadmap`. Its Phase 0 will read the `specs/product-spec.md` and `specs/tech-spec.md` written (or already present) from Steps 1-2 on its own — do not pass them manually, and do not summarize their content into the roadmap prompt yourself. Wait for it to completely finish and confirm `specs/roadmap.md` was written before moving on.

`roadmap`'s own Phase 4 ends with its own closing block and its own suggested next step. Do not show that block here — suppress it. `constitution`'s Step 4 below prints the single closing block for the entire run, and showing both would duplicate it.

If the `roadmap` skill fails, is cancelled, or otherwise does not end up writing `specs/roadmap.md`, stop here: inform the user of the failure and do not continue to the summary.

### Step 4 — Summary

Show this block only when every Step that was due to run (per Step 0's decision) ran and each corresponding file — including `specs/roadmap.md` from Step 3 — was confirmed written. If the run ended any other way (the user picked `Cancel` in Step 0, Step 0 ended with nothing to bootstrap, or Step 3 failed), show nothing: no block, no next step line.

Then close with:

```
✓ specs/product-spec.md
✓ specs/tech-spec.md
✓ specs/roadmap.md

✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} specs/product-spec.md specs/tech-spec.md specs/roadmap.md to close gaps and sharpen the definition.
B) 🎯 {invoke aisy-specify-feature} to turn what you want to build next into a feature spec.
```

In option A, list only the files this run wrote.

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

## Constraints

- **Strictly sequential.** Never run `product-spec`, `tech-spec`, and `roadmap` in parallel — `tech-spec` depends on reading the finished `product-spec.md`, and `roadmap` depends on reading both finished `product-spec.md` and `tech-spec.md`.
- **No interview of its own.** All questions come from within `product-spec`, `tech-spec`, and `roadmap`; this skill only decides whether to run them and in what order.
- **Do not skip Step 0's check.** Silently overwriting an existing product-spec.md, tech-spec.md, or roadmap.md without asking risks discarding decisions already recorded in them.
- **Never recreate an existing roadmap.** If `specs/roadmap.md` exists, `roadmap` runs only in update mode (on `Regenerate all`) or not at all (on `Only run what's missing`).
- **Stop on Step 3 failure.** If `roadmap` fails to write `specs/roadmap.md`, stop with an error, do not show the Step 4 summary, and do not retry `roadmap` automatically.
