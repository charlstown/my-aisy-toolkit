---
name: aisy-specify-feature
description: Detects features from a file, a URL, a repo's roadmap.md together with its open GitHub issues, or a vague prompt, lets the user pick which ones to develop, and scaffolds a dated specs/ folder with a stable ID and a requirements.md per feature. It records unresolved gaps. Trigger when the user says "specify-feature", "especifica", "define los requirements", or invokes /aisy-specify-feature.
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

- On entry send `{"event":"start","skill":"aisy-specify-feature","skill_file":"<absolute path of this loaded SKILL.md>"}`. Omit `skill_file` if uncertain. Keep the `<id>` from stdout (32 hex digits) across questions and retries. Start each invocation separately, including nested calls and explicit continuations after stopping, even within one turn.
- End once from the original worktree. Only after verifying full delivery send `{"event":"end","invocation_id":"<id>","outcome":"completed","evidence":"verified"}`. Prior output, turn end and successful model, tool or agent calls alone are insufficient.
- Otherwise use `partial` with `verified` for a verified subset, `blocked` with `stop` for an impediment or `intervention` for required human action, `abandoned` with `cancelled` only on explicit cancellation, or `unknown` without `evidence` if unresolved. Leave interrupted starts open.

If available directly from the runtime, include `session_id` and `execution_id` (Codex turn ID or Claude prompt ID) on `start` and each related activity. Add `parent_id` on a nested start only for a verified calling invocation. Never infer ownership from a shared turn, timing or name.

Send `{"event":"activity","invocation_id":"<id>","activity":"<category>"}` with the indicated fields per activity. For each direct call use `tool` with `tool_call_id` or `agent` with `agent_id`. Require native IDs tied to this invocation. Skip capture calls and leave uncertain links unattributed. The orchestrator sends these signals, including `plan` for activities specific to a known feature ID.

Use a distinct positive integer `decision` per question in this invocation. Reuse it for `clarification` when asking, `intervention` if work must wait, `decision` for a confirmed choice and `resume` when work actually resumes after the answer. Send no question or answer text.

## Purpose

Turn one or several already-existing feature descriptions (a file, a URL, a roadmap, GitHub issues, or a raw prompt) into `requirements.md` specs. This skill never interrogates the user to resolve ambiguity: it writes down what it has and evidences everything unclear in a `DEFINITION GAP` section for the user to resolve later.

## Instructions

Follow these steps in order.

### Step 1 — Detect the input source

Determine where the feature(s) come from, in this priority order:

**1a. Explicit input** — the user passed an argument to `/aisy-specify-feature` or referenced one in their message: a file path, a URL, or free text.

Classify it:

| Input looks like | Treat as |
|---|---|
| Path to an existing file (verify with `Glob`/`Read`) | **File.** If it structurally holds several features (a roadmap-style document with multiple phase/feature tables, or a list that clearly enumerates distinct features) → **multi-feature**. Otherwise → **single feature**. |
| URL matching `github.com/{owner}/{repo}/issues/{n}` | **Single GitHub issue.** Fetch with `gh issue view {n} --json number,title,body,labels` (fallback: `WebFetch` the URL if `gh` fails). Keep the `{owner}`, `{repo}` and `{n}` captured from the URL and record `source_issue_url = https://github.com/{owner}/{repo}/issues/{n}` for this feature, in canonical form only: drop any query string, fragment, trailing slash or extra path segment. This applies even when the `gh` fetch fails and you fall back to `WebFetch`, because the values come from the URL itself, not from the fetch. |
| URL matching `github.com/{owner}/{repo}` (no issue number) | **GitHub issues source** — go to the GitHub flow in 1c, scoped to that repo. |
| Any other URL | Fetch with `WebFetch`. Apply the same single-vs-multi-feature detection as for files. |
| Free text, not a path or URL | **Vague prompt.** One feature = the whole text, unless it plainly enumerates several distinct items (bullets, numbered list, clearly separate feature names) → treat each as its own candidate. |

