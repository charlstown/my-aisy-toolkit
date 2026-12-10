---
name: aisy-specify-feature
description: Detects features from a file, a URL, a repo's roadmap.md, GitHub issues, or a vague prompt, lets the user pick which ones to develop, and scaffolds a dated specs/ folder with a stable ID and a requirements.md per feature. It records unresolved gaps. Trigger when the user says "specify-feature", "especifica", "define los requirements", or invokes /aisy-specify-feature.
---

## Codex question fallback

When running in Codex, use `ask_user_question` when it is available. Only when it is unavailable, ask conversationally: show each alternative in every multiple-choice or sequential question with an explicit index, and explicitly instruct the user to reply with that index or with free-form text.

Present exactly one pending question at a time, with identifiable options and an explicit instruction that the user may choose an option or provide their own answer. Wait for and process that answer before asking another question or executing a dependent step. Treat free-form answers as valid. When the user says they do not know yet (or equivalent), record a gap and continue only with independent questions or steps.

Do not change Claude Code's existing question mechanism or behavior.

## Language

Render each `{invoke aisy-<name>}` in a user-facing suggestion for the active session: `/aisy-<name>` in Claude Code, `$aisy-<name>` in Codex CLI, and, when the runtime is unknown, the skill name and its `SKILL.md` path. Keep the skill name and phrase the surrounding instruction in the user's language.

Detect the language of the user's initial (or most recent) message and conduct the ENTIRE interaction in that language — every `AskUserQuestion` prompt, header, option label and description, and every message, summary, and generated file or output. Mirror the user's language exactly and never switch to another language. These instructions are written in English, but that must NOT force the interaction into English: if the user wrote in Spanish, ask and write in Spanish; if they wrote in another language, use that one. The language of the inputs determines the language of the outputs.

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

**1b. No explicit input — look for `specs/roadmap.md`** (`Glob`). If it exists, read it and extract every feature listed under its `## 🚀 Phase N` tables. Read the item ID from the `#` column in the RMAP template or the `ID` column if the roadmap uses that heading. Read optional columns such as `Status` by heading so that adding one does not change the identity of a row.

Exclude features that are already marked as done: a checked box (`[x]`), a `✅`/`Done`/`Completed` marker, strikethrough, or a linked tracking issue that is closed. If completion status is ambiguous for a row, include it and note the ambiguity in its future `DEFINITION GAP`.

**1c. No explicit input and no `specs/roadmap.md` — check for GitHub issues.** If the repo has a GitHub remote and `gh` is available (`gh repo view` succeeds), fetch open issues:

```
gh issue list --state open --json number,title,body,labels --limit 50
```

Then resolve the repo slug, so every candidate taken from this list can carry its full issue URL:

```
gh repo view --json nameWithOwner
```

Combine the returned `{owner}/{repo}` with each issue's `number` and record `source_issue_url = https://github.com/{owner}/{repo}/issues/{number}` on that candidate, in the same canonical form as 1a (no query string, no fragment, no trailing slash). If you reached 1c from the repo-URL row of 1a, take `{owner}/{repo}` straight from that URL and skip this command. If the command fails or returns no `nameWithOwner`, leave `source_issue_url = null` for these candidates and carry on — do not rebuild the URL from the git remote, the folder name, or the issue title.

**1d. Nothing above resolved it** — ask the user with `AskUserQuestion`:

- Question: "Where are the features you want to specify?"
- Options: `A file in the repo` (ask the path as follow-up via "Other" if needed), `GitHub issues`, `I'll paste the description/URL now`

If the user still gives nothing usable, inform them and stop.

### Step 2 — Build the candidate list and confirm the selection

Normalize every detected feature into `{ title, raw_description, source, source_issue_url, roadmap_item }`.

`source_issue_url` is set **only** when the feature comes from a real GitHub issue this run actually resolved: a single-issue URL in 1a, or an issue picked from the 1c list. It is `null` for every other source — files, `specs/roadmap.md` rows (even if a row mentions or links an issue), generic URLs, and free-text prompts — and it stays `null` when 1c could not resolve `{owner}/{repo}`. Never infer or reconstruct it from anything else.

`roadmap_item` is the exact ID of a uniquely associated row or PoC in `specs/roadmap.md`, matching `^[FP]\d+\.\d+$`, such as `F2.3` or `P0.1`. Copy the existing ID as written for a selected roadmap item, including when that roadmap was supplied as the explicit input file. For other sources, associate an existing item only if an explicit item ID or the exact canonical issue URL already resolved in 1a or 1c identifies that item unambiguously. Keep it `null` if there is no verified association. Record an unresolved association as a definition gap when one was expected. A roadmap association leaves the source issue URL unchanged.

- **If Step 1 already resolved to exactly one unambiguous feature** (a single file, a single issue URL, a single-feature prompt) — treat it as selected automatically, no question needed. Tell the user which feature was detected and that you're proceeding with it.
- **Otherwise** (roadmap with several pending features, open issues list, a multi-feature file/URL, or a prompt enumerating several items):
  1. Print the full candidate list as plain text (title + short source tag, e.g. `roadmap · F1.2`, `#132`, `file`).
  2. In Claude Code, use `AskUserQuestion` with `multiSelect: true`. Include the first 4 candidates as options plus an `All` option (`description`: "Develop all detected features"). The rest are reachable via the automatic "Other" option by number/name. In Codex, follow the question fallback above. Use one selection question with indexed alternatives and explicitly accept a list of indexes or a free-text answer.
  3. If the user's original message already expressed a preference (e.g., named a subset), pre-filter the options to that subset before asking, but still confirm.
  4. If the user selects nothing meaningful, default to **All**.

### Step 3 — Assign stable feature IDs and branches

