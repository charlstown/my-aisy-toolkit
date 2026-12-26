---
name: aisy-roadmap
description: "Generates or updates a project's roadmap from the ProductSpec and the TechSpec. Organizes the work into phases with at most one active phase, a Phase 0 of PoCs only when the TechSpec defines them, and a condensed history of closed phases. On an existing roadmap it runs in update mode: open the next phase, close the active one or replan, keeping item IDs and closed phases. Generates specs/roadmap.md following the RMAP template (Metadata · Phase 0 PoCs · Phases · Closed phases)."
when_to_use: "When the user says 'roadmap', 'genera roadmap', 'create roadmap', 'planifica el roadmap', 'abre la siguiente fase', 'cierra la fase', or invokes /aisy-roadmap. Also when another skill (such as constitution) asks to update an existing roadmap."
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

The exception is the roadmap's structural vocabulary: section headers, table column names, metadata keys and status tokens (`Goal`, `Gate`, `⏳ Planned`, `📝 Specified`, `✅ Done`, `🚫 Dropped`, `🟢 Active`, `Closed phases`) are always written in English exactly as defined in `## Roadmap model`. Only the free text (names, goals, gate conditions, feature titles) follows the user's language.

## Optional local observability

On invocation in a trusted Windows Git worktree, use `git rev-parse --path-format=absolute --git-common-dir` to locate the installed `<git-common-dir>/aisy/observability/Observe.ps1`. Require `"enabled": true` in adjacent `config.local.json`. The writer checks runtime and worktree exclusions. Never enable capture, request access for it or write logs directly. If unavailable, denied, failing or missing an ID, silently continue without capture.

Check the first six lines of the installed writer for `-Signal` or `-Invocation` support (it uses `$args`, invisible to `Get-Command`). Skip capture if the installed writer lacks both switches. In Codex with `-Signal`, send each signal in order as a separate PowerShell command in its originating worktree. Use this exact single line with compact ASCII JSON and absolute paths using `/`. No variables, wrappers or other commands.

```powershell
'<json>' | powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '<writer>' -Runtime codex -Signal
```

Replace both placeholders. Skip capture if the writer path contains a single quote. Use the start receipt's `AISY2` JSON `invocation_id`. PostToolUse persists metadata asynchronously. If the receipt is missing, silently continue without capture. For Claude Code or an older Codex writer, require `-Invocation` and send each UTF-8 JSON object via stdin to `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<writer>" -Runtime claude -Invocation` (use `-Runtime codex` for older Codex writers). Exclude conversation, secrets, arguments and tool I/O.

- On entry send `{"event":"start","skill":"aisy-roadmap","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- Re-read `specs/roadmap.md` written in this run against the confirmed creation or update. Check phase statuses, stable item IDs, gates and preserved history.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

---

## Purpose

Translate the what (ProductSpec) and the how (TechSpec) into an ordered execution plan organized in phases: what gets built, in what order, and with what closing criteria. The result is a single `specs/roadmap.md` file where each open phase shows its goal, its items and its gate, and each closed phase is kept as a one-line historical entry.

The roadmap does NOT repeat the ProductSpec's vision or the TechSpec's stack. It focuses exclusively on the **execution order**, the **item status** and the **acceptance criteria**. It has two modes:

- **Creation mode**: there is no `specs/roadmap.md`. Build it from the specs (Phases 0 to 4).
- **Update mode**: `specs/roadmap.md` already exists. Keep its history and IDs and apply one lifecycle action: open the next phase, close the active one or replan (see `## Update mode`). Other skills can invoke this mode explicitly.

---

## Roadmap model

This section is the shared contract of the roadmap file. Skills that read or edit `specs/roadmap.md` rely on it.

### Statuses

| Token | Meaning |
|---|---|
| `⏳ Planned` | The item or phase is defined but not started. |
| `📝 Specified` | The item has a feature spec (`requirements.md`) linked through `Roadmap Item:`. |
| `✅ Done YYYY-MM-DD` | The item was delivered on that date. |
| `🚫 Dropped` | The item was retired. Its ID stays reserved. |
| `🟢 Active` | Phase status only: the phase in progress. |

Interpret a status by its word, regardless of the emoji. Write the date in `Done` as `YYYY-MM-DD`.

### Rules