**1b. No explicit input — gather roadmap rows.** Look for `specs/roadmap.md` (`Glob`). If it exists, read the item tables in `## 🧪 Phase 0 — PoCs`, `## 🟢 Phase N`, `## ⏳ Phase N` and the older `## 🚀 Phase N`. Ignore `🗄️ Closed phases`. Read the phase's `**Status**` line to determine whether it is active or planned, including Phase 0, whose heading stays `🧪`. Read each table column by its heading so that adding or reordering a column does not change row identity:

- **Current model** (`ID | Feature | Depends on | Status | Issue`; see `## Roadmap model` in the `roadmap` skill): the item ID is the `ID` cell and the title is `Feature`. Use the link label as the title when the cell links to a PoC in the TechSpec. Read `Status` by its word, regardless of the emoji: `Planned`, `Specified`, `Done` (with date) or `Dropped`. The `Issue` cell is `[#N](url)` or `—`.
- **Older model** (`# | Feature | Depends on | Status | Notes`, possibly without `Status`): the item ID is the `#` cell. Look for a GitHub issue link `https://github.com/{owner}/{repo}/issues/{n}` in any cell of the row (usually `Notes`). If a `Status` cell exists, read it by its word as above. If there is none, treat the row as `Planned` unless it carries a done marker (see below). Never fail because a column is missing: use what the row has and leave the rest `null`.

Keep a row as a candidate when its ID matches `^[FP]\d+\.\d+$` and its state is one of:

- `Planned`.
- `Specified` **without a folder**: the row says a spec exists, but no `specs/*/requirements.md` in the current checkout or available Git worktrees carries that row's ID in `Roadmap Item:` or its canonical issue URL in `Source Issue:`. A `Specified` row that does have such a folder is already specified: skip it and list it in the Step 5 summary.

Exclude `Done` and `Dropped` rows. For an older row with no `Status`, also exclude a checked box (`[x]`), a `✅`/`Done`/`Completed` marker, strikethrough, or a linked tracking issue that is closed. If completion status is ambiguous for a row, include it and note the ambiguity in its future `DEFINITION GAP`.

For a row whose issue cell or link holds a GitHub issue URL, normalize it to the canonical form `https://github.com/{owner}/{repo}/issues/{n}` (drop any query string, fragment, trailing slash or extra path segment). A `—` or an empty cell means the row has no issue. Do not look an issue up by title similarity. Rows are matched to issues and to folders only by ID or by canonical URL.

**1c. No explicit input — add open GitHub issues.** If the repo has a GitHub remote and `gh` is available (`gh repo view` succeeds), fetch open issues. Do this **in addition to** 1b, not only when the roadmap is missing:

```
gh issue list --state open --json number,title,body,labels --limit 50
```

Then resolve the repo slug, so every candidate taken from this list can carry its full issue URL:

```
gh repo view --json nameWithOwner
```

Combine the returned `{owner}/{repo}` with each issue's `number` and record `source_issue_url = https://github.com/{owner}/{repo}/issues/{number}` on that candidate, in the same canonical form as 1a (no query string, no fragment, no trailing slash). If you reached 1c from the repo-URL row of 1a, take `{owner}/{repo}` straight from that URL and skip this command (and skip 1b: the URL scopes the source to that repo's issues). If the command fails or returns no `nameWithOwner`, leave `source_issue_url = null` for these candidates and carry on — do not rebuild the URL from the git remote, the folder name, or the issue title. Without a resolved slug an issue cannot be matched to a row, so it stays a separate candidate.

If GitHub is not available (no remote, `gh` missing or unauthenticated, or the command fails), say so briefly and run 1c-bis with the roadmap rows from 1b alone.

**1c-bis. Merge and deduplicate.** Group eligible rows and fetched issues together by their exact canonical issue URL. Run this even when GitHub is unavailable or the issue list does not include that URL. Entries without a canonical URL stay separate:

