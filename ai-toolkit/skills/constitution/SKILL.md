---
name: aisy-constitution
description: Bootstraps a project's foundational specs in one motion — runs `product-spec` first to establish the what/why, then `tech-spec` once it's finished (tech-spec's own Phase 0 already reads the freshly written specs/product-spec.md), then `roadmap` once tech-spec is finished (roadmap's own Phase 0 reads both specs/product-spec.md and specs/tech-spec.md on its own). Trigger when the user says "constitution", "constitución", "funda el proyecto", "bootstrap specs", "crea la constitución del proyecto", or invokes /aisy-constitution.
---

## Codex question fallback

In Codex, use the native question tool available in the current mode (`ask_user_question`, `request_user_input` or an equivalent, including asynchronous tools). Only if unavailable or known to have failed before presenting the question, ask conversationally with an explicit index for each option and end the reply. In either channel, explicitly invite the person to choose an option (by index in chat) or reply in their own words.

Keep exactly one question pending even where the instructions below group questions. Use one channel only. Never preview or repeat a pending question in a progress update. An asynchronous acknowledgement leaves it pending. Wait for and process the person's answer before any further question or dependent action. Accept free text. If the person is unsure, record the gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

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

In each step that runs, tell the skill it is part of `aisy-constitution`. Keep its interview and write checks, but suppress its next-step suggestions and question. Wait for confirmation of each required write. If a step fails or is cancelled, stop without the Step 4 closing.

### Step 1 — Run `product-spec`

Unless Step 0 determined `specs/product-spec.md` already exists and should be kept as-is, run the `product-spec` skill now, in full — its own interview, its own file write. Wait for it to completely finish and confirm `specs/product-spec.md` was written before moving on.

### Step 2 — Run `tech-spec`

Run the `tech-spec` skill now, in full. Its Phase 0 will read the `specs/product-spec.md` written (or already present) from Step 1 on its own — do not pass it manually, and do not summarize product-spec's content into the tech-spec prompt yourself. Wait for it to completely finish and confirm `specs/tech-spec.md` was written.

### Step 3 — Run `roadmap`

Unless Step 0 determined `specs/roadmap.md` already exists and should be kept as-is (`Only run what's missing`), run the `roadmap` skill now, in full:

- If `specs/roadmap.md` does not exist, run it in creation mode — its own interview (its 3 questions), its own file write.
- If `specs/roadmap.md` already exists (the user chose `Regenerate all`), explicitly request `roadmap`'s update mode (`## Update mode` in its skill). Never recreate the file from scratch and do not run the creation-mode interview; the lifecycle question and the file edit belong to `roadmap`'s update mode, which keeps the history and IDs.

Leave the entire roadmap interview to `roadmap`. Its Phase 0 reads both specs directly. Do not pass them manually or summarize their content. In both creation and update modes, wait for the confirmed write and suppress the Phase 4 closing. Only Step 4 below offers a continuation.

If the `roadmap` skill fails, is cancelled, or otherwise does not end up writing `specs/roadmap.md`, stop here: inform the user of the failure and do not continue to the summary.

### Step 4 — Summary

Once every step required by Step 0 has finished and each required write is confirmed, report the three paths below. Distinguish files written in this run from files kept unchanged. Skip this entire step after cancellation, failure, a suppressed closing or a run with nothing to bootstrap.

```
✓ specs/product-spec.md
✓ specs/tech-spec.md
✓ specs/roadmap.md
```

If neither option applies, stop. If only one applies, suggest it and stop without asking or starting it. If both apply, ask “How would you like to continue?” once in the person's language. Use a single choice with `AskUserQuestion` in Claude Code or the Codex question flow above. Present the options only in that question, using the invocation format in `## Language`.

- ❓ {invoke aisy-clarify} to clarify only the files written this run. List and pass their actual paths in step order.
- 🎯 {invoke aisy-specify-feature} to specify the next feature using normal discovery with the completed specs and roadmap.

Wait for one explicit choice. If unclear, keep the choice pending without starting anything. On cancellation or a request to finish, stop and preserve the result. Start only the chosen skill with the indicated context and follow its own checks, questions and authorization rules.

## Constraints

- **Strictly sequential.** Never run `product-spec`, `tech-spec`, and `roadmap` in parallel — `tech-spec` depends on reading the finished `product-spec.md`, and `roadmap` depends on reading both finished `product-spec.md` and `tech-spec.md`.
- **No interview of its own.** Only ask about existing files in Step 0 and how to continue in Step 4. Each child skill conducts its own interview.
- **Do not skip Step 0's check.** Silently overwriting an existing product-spec.md, tech-spec.md, or roadmap.md without asking risks discarding decisions already recorded in them.
- **Never recreate an existing roadmap.** If `specs/roadmap.md` exists, `roadmap` runs only in update mode (on `Regenerate all`) or not at all (on `Only run what's missing`).
- **Stop on Step 3 failure.** If `roadmap` fails to write `specs/roadmap.md`, stop with an error, do not show the Step 4 summary, and do not retry `roadmap` automatically.