- At most one phase is `🟢 Active`. Every other open phase is `⏳ Planned`. Use the `**Status**` line to tell them apart. Phase 0 keeps its `🧪` heading in either state.
- Phase 0 contains only PoCs explicitly defined in the TechSpec. Ordinary features use phases numbered 1 or higher.
- Only active and planned phases have an item table, a `Goal` and a `Gate` list. Closed phases appear only in `🗄️ Closed phases`.
- The `Feature` cell has at most 12 words and is written once. Do not repeat it elsewhere in the roadmap.
- Without an external tracker (or without GitHub), the `Issue` cell is `—`.
- Item IDs follow the rules in `## Item identity`.

---

## Execution protocol

### Phase 0 — Reading the existing context

Read the following files in **parallel** (skip the ones that don't exist):

- `specs/product-spec.md` — vision, deliverables, design principles, and out of scope
- `specs/tech-spec.md` — stack, architecture, ADRs and, if they exist, PoCs with their hypotheses and success criteria
- `specs/roadmap.md` — if it exists, run in update mode (see `## Update mode`) instead of creation mode
- `README.md` — project name, description, and current status

Build a mental map of:

- **PoCs detected in TechSpec**: is there a PoCs section with explicit hypotheses and success criteria? If yes → the roadmap includes `## 🧪 Phase 0 — PoCs`. If no → only feature phases.
- **Features or deliverables**: listed in the ProductSpec (interfaces, operations, modules) and in the TechSpec (modules, schema, integrations).
- **Obvious dependencies**: which feature cannot start without another, which PoC blocks which feature.
- **Natural gates**: closing criteria mentioned in both specs (scoring thresholds, test coverage, machines solved, etc.).

Do not share this analysis with the user. Use it to generate concrete options in the questions.

If `specs/roadmap.md` exists, skip Phase 1 and go to `## Update mode`. Otherwise continue in creation mode.

---

### Phase 1 — Brief interview (creation mode)

Show the user this table in markdown text:

```
The roadmap is generated through 3 key questions:

| Question | Category         | What it determines                                    |
|----------|------------------|-------------------------------------------------------|
| 1        | Phases and structure | Number of phases/tiers of features and how they group |
| 2        | Tracking           | Issue system and whether there are already open issues |
| 3        | Gates and closing  | Acceptance criterion of each phase and of the milestone |
```

Then launch the 3 questions in a **strictly sequential** way (one at a time):

---

#### Question 1 — Phases and structure

Use `AskUserQuestion`:

```
AskUserQuestion:
  question: "How do you want to organize the features into phases?"
  header: "Phases"
  options:
    - label: By increasing complexity (Tier 0 → Tier 1 → Tier 2)
      description: Each tier adds tools or capabilities on top of the previous one. The advancement criterion is to pass the previous tier.
    - label: By product milestone (Alpha · Beta · GA)
      description: Each phase delivers something usable externally. The advancement criterion is validation with real users.
    - label: A single feature phase
      description: The project is small enough not to need sub-phases. All features go into a single prioritized list.
```

---

#### Question 2 — Tracking

Use `AskUserQuestion`:

```
AskUserQuestion:
  question: "What tracking system do you use for the project's issues?"
  header: "Tracking"
  options:
    - label: GitHub Issues
      description: Items will link to GitHub issues in the Issue column. The Tracking metadata records it.
    - label: Linear
      description: Items will link to Linear tickets in the Issue column. The Tracking metadata records it.
    - label: No external tracking
      description: There is no linked issue system. The Issue column uses —.
```

---

#### Question 3 — Gates

Use `AskUserQuestion`:

```
AskUserQuestion:
  question: "What is the closing criterion of a phase to advance to the next one?"
  header: "Gates"
  options:
    - label: Reproducible E2E test on the main use case
      description: The phase closes when there is an automated end-to-end test covering the happy path.
    - label: Manual smoke against the real environment
      description: The phase closes when a human runs the complete flow in staging/production without errors.
    - label: Business criterion (scoring, metrics, users)
      description: The phase closes when a concrete threshold is reached: minimum score, success rate, active users, etc.
```

---

### Phase 2 — Summary before writing

Show a table summary of the decisions collected:

```
## Session summary

| Area              | Decision                              | Status     |
|-------------------|---------------------------------------|------------|
| Feature phases    | <chosen structure>                    | ✅ Defined |
| Tracking          | <issue system>                        | ✅ Defined |
| Phase gate        | <closing criterion>                   | ✅ Defined |
| Detected PoCs     | <n PoCs / no PoCs>                    | ✅ Defined |
```

Then use `AskUserQuestion` to confirm the writing:

```
AskUserQuestion:
  question: "Shall I proceed to write specs/roadmap.md with this structure?"
  header: "Writing"
  options:
    - label: Yes, generate now
      description: I generate the complete roadmap with the RMAP template and all the decisions made.
    - label: I want to adjust an answer
      description: Before writing, I go back to a specific question to change the decision.
    - label: Skeleton only
      description: I generate only the structure with empty sections and TBD. I will fill it in manually.
```

---

### Phase 3 — Writing `specs/roadmap.md`

Generate the file following **exactly this order of sections**: Metadata, Phase 0 (only with explicit PoCs), the open phases in order, and `🗄️ Closed phases` (omit it while no phase has closed). Mark any undetermined field with `—` or *TBD*.

The template does NOT include `Notes`, `Tracking`, `Vision`, `Overview`, a global dependency graph, `Gates` or `Out of Roadmap` sections. Out of scope and future work stay in the ProductSpec and the TechSpec.

In creation mode, mark the first phase `🟢 Active` and every other phase `⏳ Planned`. Every new item starts as `⏳ Planned`.

---

#### Metadata callout

```
> [!abstract] Metadata
> | | |
> |---|---|
> | **Owner** | <owner from ProductSpec or context> |
> | **Created** | <today YYYY-MM-DD> |
> | **Updated** | <today YYYY-MM-DD> |
> | **Parent specs** | [[product-spec]] · [[tech-spec]] |
> | **Tracking** | <GitHub Issues · Linear · —> |
```

`Tracking` records the issue system chosen in Question 2 (`—` when there is none). Update `Updated` on every write; never change `Created` or `Owner` in update mode.

---

#### `## 🧪 Phase 0 — PoCs` *(only if the TechSpec explicitly defines PoCs)*

Do not invent PoCs. Add this section only when the TechSpec has a PoCs section with hypotheses. Use the same layout as other phases, with `P0.n` IDs and a `Feature` cell that links to the PoC's section in `tech-spec.md`. The hypothesis, setup, success criteria and decisions live in the TechSpec; do not copy them here.

```
**Status** — 🟢 Active *(or ⏳ Planned)*

**Goal** — One sentence: which decisions the PoCs unblock.

| ID | Feature | Depends on | Status | Issue |
|---|---|---|---|---|
| P0.1 | [PoC name](tech-spec.md#section-anchor) | — | ⏳ Planned | — |
| P0.2 | [PoC name](tech-spec.md#section-anchor) | — | ⏳ Planned | [#N](url) |

**Gate**

- Verifiable condition 1
- Verifiable condition 2
```

Phase 0 counts as a phase for the active-phase limit and, once closed, is condensed into `🗄️ Closed phases` like any other.

---

#### `## 🟢 Phase N — Name` *(one section per open feature phase)*

Use `🟢` in the header of the active phase and `⏳` in the header of planned phases. Each open phase has this layout:

```
**Status** — 🟢 Active *(or ⏳ Planned)*

**Goal** — One sentence: what the phase delivers on top of the previous one.

| ID | Feature | Depends on | Status | Issue |
|---|---|---|---|---|
| F1.1 | Short feature title | — | ⏳ Planned | [#N](url) |
| F1.2 | Short feature title | F1.1 | ⏳ Planned | — |

**Gate**

- Verifiable condition 1
- Verifiable condition 2
```

Rules for populating the table:
- Item IDs (features and PoCs) match `^[FP]\d+\.\d+$`, such as `F2.3` or `P0.1`. A new feature takes `F` plus the number of the phase it is created in and the next unused sequence number; a PoC takes `P0` plus the next unused sequence number. See `## Item identity` below.
- **Feature**: at most 12 words, written once. Put no description, notes or rationale in the cell.
- **Depends on**: reference the ID of another feature or PoC that must be closed before starting, or `—`. If the phase is the first (or only) one and there are PoCs, mark dependencies to the relevant PoCs.
- **Status**: one of the tokens in `## Roadmap model`.
- **Issue**: `[#N](url)` when an issue exists, `—` otherwise (always `—` without GitHub or another tracker).
- Features come from the TechSpec's modules, the ProductSpec's interfaces, and the deliverables of both docs. Do not invent features that are not in the specs.

The `Gate` is a list of conditions that must hold at the same time to close the phase. Each one is verifiable without ambiguity: a test passes, a metric is reached, an artifact exists.

A phase that is not yet defined is written as `## ⏳ Phase N+1 — *TBD*` with `**Status** — ⏳ Planned`, an empty table and a `*TBD*` Goal and Gate.

---

#### `## 🗄️ Closed phases`

One row per closed phase, in phase order. Closed phases keep no item table, Goal or Gate list.

```
| Phase | Name | Items | Closed | Gate |
|---|---|---|---|---|
| 1 | Phase name | F1.1–F1.6 | YYYY-MM-DD | Met |
```

- **Items**: the IDs the phase contained, as a range or a list. Items delivered after the phase closed stay in this cell with their original IDs, flagged as delivered later (for example `F1.7 (after close)`). Dropped items keep their ID listed so it stays reserved.
- **Closed**: the date the phase was closed.
- **Gate**: `Met`, or a short note when the phase was closed with the gate waived or partly met.

---

### Phase 4 — Next step

Show this block only when the run finished successfully, meaning `specs/roadmap.md` was actually written and the Phase 2 confirmation (or, in update mode, the update confirmation) was accepted. If the run ended any other way (the confirmation was rejected or there was nothing to plan), show nothing: no block, no next step line.

Then close with:

```
✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} specs/roadmap.md to close gaps and sharpen the definition.
B) 🎯 {invoke aisy-specify-feature} to turn what you want to build next into a feature spec.
```

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

---

## Update mode

Use this mode when `specs/roadmap.md` already exists. A caller can request it explicitly (for example `constitution` when the user chooses `Regenerate all` and a roadmap exists); in that case, do not recreate the file from scratch and do not ask for the creation-mode interview. Creation mode is used only when the file does not exist.

Update mode keeps everything it does not touch byte for byte: the metadata (except `Updated`), closed phases, existing IDs, issue links and statuses of rows outside the chosen action.

### Steps

1. **Read the roadmap.** Identify the active phase (if any), the planned phases, the Phase 0 section, the `Closed phases` table, and every ID ever used (open rows, closed-phase `Items` cells and dropped rows).
2. **Resolve the lifecycle action.** If the caller passes an action the user already chose, use it when it still applies to the roadmap just read. For a close request that identifies the active phase, verify it is still the same phase. If the action no longer applies, report what changed and leave the file untouched. Otherwise skip the action question and continue to Step 3. Step 4 still confirms the proposed file change before writing. If the caller did not pass a user-selected action, use `AskUserQuestion`, one question:

   ```
   AskUserQuestion:
     question: "The roadmap already exists. What do you want to do?"
     header: "Roadmap"
     options:
       - label: Open the next phase
         description: Promote the first planned phase to active (only if no phase is active, or after closing the current one).
       - label: Close the active phase
         description: Condense the active phase into Closed phases.
       - label: Replan
         description: Add, move, drop or reorder items and phases without closing anything.
   ```

   Offer only the options that apply. If there is no active phase, `Close the active phase` is not offered. If the active phase still has unfinished items, mention it in the option description.
3. **Apply the chosen action** as described below.
4. **Show the proposed change** as a short table or diff summary (rows added, moved, dropped, status changes, phase changes) and confirm with the user before writing. If the user rejects it, write nothing.
5. **Write** `specs/roadmap.md`, set `Updated` to today and keep the section order of the template. Then show the Phase 4 next step.

### Open the next phase

- If a phase is `🟢 Active`, ask whether to close it first. Never leave two active phases.
- Promote the first `⏳ Planned` phase (lowest phase number) to `🟢 Active`: change its `**Status**` line and, for phases other than Phase 0, its header emoji. Rows keep their statuses.
- If there is no planned phase, create `## 🟢 Phase N+1 — *TBD*` or, when the user gives a name, a defined phase, using the next phase number. Fill its Goal, Gate and rows from the specs or from open issues the user chooses (see Adding work).

### Close the active phase

- Check the rows. Offer to resolve unfinished rows (`⏳ Planned` or `📝 Specified`) by moving them to another planned phase, creating `Phase N+1 — *TBD*` for them, or marking them `🚫 Dropped`. Never delete a row silently.
- Replace the whole phase section with a row in `🗄️ Closed phases` (create the section if it is the first closed phase): phase number, name, the IDs of its items, today's date and the gate result (`Met` or a short note).
- Keep every ID the phase contained in the `Items` cell, including dropped ones, so it stays reserved.
- Do not activate another phase unless the user also chooses to open the next one. A roadmap with no active phase is valid.
- Ensure that a planned phase remains to be promoted: if none exists, offer to create `## ⏳ Phase N+1 — *TBD*`.

### Replan

- Allowed edits: add rows, move a row to another open phase, mark a row `🚫 Dropped`, edit `Depends on`, `Goal` or `Gate` text, rename a phase, add or remove a planned phase, reorder rows.
- Never edit closed phases except to append a later delivery in their `Items` cell when the user says an item of that phase was delivered afterwards.
- Never move a row into a closed phase or change a `✅ Done` row except by user request.
- Keep a dropped row in its phase table with `🚫 Dropped` while the phase is open; when the phase closes, its ID moves to the `Items` cell.

### Adding work

In any action the user may add rows. Take new items from the ProductSpec and the TechSpec (do not invent features), or from open issues the user selects. For issues, ask which ones when GitHub is available (list them with `gh issue list` and let the user choose); if GitHub is not available, offer only the specs. A new row gets:

- a new ID (see `## Item identity`),
- a `Feature` cell of at most 12 words, derived from the issue title or spec,
- `⏳ Planned`, and the issue link in `Issue` (`—` when there is none).

Use a `P0.n` ID in Phase 0 only for a PoC explicitly defined in the TechSpec. When Phase 0 is active, add ordinary work to the first planned ordinary phase by number. If none exists, create the next ordinary phase as `⏳ Planned`. Keep Phase 0 as the sole active phase. The new ordinary row gets an `F` ID for its target phase. Apply the same Phase 0 boundary when moving rows during replanning.

Do not add a row for an issue or feature that already has one (same issue URL in the `Issue` column or same title). Point to the existing row instead.

### Consumer model

Skills that write to the roadmap after this one rely on these rules:

- `specify-feature` adds ordinary work to an ordinary phase or changes an existing row, including a PoC, from `⏳ Planned` to `📝 Specified`. If Phase 0 is active, the target for new work stays planned under the rule in Adding work. When adding a row with no active phase, it promotes the first planned phase or creates an active ordinary phase when none exists. It warns when the active phase exceeds 15 rows.
- The final specification-alignment task during `implement-feature` updates the linked row's `Status` cell to `✅ Done YYYY-MM-DD` on the feature branch when the delivered work completes that item. Leave an existing `Done` or `Dropped` status and date intact. The status integrates with the feature PR. Use this skill's separate `Close the active phase` action to close a phase.
- Both consumers resolve the row by its stable ID (`Roadmap Item:`). For a historical feature without that header, use an exact and unique match to its canonical issue URL when available. Skip ambiguous matches and record why. Decisions never use title similarity.

---

## Item identity

Item IDs are stable references that features link to through `Roadmap Item:`. In creation mode assign IDs as described in the table rules. When extending an existing `specs/roadmap.md` (update mode):

- Copy every existing ID unchanged. Never renumber items, even if rows are reordered or the phase numbers change.
- An item that moves to another phase keeps its ID. The phase number inside the ID records where it was created, not where it sits now.
- A retired item (removed, merged or dropped) keeps its ID reserved. Never assign it to a different item, and when choosing a new sequence number, skip every ID that is or was ever used, including retired ones. Record retired IDs as `🚫 Dropped` rows while their phase is open and in the `Items` cell of `🗄️ Closed phases` after it closes.
- References to an item elsewhere in the roadmap (`Depends on`, `Items`) use its ID.

## Constraints

- **Do not invent features.** All features come from the TechSpec's modules, the ProductSpec's interfaces, the deliverables of both, or open issues chosen by the user. If a module or interface has no associated feature, create only the module's bootstrapping feature.
- **Do not invent PoCs.** Only include Phase 0 if the TechSpec explicitly has a PoCs section with hypotheses.
- **At most one `🟢 Active` phase** at any time.
- **Mermaid is not part of the template.** The roadmap has no diagrams.
- **Output is a single file** `specs/roadmap.md`. No subdirectories or additional files.
- **The roadmap does not repeat the ProductSpec or the TechSpec.** If a field is not in the specs, mark it as *TBD* and note which spec should complete it.
- **Free text in the same language** as the user and the specs read; structural headers and tokens stay in English.
- **No invented estimates.** Do not add time estimates.
- **Obsidian conventions:** no H1, hierarchy from H2. Wikilinks `[[product-spec]]`, `[[tech-spec]]`. Outside the required headers and tokens, do not use em dashes; use commas or semicolons. Pending items in italics: *TBD*.