1. A group with one row produces one candidate with its `roadmap_item`, title and phase context. Include the issue's title and body in `raw_description` if fetched. Set `source_issue_url` to the group's canonical URL.
2. A group with two or more eligible rows produces one candidate with `source_issue_url` set to the group's URL, `roadmap_item = null` and `roadmap_row = ambiguous`. Use the fetched issue title or the issue number as the candidate label. Include all conflicting row IDs and their phase context without designating one as primary. Record the pending roadmap link as a definition gap and report it in the summary. Steps 3 and 4a must leave those rows untouched.
3. An issue with no matching row stays a candidate with `roadmap_item = null` and no roadmap row. A row with no issue stays a candidate with `source_issue_url = null`.
4. Drop a candidate whose `Roadmap Item:` or canonical `Source Issue:` already belongs to an existing feature folder, and report it as already specified (see Step 3). A folder written before the `Roadmap Item:` header existed may only have `Source Issue:`: find its row by that canonical URL. If the URL matches exactly one row, treat the row as already specified. If it matches several, report the ambiguity and leave the row alone. Never match a legacy folder to a row by title or slug approximation.

**1d. Nothing above resolved it** — if 1b and 1c together produced no candidate, ask the user with `AskUserQuestion`:

- Question: "Where are the features you want to specify?"
- Options: `A file in the repo` (ask the path as follow-up via "Other" if needed), `GitHub issues`, `I'll paste the description/URL now`

If the user still gives nothing usable, inform them and stop.

### Step 2 — Build the candidate list and confirm the selection

Normalize every detected feature into `{ title, raw_description, source, source_issue_url, roadmap_item, roadmap_row }`.

`source_issue_url` is set **only** when the feature carries a real, canonical GitHub issue URL this run actually obtained: a single-issue URL in 1a, an issue from the 1c list, or the canonical issue URL in the `Issue` cell (or link) of a `specs/roadmap.md` row picked in 1b. It is `null` for every other source — files, roadmap rows whose issue cell is `—` or has no issue link, generic URLs, and free-text prompts — and it stays `null` for an issue when 1c could not resolve `{owner}/{repo}`. Never infer or reconstruct it from anything else. When a row and an issue are the same item (1c-bis), the canonical URL is the same value from both.

`roadmap_row` tells the later roadmap update how this candidate relates to the roadmap. It is `planned` (a row in `Planned` state), `specified` (a `Specified` row without a folder), `ambiguous` (a group with conflicting row IDs), or `none` (no row: an issue not in the roadmap, or a source other than the roadmap). This step only records it. Do not edit `specs/roadmap.md` here: Step 3 resolves or reserves the item ID, and Step 4a is the only step that writes the file.

`roadmap_item` is the exact ID of a uniquely associated row or PoC in `specs/roadmap.md`, matching `^[FP]\d+\.\d+$`, such as `F2.3` or `P0.1`. Copy the existing ID as written for a selected roadmap item, including when that roadmap was supplied as the explicit input file. For other sources, associate an existing item only if an explicit item ID or the exact canonical issue URL already resolved in 1a or 1c identifies that item unambiguously. Keep it `null` if there is no verified association (for example, an issue whose URL appears on several rows). Record an unresolved association as a definition gap when one was expected. A roadmap association leaves the source issue URL unchanged. Rows and issues are matched only by ID or exact canonical URL, never by title.

- **If Step 1 already resolved to exactly one unambiguous feature** (a single file, a single issue URL, a single-feature prompt) — treat it as selected automatically, no question needed. Tell the user which feature was detected and that you're proceeding with it.
- **Otherwise** (roadmap with several pending features, open issues list, a multi-feature file/URL, or a prompt enumerating several items):
  1. Print the full candidate list as plain text (title + short source tag, e.g. `roadmap · F1.2`, `roadmap · F1.2 · #132` for a row and issue merged into one candidate, `#132`, `file`).
  2. In Claude Code, use `AskUserQuestion` with `multiSelect: true`. Include the first 4 candidates as options plus an `All` option (`description`: "Develop all detected features"). The rest are reachable via the automatic "Other" option by number/name. In Codex, follow the question fallback above. Use one selection question with indexed alternatives and explicitly accept a list of indexes or a free-text answer.
  3. If the user's original message already expressed a preference (e.g., named a subset), pre-filter the options to that subset before asking, but still confirm.
  4. If the user selects nothing meaningful, default to **All**.

