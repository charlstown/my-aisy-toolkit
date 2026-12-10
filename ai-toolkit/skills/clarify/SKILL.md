---
name: aisy-clarify
description: Clarifies any file the user points to (tech spec, product spec, requirements.md or any other document). Locates it, finds its gaps, inconsistencies, open decisions, ambiguities and blockers, interrogates the user to resolve them, and rewrites the file with the answers. Trigger when the user says "clarify", "clarifica", "cierra los gaps", "resuelve los gaps", or invokes /aisy-clarify.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

## Purpose

`clarify` takes a file, finds everything in it that is still open, interrogates the user about it, folds each decision into the right part of the document, and removes the gap section once nothing is left open. Unlike `grill-me` (which asks how deep to go, covers only that many findings, and rewrites the document as a whole), `clarify` works through every open point it finds and edits only what each decision resolves.

## Instructions

Follow these steps in order.

### Step 0 — Locate the file

A target file is mandatory. The user may indicate it by path, file name, folder, or description (e.g. "the tech spec", "the auth requirements").

- **Path to a file** → use it directly.
- **Name, folder, or description** → search with `Glob` (inside the folder, if one was given) and match file and folder names.
  - **Exactly one candidate** → use it and tell the user which file was detected.
  - **Several candidates** → list them and ask which one via `AskUserQuestion`.
- **Nothing indicated** → ask the user which file to clarify and wait. Do not pick one yourself.
- **The file does not exist** (no candidate matches) → say so and stop.

If the user indicates several files, resolve each one this way and build **TARGETS** in the order given. A file that does not exist is reported and left out; stop if none remains.

### Step 1 — Process each target sequentially

> Always sequential, never parallel — this step interrogates a human, so each file's rounds must finish (and the file must be saved) before the next one starts.

For each file in **TARGETS**:

#### 1a. Read the file and find the open points

Read the whole file and collect:

- **Listed gaps**: every unresolved bullet (`- [ ]`, not `- [x]`) under any `##` heading containing "gap", case-insensitively (e.g. `## DEFINITION GAP`), and every `[NEEDS CLARIFICATION: ...]` marker.
- **Unlisted findings** in the content itself: missing information, inconsistencies, decisions not made, ambiguities, and anything that would block someone acting on the document.

Merge duplicates (a marker often corresponds 1:1 to a gap bullet) and order the result by criticality, as **OPEN_POINTS**: blockers and inconsistencies first, then missing information and decisions not made, then ambiguities and minor details.

If there are no open points, tell the user, leave the file unchanged, and move on to the next target.

#### 1b. Build the questions

One question per open point, unless two are so tightly coupled that answering one trivially answers the other (then merge them into a single question and note it covers both). For each question:

- Phrase it directly from the document's wording — do not soften or generalize it. For an inconsistency, quote both sides and ask which one holds.
- Propose 2-4 plausible options grounded in the rest of the document's context. The user can always answer via "Other".
- **Always include an explicit "not sure yet / decide later" option.** If the user picks it, that point stays open — this is the only way a point survives the interrogation unresolved.

#### 1c. Launch the interrogation in rounds

Split the questions into rounds of **at most 4 per `AskUserQuestion` call**, most critical first. Before the first round, tell the user briefly: how many open points the file has and that you're starting.

Wait for each round's answers before launching the next. Accumulate as **ANSWERS** (mapping open point → answer, including "not sure yet" where chosen).

#### 1d. Fold the decisions into the document

For each answered point:

1. Find where it applies in the document — a `[NEEDS CLARIFICATION: ...]` marker, a contradictory or ambiguous statement, a missing detail — and rewrite that part with the decision made, removing the marker.
2. If it doesn't map to an existing line (it was a standalone open question), add the decision to the most fitting section.
3. Do not invent extra detail beyond what the user answered.

Points left as "not sure yet" must remain in the document. Keep an existing gap bullet or marker unchanged. Record a point that wasn't written down yet as a `- [ ]` bullet under the gap heading if there is one, or otherwise as a `[NEEDS CLARIFICATION: ...]` marker next to the affected text.

#### 1e. Update or remove the gap section

- **If every item in the gap section was resolved** → delete the entire gap heading and its bullets from the file.
- **If some items remain open** → keep the heading with only the still-open bullets (remove the resolved ones).

Write the file with `Edit`/`Write`.

#### 1f. Per-file confirmation

If processing multiple targets, print a short line before moving on:

```
✓ {file}: {resolved}/{total} open points closed{" — gap section removed" if it was}
```

### Step 2 — Final summary

When all targets are processed, show:

```
## Clarify summary

| File | Points resolved | Points still open |
|---|---|---|
| {file} | {n}/{total} | {n} |
```

If any file still has open points, remind the user they can run {invoke aisy-clarify} again on that file once they have an answer.

Only when a processed file is a feature's `requirements.md` (`specs/{folder}/requirements.md`), close with:

```
✅ Done. Suggested next step:

📋 {invoke aisy-plan-feature} to break the feature into an ordered plan of tasks.
```

For any other document, end after the summary without suggesting a next skill. If the run stopped before any interrogation finished, show neither the summary nor the next step.

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

## Constraints

- **Never invent answers.** Every resolved point must trace back to an explicit user answer in this session.
- **Only the target files.** Other files may be read for context, but never edited.
- **Sequential only.** Do not dispatch parallel subagents for this skill; the interrogation requires the user's live input file by file.
- **Minimal diffs.** Only touch the gap section and the specific lines where a decision is folded in or an open point is recorded — do not rewrite unrelated parts of the document.