For the selected features, the orchestrator resolves duplicates and reserves IDs **before** dispatching writers:

1. Inspect existing feature folders under `specs/` in the current checkout and available Git worktrees. Read the feature's requirement headers and plan ID if present. Within the selected batch and against existing specs, match by exact `Roadmap Item:` or canonical `Source Issue:` when present. Also retain the existing check for a known matching feature, such as a repeated specification of the same roadmap item from before these headers were added. If there is a match, report and reuse its existing location and identity by leaving it untouched. Distinct features with the same slug get separate IDs. If the references point to different existing features, report the ambiguity and leave those specs untouched.
2. Use the same creation date for `Created` (`YYYY-MM-DD`) and for the date component of the ID (`YYYYMMDD`). Build a slug from the title with lowercase ASCII letters, digits and single hyphens between segments. Transliterate accented and other non-ASCII letters to their ASCII base first (for example `ó` → `o`, `ñ` → `n`). Normalize spaces and punctuation to hyphens, collapse adjacent hyphens, and trim end hyphens. Use `feature` if the slug would be empty.
3. Form `{id} = {YYYYMMDD}-{slug}`. An ID must match `^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$` and contain at most 40 characters. Shorten only the slug and trim its end hyphen to fit. If a distinct feature owns the base ID, use the first free suffix starting at `-2` and shorten the slug again when needed to fit the suffix within 40 characters. Check occupied folder names, recorded plan IDs, existing branch names that would conflict, and IDs already reserved for this invocation before selecting each ID.
4. The folder for a new feature is `specs/{id}/`, using the same immutable ID that will appear in the plan. Use `{id}` as the branch name in the template. Preserve existing feature IDs, folder paths, and declared branches on later runs, even if a title or a roadmap phase has changed. Check that each new destination is still free before handing it to a writer. If a distinct feature took it, allocate the next free suffix. Treat a matching feature as already specified. Never replace an existing `requirements.md`.

### Step 3a — Read the relevant existing behavior and coverage

Before dispatching writers, inspect the selected features' affected modules, relevant root specs, and existing tests and test scripts/CI configuration. Search by the behavior being changed, not only by feature names or numbered specs folders: completed feature folders may already have been deleted. Read the relevant assertions or scenarios before claiming coverage; a test filename or an old completed plan is not evidence by itself. Keep this discovery scoped to the affected behavior rather than auditing the entire suite.

For each feature, distinguish the requested change from existing behavior and identify concrete test references when available. If code or tests cannot be inspected, record that limitation; do not assume either that coverage exists or that it must be built from scratch. This is a read-only inspection, not a test execution step.

### Step 4 — Generate `requirements.md` for each selected feature (in parallel)

Features are independent of each other — dispatch **one subagent per feature in parallel** (single message, multiple `Agent` tool calls) rather than looping sequentially. Each subagent receives:

- The absolute path to write: `specs/{id}/requirements.md`
- The feature's `raw_description` (issue body, roadmap row + surrounding phase context, file excerpt, or the user's original prompt) — this is what `$ARGUMENTS` in the template stands for
- The scoped existing-behavior and coverage findings from Step 3a, including concrete paths/test names and inspection limitations. Share relevant findings across features that touch the same behavior.
- The feature's `source_issue_url` when it is set — the subagent writes it verbatim into the `Source Issue:` line of the template. When it is `null`, state explicitly that there is no source issue and that the `Source Issue:` line must be deleted from the output
- The feature's `roadmap_item` when it is set. The subagent copies it verbatim to `Roadmap Item:` immediately after `Source Issue:` or, if that line is absent, immediately after `Feature Branch:`. If it is `null`, omit the line.
- The exact template below and the instruction to fill it **using only the information available**, without inventing decisions or trying to resolve ambiguity

Template (fill every bracketed placeholder; keep section order and headings exactly as shown):

```markdown
# [FEATURE NAME]
Feature Branch: [id]
Source Issue: [full GitHub issue URL, e.g. https://github.com/{owner}/{repo}/issues/{n} — delete this entire line if the feature did not come from a GitHub issue]
Roadmap Item: [existing roadmap item ID, e.g. F2.3 — delete this entire line if there is no verified association]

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
- **Do not try to resolve ambiguity.** Every open question, missing decision, or unconfirmed dependency goes into `## DEFINITION GAP` instead of being guessed at.
- `DEFINITION GAP` always has at least one bullet. If nothing is genuinely unclear, write a single bullet: `- [x] No blocking gaps detected — source material is self-contained.`
- Split `DEFINITION GAP` bullets naturally into clarification questions and dependency callouts; do not label them as separate subsections, just keep each bullet self-explanatory.
- `Created` uses today's date (`YYYY-MM-DD`).
- `Priority` P1/P2/P3 is inferred from how the source material orders or emphasizes journeys; if the source only describes one journey, write a single User Story and drop the rest.
- `Source Issue:` is written **only** when the feature carries a non-null `source_issue_url` (Step 2) — paste that exact URL, unchanged. If there is no `source_issue_url`, delete the whole line: no `Source Issue: N/A`, no empty label, no leftover placeholder, and never reconstruct a link from the issue number, the repo name, the branch name or the wording of the source — a guessed link is worse than no link. Keep the label in English (`Source Issue:`), like `Feature Branch:`, `Created:`, `Status:` and `Input:`, whatever the user's language.
- Keep the label `Roadmap Item:` in English and the ID unchanged. Omit the line if `roadmap_item` is `null`. The two optional headers are independent. If both are present, `Source Issue:` comes first.

### Step 5 — Summary

After all subagents finish, show the user:

- The folders created (`specs/{id}/requirements.md`), one per feature.
- Any candidates skipped because they already had a folder.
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