### Step 3 — Assign stable feature IDs, branches and roadmap items

For the selected features, the orchestrator resolves duplicates and reserves feature IDs and roadmap item IDs **before** dispatching writers:

1. Inspect existing feature folders under `specs/` in the current checkout and available Git worktrees. Read the feature's requirement headers and plan ID if present. Within the selected batch and against existing specs, match by exact `Roadmap Item:` or canonical `Source Issue:` when present. Also retain the existing check for a known matching feature, such as a repeated specification of the same roadmap item from before these headers were added. Do this even for a `Specified` row that came back as a candidate, so no second `requirements.md` is generated for it. A folder without `Roadmap Item:` is matched to a row through its canonical `Source Issue:` only. If that URL matches more than one row, report the ambiguity and do not pick a row by approximation. If there is a match, report and reuse its existing location and identity by leaving it untouched. Distinct features with the same slug get separate IDs. If the references point to different existing features, report the ambiguity and leave those specs untouched.
2. Use the same creation date for `Created` (`YYYY-MM-DD`) and for the date component of the ID (`YYYYMMDD`). Build a slug from the title with lowercase ASCII letters, digits and single hyphens between segments. Transliterate accented and other non-ASCII letters to their ASCII base first (for example `ó` → `o`, `ñ` → `n`). Normalize spaces and punctuation to hyphens, collapse adjacent hyphens, and trim end hyphens. Use `feature` if the slug would be empty.
3. Form `{id} = {YYYYMMDD}-{slug}`. An ID must match `^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$` and contain at most 40 characters. Shorten only the slug and trim its end hyphen to fit. If a distinct feature owns the base ID, use the first free suffix starting at `-2` and shorten the slug again when needed to fit the suffix within 40 characters. Check occupied folder names, recorded plan IDs, existing branch names that would conflict, and IDs already reserved for this invocation before selecting each ID.
4. The folder for a new feature is `specs/{id}/`, using the same immutable ID that will appear in the plan. Use `{id}` as the branch name in the template. Preserve existing feature IDs, folder paths, and declared branches on later runs, even if a title or a roadmap phase has changed. Check that each new destination is still free before handing it to a writer. If a distinct feature took it, allocate the next free suffix. Treat a matching feature as already specified. Never replace an existing `requirements.md`.
5. Resolve or reserve the roadmap item of each feature that will get a new `requirements.md`, as described below.

#### Roadmap item

The roadmap contract lives in the `roadmap` skill (`## Roadmap model`, `## Item identity`, `### Open the next phase` and `### Consumer model`). Follow it. This step only reads `specs/roadmap.md`; Step 4a writes it.

- **No `specs/roadmap.md`:** do not create one and do not assign IDs. Keep `roadmap_item = null`, skip Step 4a and suggest `{invoke aisy-roadmap}` in the Step 5 summary.
- **Existing row:** look the feature up by its `roadmap_item` or, if it has none, by its canonical `source_issue_url` in the `Issue` cells (in the older model, any issue link in the row). This also applies to candidates with `roadmap_row = none`, such as an issue URL passed explicitly. With exactly one match, set `roadmap_item` to that row's ID and `roadmap_row` to `planned` or `specified` according to its status. A selected PoC keeps its existing `P0.n` ID. A `Done` or `Dropped` row, or an ID listed only in `Closed phases`, keeps the link but is never edited or duplicated: report it.
- **Ambiguous row:** if discovery marked the candidate `ambiguous`, several rows match, or the ID and the URL point to different rows, keep `roadmap_item = null` and `roadmap_row = ambiguous`. Do not reserve an ID, add or edit any row. Record a definition gap and report the row IDs. Never choose by title or slug similarity.
- **No row** (`roadmap_row = none` and no match): reserve an ID for a new feature in an ordinary phase (phase number greater than 0). Its **target phase** is the active ordinary phase, the first planned ordinary phase by number if no ordinary phase is active, or a new ordinary phase if none is planned. The new phase takes the next number after the highest phase number ever used, including those in `Closed phases`. If Phase 0 is active, keep it active and use a planned ordinary phase, creating it as `⏳ Planned` if needed. Phase 0 contains only PoCs explicitly defined in the TechSpec. This step links existing PoCs but does not create `P0.n` rows. The new feature's ID is `F{target phase number}.{next unused sequence}`, which the writer puts in `Roadmap Item:`. Skip every ID that is or was ever used: open and `Dropped` rows, `Closed phases` `Items` cells (expand ranges), `Roadmap Item:` headers in existing `requirements.md` files across the current checkout and available Git worktrees, and IDs already reserved in this invocation. Several new features take consecutive free numbers.
- **Older roadmap model** (no `Issue` column, or phases without a `**Status**` line): do not restructure it, add rows, promote phases or reserve IDs. Existing rows are still linked as above. Features without a row keep `roadmap_item = null`.
- **More than one `🟢 Active` phase:** do not add rows or reserve IDs, and report it. Existing rows are still linked and updated.

With capture active, send `selection` once per newly reserved `plan` (feature ID). Include the selection's `decision` number and verified positive integer `issue` when available. Defer `roadmap` until reconciliation. Skipped duplicates contribute no delivery.

### Step 3a — Read the relevant existing behavior and coverage

Before dispatching writers, inspect the selected features' affected modules, relevant root specs, and existing tests and test scripts/CI configuration. Search by the behavior being changed, not only by feature names or numbered specs folders: completed feature folders may already have been deleted. Read the relevant assertions or scenarios before claiming coverage; a test filename or an old completed plan is not evidence by itself. Keep this discovery scoped to the affected behavior rather than auditing the entire suite.

While reading the root specs (`specs/product-spec.md`, `specs/tech-spec.md` and any other `specs/*-spec.md`, such as `ui-spec.md`, `css-spec.md`, `infra-spec.md` or `security-spec.md`), note the exact headings of the sections each feature affects. They become its `Spec impact` inventory.

For each feature, distinguish the requested change from existing behavior and identify concrete test references when available. If code or tests cannot be inspected, record that limitation; do not assume either that coverage exists or that it must be built from scratch. This is a read-only inspection, not a test execution step.

### Step 4 — Generate `requirements.md` for each selected feature (in parallel)

With capture active, link each writer's `agent` activity to its own feature. Before dispatching each Step 4 writer, send `{"event":"activity","invocation_id":"<id>","activity":"baseline","plan":"<feature ID>","artifact":"requirements","artifact_file":"<absolute requirements.md path>"}` from its target worktree. Use `retry` for a repeat after failure and `iteration` for a revision during Step 4a. Keep the original baseline.

Features are independent of each other — dispatch **one subagent per feature in parallel** (single message, multiple `Agent` tool calls) rather than looping sequentially. Each subagent receives:

- The absolute path to write: `specs/{id}/requirements.md`
- The feature's `raw_description` (issue body, roadmap row + surrounding phase context, file excerpt, or the user's original prompt) — this is what `$ARGUMENTS` in the template stands for
- The scoped existing-behavior and coverage findings from Step 3a, including concrete paths/test names and inspection limitations. Share relevant findings across features that touch the same behavior.
- The feature's `source_issue_url` when it is set — the subagent writes it verbatim into the `Source Issue:` line of the template. When it is `null`, state explicitly that there is no source issue and that the `Source Issue:` line must be deleted from the output
- The feature's `roadmap_item` when it is set (found or reserved in Step 3). The subagent copies it verbatim to `Roadmap Item:` immediately after `Source Issue:` or, if that line is absent, immediately after `Feature Branch:`. If it is `null`, omit the line.
- The affected root spec sections found in Step 3a for the `Spec impact` section, or the reason they could not be determined
- The instruction to write only its `requirements.md`: subagents never edit `specs/roadmap.md`
- The exact template below and the instruction to fill it **using only the information available**, without inventing decisions or trying to resolve ambiguity

Template (fill every bracketed placeholder; keep section order and headings exactly as shown):

```markdown
# [FEATURE NAME]
Feature Branch: [id]
Source Issue: [full GitHub issue URL, e.g. https://github.com/{owner}/{repo}/issues/{n} — delete this entire line if the feature did not come from a GitHub issue]
Roadmap Item: [roadmap item ID from Step 3, e.g. F2.3 — delete this entire line if there is none]

Created: [DATE]

Status: Draft

Input: User description: "$ARGUMENTS"

## User Scenarios & Testing (mandatory)

### User Story 1 - [Brief Title] (Priority: P1)

[Describe this user journey in plain language]

Why this priority: [Explain the value and why it has this priority level]

Independent Test: [Describe how this can be tested independently - e.g., "Can be fully tested by [specific action] and delivers [specific value]"]

Acceptance Scenarios:

1. Given [initial state], When [action], Then [expected outcome]
2. Given [initial state], When [action], Then [expected outcome]

### User Story 2 - [Brief Title] (Priority: P2)

[same structure as User Story 1]

### User Story 3 - [Brief Title] (Priority: P3)

[same structure as User Story 1]

[Add more user stories as needed, each with an assigned priority. Only include as many as the source material actually supports.]

## Edge Cases

- What happens when [boundary condition]?
- How does system handle [error scenario]?

## Requirements (mandatory)

### Functional Requirements

- FR-001: System MUST [specific capability]
- FR-002: System MUST [specific capability]
- FR-003: Users MUST be able to [key interaction]

Mark anything not resolvable from the source with the inline marker, e.g.:

- FR-00N: System MUST authenticate users via [NEEDS CLARIFICATION: auth method not specified - email/password, SSO, OAuth?]

### Key Entities (include if feature involves data)

- [Entity 1]: [What it represents, key attributes without implementation]
- [Entity 2]: [What it represents, relationships to other entities]

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: [Measurable metric]
- SC-002: [Measurable metric]
- SC-003: [User satisfaction metric]
- SC-004: [Business metric]

## Assumptions

- [Assumption about target users]
- [Assumption about scope boundaries]
- [Assumption about data/environment]
- [Dependency on existing system/service]

## Existing Behavior & Coverage

- Change boundary: [what is new or modified; which existing behavior this feature relies on]
- Related coverage: [relevant test path and test/scenario name, and the behavior its assertions cover; or state that none was found within the inspected scope]
- Inspection limits: [unavailable code/tests or unverified coverage, if any]

## Spec impact

- `specs/[root spec file]#[Exact section heading]`: [what this feature changes in that section]

## DEFINITION GAP

- [ ] {open question or missing decision the source material does not resolve — worded so the user can answer it directly}
- [ ] {dependency on another feature, system, or team not yet confirmed}
```

Rules for filling it:

- **Never invent** what the source doesn't say. If a section has nothing to draw from (e.g., no data entities mentioned), state so briefly rather than fabricating content, or omit that subsection if the template marks it optional (`Key Entities`).
- **Specify the behavioral change.** Treat unchanged capabilities from earlier features as context or dependencies rather than new requirements to reimplement and retest. Preserve explicit compatibility constraints and required acceptance outcomes, referencing existing specs when useful.
- **Acceptance scenarios describe outcomes, not a quota of automated tests.** Do not create one test obligation per FR/SC/scenario, multiply equivalent edge cases, or invent coverage percentages or test counts. Include distinct boundaries/errors when supported by the source or affected behavior; evidence unresolved product decisions as gaps. `Independent Test` describes how to observe the story's value, not a requirement for a separate test suite per story.
- **Keep scenarios independent.** Describe one representative case per rule and per affected field without crossing all combinations of independent fields, rules or modes. Add combined scenarios only when an actual interaction changes the required outcome. Do not require the same behavior to be checked again at unit, integration and end-to-end levels; leave each distinct risk to the appropriate level in planning.
- **Specify observable contracts.** Do not turn copies of constants, configuration files (such as `cdk.json`) or spec prose into expected test content. Describe the semantic behavior to protect. Mock inputs/outputs are test setup, not acceptance outcomes; a check must be able to detect a defect in the real implementation.
- **Route editorial style to review.** Preserve applicable style constraints (for example, avoiding em dashes) as review criteria for the judge, or the reviewer when no judge exists. Do not turn them into automated test requirements.
- **Carry coverage evidence forward.** Keep `Existing Behavior & Coverage` concise and factual. Existing tests can support several acceptance outcomes; their presence does not prove they pass or cover the requested change. Leave the choice to reuse, extend, or add tests to `plan-feature`.
- **Inventory the spec impact.** `Spec impact` lists the root spec sections the feature is expected to affect; the final specification-alignment task in `aisy-implement-feature` uses it as a starting point and checks it against the changes actually delivered. Keep the heading `## Spec impact` and use one bullet per section in the form ``- `specs/<file>.md#<Exact section heading>`: <expected change>``, with the heading text copied without its `#` marks. Append `(new)` after the closing backtick for a section that does not exist yet. `specs/roadmap.md` is never listed. Always keep the section: if no root spec is affected (or the repository has none), write the single bullet `- None: <short reason>`; if the impact cannot be determined, fully or partly, write `- Unknown: <what could not be inspected or decided>`, after any sections that are known. Keep `None` and `Unknown` in English.
- **Do not try to resolve ambiguity.** Every open question, missing decision, or unconfirmed dependency goes into `## DEFINITION GAP` instead of being guessed at.
- `DEFINITION GAP` always has at least one bullet. If nothing is genuinely unclear, write a single bullet: `- [x] No blocking gaps detected — source material is self-contained.`
- Split `DEFINITION GAP` bullets naturally into clarification questions and dependency callouts; do not label them as separate subsections, just keep each bullet self-explanatory.
- `Created` uses today's date (`YYYY-MM-DD`).
- `Priority` P1/P2/P3 is inferred from how the source material orders or emphasizes journeys; if the source only describes one journey, write a single User Story and drop the rest.
- `Source Issue:` is written **only** when the feature carries a non-null `source_issue_url` (Step 2) — paste that exact URL, unchanged. If there is no `source_issue_url`, delete the whole line: no `Source Issue: N/A`, no empty label, no leftover placeholder, and never reconstruct a link from the issue number, the repo name, the branch name or the wording of the source — a guessed link is worse than no link. Keep the label in English (`Source Issue:`), like `Feature Branch:`, `Created:`, `Status:` and `Input:`, whatever the user's language.
- Keep the label `Roadmap Item:` in English and the ID unchanged. Omit the line if `roadmap_item` is `null`. The two optional headers are independent. If both are present, `Source Issue:` comes first.

### Step 4a — Update the roadmap

After **all** subagents finish, the orchestrator itself updates `specs/roadmap.md` in a single pass. Skip this step if the file does not exist. Only features whose `requirements.md` was actually generated count: if generation failed, leave that feature's row untouched, add none for it and do not promote or create a phase on its behalf.

Re-read the file right before editing and resolve each feature against this current snapshot. Keep the distinction between an existing link and an ID provisionally reserved for a new row in Step 3:

- Skip a candidate marked `ambiguous` in discovery or Step 3. Keep its unresolved link as a definition gap without adding or editing a row.
- Keep an existing link when its ID still resolves to exactly one row and the canonical issue URL, if it matches any rows, matches only that same row.
- For a reserved ID, look first for the feature's canonical issue URL. If it matches exactly one row, use that row's ID, even if it differs from the reservation. If there is no URL match, verify the ordinary target phase against Step 3. If the target changed or the reserved ID is now in use, reserve the next free ID for the current target.
- If several rows match the URL, or an existing link's ID and URL identify different rows, leave those rows untouched and record a definition gap with their IDs. Remove a now-unresolved provisional `Roadmap Item:` from the generated requirement. Do not assign a replacement until the ambiguity is resolved.
- Whenever the resolved ID changes, reconcile `Roadmap Item:` in the `requirements.md` generated in this run, keeping its header position and preserving unrelated content. Before replacing or removing the provisional header, verify that it still contains the original reservation and that `Source Issue:` is unchanged, including when it was absent. If the requirement can no longer be reconciled safely, leave both files as they are for that feature and report the gap. Perform reconciliation before editing or adding that feature's row.

| Feature's row | Edit |
|---|---|
| Existing, `Planned` | Change only its `Status` cell to `📝 Specified`. The row stays in its phase. |
| Existing, `Specified` | None. |
| Existing, `Done` or `Dropped`, or ambiguous | None. Report it. |
| No row, ID reserved in Step 3 | Add one row to the ordinary target phase: `\| {roadmap_item} \| {title, at most 12 words} \| — \| 📝 Specified \| {[#N](source_issue_url) or —} \|`. |

- **Never add a second row.** Apply the "Existing" cases when re-reading finds an unambiguous row for that feature.
- **Activate or create a phase only when adding a row.** Keep an active Phase 0 as the sole active phase and leave the ordinary target planned. If there is no active phase, promote the first planned phase by number by updating its `**Status**` line and, for an ordinary phase, its header emoji. If Phase 0 is promoted, the ordinary target stays planned. When the target needs to be created, use the undefined-phase layout from the `roadmap` skill, before `🗄️ Closed phases` if that section exists. Use `⏳ Planned` in the new header and status line if Phase 0 is active after promotion, or `🟢 Active` in both if no phase could be promoted. Do this once, however many rows are added. Updating an existing row never changes any phase.
- **Older roadmap model:** the only allowed edit is changing a linked `Planned` row's existing `Status` cell to `📝 Specified`. If the table has no `Status` column, write nothing. Report what was skipped and suggest `{invoke aisy-roadmap}`.
- Leave everything else byte for byte. If anything changed, set `Updated` in the metadata to today.
- After editing, count the rows in the active phase table. If there are more than 15, warn the user and suggest replanning with `{invoke aisy-roadmap}`. This warning does not block or undo anything.

### Step 5 — Summary

With capture active, after Step 4a (including when skipped), re-read each new file against the selection, mandatory sections, headers, gaps and roadmap reconciliation. For each verified creation repeat its baseline signal with `"activity":"artifact"`, then send `delivery` with the same `plan` and any confirmed final `roadmap` ID. Require a matching pair per delivery counted, at least one for `partial` and all selected new features for `completed`. For a shared roadmap edit send a single `artifact` with `"artifact":"roadmap"` and the absolute `artifact_file` after verification.

After Step 4a, show the user:

- The folders created (`specs/{id}/requirements.md`), one per feature.
- Any candidates skipped because they already had a folder, including `Specified` rows already backed by a folder.
- The roadmap changes: rows moved to `📝 Specified`, rows added (ID and phase), and whether a phase was promoted or created. Say so if nothing changed, and why (no `specs/roadmap.md`, older model, failed generation, row already `Specified`, `Done` or `Dropped`). If there is no roadmap, suggest `{invoke aisy-roadmap}`.
- The warning when the active phase has more than 15 rows.
- Any roadmap rows left untouched because several rows share the same issue URL or a legacy folder could not be matched unambiguously.
- Whether GitHub was unavailable and only roadmap rows were used.
- For each generated `requirements.md`: the number of `DEFINITION GAP` bullets (or "no gaps detected").

Show this block only when the run finished successfully, meaning at least one `requirements.md` was generated. If the run ended any other way (every candidate was skipped, or the user aborted the Step 2 confirmation), show nothing: no block, no next step line.

Then close with:

```
✅ Done. Suggested next step, pick one:

A) ❓ {invoke aisy-clarify} specs/{id}/requirements.md to close gaps and sharpen the definition.
B) 📋 {invoke aisy-plan-feature} specs/{id}/requirements.md to break the feature into an ordered plan of tasks.
```

Replace the placeholders with the real paths generated in this run. With several features, list every path in A and the first one in B.

Write the block in the user's language, using the invocation format in `## Language`. Keep the emojis and skill names.

This block only suggests. Do not run the suggested skill yourself and do not chain into it: stop here and wait for the user to invoke it.

Do not invoke `/aisy-clarify` or `/aisy-plan-feature` automatically: `specify-feature` always stops after generating the `requirements.md` files.
