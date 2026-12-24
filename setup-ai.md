# Set up My AIsy Toolkit

Install the toolkit by asking an AI agent to fetch and follow this file:

```
Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md
```

For this bootstrap GET, evaluate every compatible direct-download method available in the environment once, sequentially and without ranking native fetch above another method. Record each method's structural capability result and cause, discard methods with structural failures, and select the most stable remaining method; when stability is indistinguishable, use a deterministic neutral order that does not depend on method type. Use that method and the already evaluated compatible fallbacks with this same URL. Treat `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP, never as a 4xx/5xx response. Do not substitute a cache, memory, remote listing, or another path. Only after every compatible method fails, report that the setup instructions could not be read together with the recorded method-and-cause diagnostics; do not install or write an engine.

The bootstrap fetch is intentional. An installed `/aisy-setup-ai` or `$aisy-setup-ai` launcher retains the literal engine below and never fetches `setup-ai.md` to update itself.

---

## Instructions for the agent

Run Steps 1–6, including the lettered steps, in order in the repository the user selected. Keep the catalog, downloaded bytes, transient SHA-256 values, literal artifact plan, and per-artifact state only in memory. Do not write outside the confirmed target's local directories (`.claude/`, or `.agents/` and `.codex/`), except for the root `AGENTS.md` (any confirmed target) and `CLAUDE.md` (Claude Code only) as Step 4a allows, and a selected global launcher explicitly approved in Step 6. Step 4b delegates any separately approved observability writes to its own guide. Report failures as they occur and continue with independent artifacts.

### Step 1 — choose the target

Use `AskUserQuestion` in Claude Code or `ask_user_question` in Codex CLI when it is available. If the native facility is unavailable, ask conversationally and wait for an answer before any dependent step. In Codex, present one pending question at a time with identifiable choices when appropriate and explicitly tell the user they can choose an option or answer in their own words. For every fixed user-facing message, use the language of the user's last linguistically detectable message (English if none exists); a numeric, boolean, blank, or otherwise language-neutral reply preserves that last detectable language. Preserve each message's options and structure. This translation rule never applies to literal file templates.

Ask exactly this question (translated only under the preceding rule):

```
One thing before I touch anything — which agent am I setting this up for?

  1. Claude Code
  2. Codex CLI
  3. Both (only if you explicitly want both)
  4. Other (experimental)
```

If missing or ambiguous, use the same available question mechanism again:

```
I still need to know which one — Claude Code, Codex CLI, both if you explicitly request both, or Other (experimental). You can answer with the option number or your own words. Nothing gets written until you tell me.
```

Never infer the target from folders. Record the confirmed target set in memory. Accept `both` only when the user explicitly requests it; it is never a default, fallback, or consequence of detecting two folders. This is the first decision of the run.

If the user chooses Other, GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-other.md` with the download method chain described at the start of Step 2, and follow that file instead of Steps 2–6, reusing the catalog validation of Step 2. If every method fails, report each method and cause and stop without writing.

### Step 2 — fetch the catalog, show profiles, and plan

At the beginning of this execution, evaluate every compatible direct-download method once, sequentially and never in parallel, without ranking the platform's native fetch capability above another method. Record each method's structural capability result and cause, treating `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP rather than a 4xx/5xx response, and discard methods with structural failures. Select the most stable compatible direct method from the successful evaluations; when stability is indistinguishable, use a deterministic neutral order that does not depend on method type. Retain and reuse that selected method for the catalog and every artifact. For a resource-specific failure, record its method and cause, then try only the already evaluated compatible fallbacks sequentially with the same exact URL; do not evaluate methods again. A successful fallback becomes the preferred method for the rest of this execution. Never substitute a cache, memory, remote listing, or another path. Diagnose a resource only after the preferred method and every already evaluated compatible fallback fail.

GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml` through that complete method chain. If every method fails, stop without writing. The manifest is the only selection authority; do not list remote directories, infer paths, translate, or seek semantic equivalents.

Before selecting or displaying a profile, parse the literal downloaded `/catalog.yaml` and validate it. Require a non-empty `profiles` mapping and, for every declared profile, a list at `profiles.<profile>.skills`. If Claude is confirmed, require a list at every `profiles.<profile>.agents.claude`; if Codex is confirmed, require a list at every `profiles.<profile>.agents.codex`. Validate that every declared skill or util path is a literal `ai-toolkit/skills/<name>/SKILL.md` path and that every declared target agent path is a literal `ai-toolkit/agents/claude/<name>.md` or `ai-toolkit/agents/codex/<name>.toml` path for its target. If `packs.utils` is present, require it to be a list of those literal shared-skill paths. Require `instructions` to be a single literal `ai-toolkit/instructions/<name>.md` path, not a list. If any required structure or declared target artifact is absent or invalid, report the concrete catalog validation failure and stop without showing profiles, building a plan, or writing. Only after validation, show every declared profile as a numbered option and list every skill path under `profiles.<profile>.skills` below its number. If there is more than one profile, ask for exactly one valid displayed number using the native question facility or the conversational fallback; wait for the answer and re-ask after any missing, non-numeric, out-of-range, or ambiguous response. If exactly one profile exists, show it as option `1` and select it. A launcher argument may supply a profile only as a valid displayed number; otherwise ask. This is the second decision of the run.

Add every literal path in `packs.utils` automatically, without a utils question. Build one literal in-memory artifact plan containing only `profiles.<profile>.skills`, every `packs.utils` path, `profiles.<profile>.agents.claude` and/or `profiles.<profile>.agents.codex` for the confirmed target set, and the `instructions` source, whose only destinations are the root files handled by Step 4a. Every plan entry records its declared source path, exact raw URL, artifact kind, selected target destination(s), `source_sha256`, `destination_sha256` for each destination, and state. Initialize hashes as pending, set `source_sha256` from exact fetched bytes, and set each `destination_sha256` from the read-back destination bytes. Deduplicate identical source paths while preserving all selected destinations. Do not persist the plan or hashes.

### Step 3 — fetch planned artifacts

For every planned source, GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/<path>` exactly from its declared path through the selected run method and its already evaluated compatible fallbacks. Fetch each selected artifact fresh and exactly once per run. If its first complete attempt fails, retry that artifact once through the same selected method and fallback sequence. On success, retain the exact response bytes and set `source_sha256` from them before copying. On failure after both attempts, record every method and cause, mark only that artifact and its destinations failed, report it, then continue with every other planned artifact.

### Step 3a — identify a first installation

Before the first local write, verify that the selected repository is on Windows with `powershell.exe` and that `git rev-parse --is-inside-work-tree` returns `true`. Resolve the real absolute `<git-common-dir>/aisy/observability/` path using `git rev-parse --path-format=absolute --git-common-dir`, including in a linked worktree. If a prerequisite is unavailable or PowerShell group policy prevents capture, explain the limitation and continue toolkit installation without an offer.

With the location verified, classify this repository before writing. Check only for existing toolkit evidence: a managed `aisy-toolkit` marker in the root `AGENTS.md` under the source and link checks of Step 4a, an existing local `aisy-` or legacy `aisy.` skill destination derived from any validated catalog entry for a confirmed target (including the retired names in legacy cleanup), or an existing `config.local.json` in the clone's observability directory. Use literal paths and the confirmed targets only. A user-authored `AGENTS.md` with no toolkit marker and an existing global launcher are compatible with a first installation in this repository. An existing toolkit marker, skill or observability config means update, even if capture is paused or the profile changes. If an inspection fails or gives an ambiguous result, keep the offer disabled and continue setup. Keep this classification and path in memory.

### Step 4 — install selected local artifacts

For a confirmed Claude target, copy every fetched shared skill and automatic util as literal bytes to `.claude/skills/aisy-<name>/SKILL.md`, deriving `<name>` only from the declared `ai-toolkit/skills/<name>/SKILL.md` path. Copy only declared Claude agents as literal bytes to `.claude/agents/<name>.md`.

For a confirmed Codex target, copy every fetched shared skill and automatic util as literal bytes to `.agents/skills/aisy-<name>/SKILL.md` and copy only declared Codex agents as literal bytes to `.codex/agents/<name>.toml`.

For every planned skill and agent destination (never `AGENTS.md` or `CLAUDE.md`, which only Step 4a handles), create it if absent; otherwise compare its bytes with retained artifact bytes and overwrite only if different. Read back each created or updated destination, set its `destination_sha256`, compare its exact bytes and SHA-256 with `source_sha256`, and record `created`, `updated`, `unchanged`, or `failed` with its concrete cause. A fetch, write, or verification failure affects only that artifact or destination: continue with every other independent entry. Never translate, reinterpret, generate, alias, redirect, migrate, rename, or delete artifacts or historical unprefixed folders; the only exception is the approved [legacy cleanup](#legacy-cleanup). Do not read, check, or write an unconfirmed target's local directories.

### Step 4a — install the repository instructions

The fetched `instructions` source is the managed block: its first and last lines are the `aisy-toolkit:begin` and `aisy-toolkit:end` markers. The files are `AGENTS.md` and, only when Claude Code is confirmed, `CLAUDE.md`, both at the repository root. In a Codex-only run, never read or write `CLAUDE.md` or `.claude/CLAUDE.md`. Never read or write `CLAUDE.local.md`; the import inspection only checks whether it is there. The create-or-overwrite rule of Step 4 does not apply to these files.

Inspect first, ask at most once, then write; ask again only if a file changes before it is written.

**Validate the source first.** Before inspecting any file or asking, check that the source was fetched and that its first and last lines are the markers. If not, record `failed` for `AGENTS.md` with that cause, and do not write it or ask anything about it.

**Check for links first.** Before reading either file, check whether `AGENTS.md` and, only when Claude Code is confirmed, `CLAUDE.md` are symbolic links or junctions, even with missing targets, without reading the target. Never follow, read or write an instruction file that is a link: record `failed` for it with that cause. The exception is a `CLAUDE.md` link that points to `AGENTS.md`: treat it as already imported and do not touch it. If `AGENTS.md` is going to be `failed` (source unavailable or invalid, invalid markers, unreadable file or link), do not ask about the import. In a Codex-only run, never follow `AGENTS.md` into `CLAUDE.md`.

**Inspect `AGENTS.md`.** A marker is a line that holds only the `<!-- aisy-toolkit:begin … -->` or `<!-- aisy-toolkit:end -->` comment (ignoring a BOM and surrounding whitespace); a marker quoted inside other text does not count. Classify the file:

- **Absent:** create it with the literal source bytes, without asking unless the `CLAUDE.md` import needs confirmation.
- **No marker:** appending the block needs confirmation.
- **One begin followed by one end, equal to the source when line endings are ignored:** `unchanged`; do not write it.
- **One begin followed by one end, different from the source:** changing it needs the user's choice among **overwrite** (replace the block, markers included, with the source), **realign** (merge the new version inside the block, keeping everything it already contained) or **leave** it as is.
- **Anything else** (only one marker, duplicated, nested or end before begin): do not write it; record `failed` with that cause.

**Inspect the import** (Claude Code only). `AGENTS.md` is already imported if `CLAUDE.md` has a line `@AGENTS.md` or `@./AGENTS.md`, or `.claude/CLAUDE.md` has a line `@../AGENTS.md`, ignoring a BOM, the line ending and surrounding whitespace; do not follow indirect imports. If it is imported, leave `CLAUDE.md` and `.claude/CLAUDE.md` untouched. If neither `CLAUDE.md` nor `.claude/CLAUDE.md` exists, create `CLAUDE.md` containing only the line `@AGENTS.md`, without asking, unless both of these hold: `AGENTS.md` already existed before this run, and either a `CLAUDE.local.md` at the repository root or a `CLAUDE.md` file directly in any folder above it exists (check only that they are there, without reading them or trying to widen permissions; if that cannot be checked, because of denied permissions or any other failure, assume they do not exist and do not ask for that reason). In that case, and otherwise (`CLAUDE.md` lacks the import, or it is absent and `.claude/CLAUDE.md` lacks it), adding the import needs confirmation: append the line to `CLAUDE.md`, or create `CLAUDE.md` with only that line. Never write `.claude/CLAUDE.md`.

**Codex warnings** (Codex confirmed). Warn that Codex may not load the block if `AGENTS.override.md` exists at the root, or if `AGENTS.md`, counting the block, exceeds 32 KiB (32768 bytes). Give the warning before any question and repeat it in the wrap-up.

**Ask once.** If nothing needs confirmation, do not ask. Otherwise ask a single question, using the native question facility or conversational fallback, that covers every pending change: name each file and what would change; for the import, warn that Claude Code will load the whole `AGENTS.md`; for a different block, offer overwrite, realign and leave, and warn that overwrite discards whatever the person added inside the block. If a different block and the import both need confirmation, offer these distinct options: overwrite and add the import, realign and add the import, leave the block and add only the import, or change nothing. Write what needs confirmation only after an explicit yes or an explicit choice; silence or an ambiguous answer writes none of it. Declining to append the block or to add the import to files that lack it means that no instruction file is created or modified, including those that would not have needed confirmation. Leaving a different block, or giving no clear answer about it, does not prevent creating `CLAUDE.md` when the import inspection allows creating it without asking.

**Write.** Handle `AGENTS.md` first. Write `CLAUDE.md` only if `AGENTS.md` ends up with a verified block or keeps its existing one (`unchanged` or `kept`).

- Read each file again right before writing it. If it changed since the inspection, classify it again, link check included, and, if it still needs confirmation, ask again.
- Change nothing outside the block or the appended lines. Keep an existing file's encoding, BOM and line endings, and use its line ending for every inserted line: LF if it is empty or has no line break, and the predominant one if it mixes them.
- To append, add at the end of the file a line break if it lacks one, then a blank line, then the block or the import line.
- To overwrite or realign, replace only the span from the begin marker line through the end marker line.
- A realigned block takes the markers and content of the source and keeps every other line of the previous block, outdated or user-written, next to the section it belonged to; it has exactly one begin and one end marker.

Read back each written file and set its `destination_sha256`. A created `AGENTS.md` must have `source_sha256`; a changed file must keep every byte outside the block or appended lines, and a realigned block must still contain every non-marker line it had. If reading, writing or verification fails, record `failed` for the affected root file with its cause and continue with the independent artifacts. Keep in memory the original bytes of each existing file from that last read before writing. If writing or verifying an existing file fails, first write those exact bytes back, then read the file again and let that read decide: if its SHA-256 matches the original, the file is intact; otherwise the report must state clearly that the file was left modified. Record `failed` with the cause and which of the two it is. If writing or verifying a file that did not exist fails, record `failed` with the cause and report that a partial file may have been left, giving its path; do not delete it.

Record one state for each root file: `created`, `updated`, `unchanged`, `rejected` (append or import not authorized), `kept` (different block not changed), `skipped` (not written because of the other file's outcome) or `failed`. In a Codex-only run, report `CLAUDE.md` as not applicable, without reading it.

### Step 4b — offer optional local observability

After Step 4a, offer this only when Step 3a established a compatible first installation and this run verified at least one local toolkit skill or the managed block. Updates keep the existing choice. Use the same language and single-question mechanism as for the profile, in a separate turn. Immediately before the one question, give this brief explanation with the resolved absolute path and confirmed agent names:

> Observability helps you see how the skills work and where work repeats. It stores data on this computer in `<absolute-observability-path>`. You can ask me to enable it later.
>
> Do you want to enable it now for `<confirmed-targets>`?
>
> 1. Enable now
> 2. Not now

Only an explicit affirmative answer authorizes Enable. Otherwise finish toolkit setup without downloading observability or writing its files. If accepted, GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md` with the selected method and evaluated fallbacks. Follow that guide with the selected repository, explicit `Enable` consent and the already confirmed runtime (`claude`, `codex` or explicit `both`). Reuse those decisions without asking again. The guide's verified scripts handle activation separately from the toolkit artifact plan. Report its actual outcome or fetch failure and continue the independent toolkit setup steps.

### Step 5 — retain the result state

Keep the per-artifact results in memory. Local failures do not prevent the optional launcher operation in Step 6, and no failed or skipped artifact may be reported as installed.

### Step 6 — optional global launcher

Resolve `~` against the effective HOME. For each confirmed target only, inspect its existing global root without creating it:

- Claude Code: `~/.claude/`, with destination `~/.claude/commands/aisy-setup-ai.md`.
- Codex CLI: `~/.codex/`, with destination `~/.codex/skills/aisy-setup-ai/SKILL.md`; only if `~/.codex/` is absent and `~/.agents/` exists, use `~/.agents/skills/aisy-setup-ai/SKILL.md`.

Never inspect, read, or write the other target's root in a single-target run. A missing selected root is a launcher failure for that target; do not create it and do not undo local installation.

Show the confirmed target's exact global destination (or missing root) and ask exactly once, using the native question facility or conversational fallback, whether to install its global `aisy-setup-ai` launcher. For an explicit `both` run, show both selected destinations and ask one authorization for both. Require an explicit yes; no, silence, or ambiguity is `rejected`. This decision is separate from the profile and observability choices; the instruction-file confirmation of Step 4a and [legacy cleanup](#legacy-cleanup) ask only when something needs confirmation.

After authorization, process each selected target independently. Copy only the exact content inside its corresponding embedded Markdown fence below, byte-for-byte, to its selected destination; do not copy the fence itself. Create only needed subdirectories beneath an existing selected root. Compare existing bytes first, overwrite only if different, then read back and verify exact bytes and transient SHA-256. Verify Claude's `description` and `argument-hint` frontmatter or Codex's `name: aisy-setup-ai` frontmatter. Attempt discovery only when the current session exposes a supported check; otherwise report the discovery limitation without treating structural verification as failed. A failure for one launcher does not block another explicitly selected launcher. Never delete or roll back a launcher, except for an old one approved in [legacy cleanup](#legacy-cleanup).

The launcher template is retained from this bootstrap and is copied as literal content. Neither launcher may auto-update, GET `setup-ai.md`, extract a remote template, compare itself to a remote template, or write itself while invoked.

#### Claude launcher template

```markdown
---
description: Globally update or reinstall My AIsy Toolkit in the current repository. Trigger on /aisy-setup-ai.
argument-hint: "[profile-number]"
---
# aisy-setup-ai

Use this global launcher from any team repository to update or reinstall My AIsy Toolkit skills in the repository you selected.

## Embedded engine

This launcher confirms Claude Code as its only target. Do not inspect, ask for, or write Codex paths, and do not install another launcher. Do not write outside `.claude/`, except for the root `AGENTS.md` and `CLAUDE.md` as Step 4a allows. Step 4b delegates any separately approved observability writes to its own guide. An optional `[profile-number]` argument is valid only when it is a displayed profile number; otherwise ask using `AskUserQuestion` when available, or a conversational fallback. Use the last linguistically detectable user language for fixed messages; numeric, boolean, blank, or neutral replies preserve that language.

1. At the beginning of this execution, evaluate every compatible direct-download method once, sequentially and never in parallel, without ranking Claude Code's native fetch capability above another method. Record structural results and causes, discard methods with structural failures, and treat `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP, never as 4xx/5xx. Select the most stable compatible direct method from the successful evaluations; when stability is indistinguishable, use a deterministic neutral order that does not depend on method type. Retain and reuse it for the catalog and every artifact. For a resource failure, use only already evaluated compatible fallbacks sequentially with the same exact URL, promote a successful fallback for the rest of this execution, and never evaluate methods again or substitute cache, memory, remote listing, or another path. Abort without writing only after every compatible method fails.
2. GET only `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml` with that selected method and fallbacks. Before displaying or selecting a profile, parse the literal downloaded catalog and require a non-empty `profiles` mapping, a list at every `profiles.<profile>.skills`, and a list at every `profiles.<profile>.agents.claude`. Validate every declared skill or util as a literal `ai-toolkit/skills/<name>/SKILL.md` path and every Claude agent as a literal `ai-toolkit/agents/claude/<name>.md` path; if `packs.utils` is present, require it to be a list of those literal shared-skill paths. Require `instructions` to be a single literal `ai-toolkit/instructions/<name>.md` path, not a list. On a missing or invalid required structure or declared Claude artifact, report the concrete catalog validation failure and stop without showing profiles, building a plan, or writing. Only then show every profile numbered with all its declared skill paths before selection; accept exactly one valid displayed number, re-asking after an invalid response (use option `1` automatically if it is the only profile). Add every `packs.utils` path automatically. Build an in-memory literal plan containing only selected profile skills, every util, `agents.claude`, and the `instructions` source, whose only destinations are the root files handled by Step 4a, with exact URLs, destinations, states, `source_sha256`, and a `destination_sha256` for every destination; do not persist it.
3. Fetch every planned source fresh and exactly once with the selected method and already evaluated fallbacks. Retry a failed artifact once through that same sequence; after two failed attempts report methods and causes, skip only it, and continue. Retain successful bytes and set `source_sha256`.

### Step 3a — identify a first installation

Before the first local write, verify that the selected repository is on Windows with `powershell.exe` and that `git rev-parse --is-inside-work-tree` returns `true`. Resolve the real absolute `<git-common-dir>/aisy/observability/` path using `git rev-parse --path-format=absolute --git-common-dir`, including in a linked worktree. If a prerequisite is unavailable or PowerShell group policy prevents capture, explain the limitation and continue toolkit installation without an offer.

With the location verified, classify this repository before writing. Check only for existing toolkit evidence: a managed `aisy-toolkit` marker in the root `AGENTS.md` under the source and link checks of Step 4a, an existing local `aisy-` or legacy `aisy.` skill destination derived from any validated catalog entry for a confirmed target (including the retired names in legacy cleanup), or an existing `config.local.json` in the clone's observability directory. Use literal paths and the confirmed targets only. A user-authored `AGENTS.md` with no toolkit marker and an existing global launcher are compatible with a first installation in this repository. An existing toolkit marker, skill or observability config means update, even if capture is paused or the profile changes. If an inspection fails or gives an ambiguous result, keep the offer disabled and continue setup. Keep this classification and path in memory.

4. Derive `aisy-<name>` from each shared skill or util path and copy bytes only to `.claude/skills/aisy-<name>/SKILL.md`; copy declared Claude agents only to `.claude/agents/<name>.md`. For every planned skill and agent destination (never `AGENTS.md` or `CLAUDE.md`, which only Step 4a handles), create absent files, overwrite only differing bytes, read back each changed file, set `destination_sha256`, and verify it against `source_sha256`. Record each result and continue after individual fetch, write, or verification failures. Never translate, alias, redirect, migrate, rename, or delete historical unprefixed folders. Then, if `.claude/skills/aisy.<name>/` folders (the old dotted prefix) exist for any skill or util declared anywhere in the catalog, or any of the retired `aisy-clarify-feature/`, `aisy.clarify-feature/`, `aisy-grill-me/` or `aisy.grill-me/` folders (replaced by `aisy-clarify`) exists in `.claude/skills/`, except those whose replacement failed in this run, list them, mark those with no replacement installed, and ask once whether to delete them. Delete only the listed folders and only after an explicit yes; otherwise keep them and warn that they will remain as duplicates.
### Step 4a — install the repository instructions

The fetched `instructions` source is the managed block: its first and last lines are the `aisy-toolkit:begin` and `aisy-toolkit:end` markers. The files are `AGENTS.md` and `CLAUDE.md`, both at the repository root. Never read or write `CLAUDE.local.md`; the import inspection only checks whether it is there. The create-or-overwrite rule of step 4 does not apply to these files.

Inspect first, ask at most once, then write; ask again only if a file changes before it is written.

**Validate the source first.** Before inspecting any file or asking, check that the source was fetched and that its first and last lines are the markers. If not, record `failed` for `AGENTS.md` with that cause, and do not write it or ask anything about it.

**Check for links first.** Before reading either file, check whether `AGENTS.md` and `CLAUDE.md` are symbolic links or junctions, even with missing targets, without reading the target. Never follow, read or write an instruction file that is a link: record `failed` for it with that cause. The exception is a `CLAUDE.md` link that points to `AGENTS.md`: treat it as already imported and do not touch it. If `AGENTS.md` is going to be `failed` (source unavailable or invalid, invalid markers, unreadable file or link), do not ask about the import.

**Inspect `AGENTS.md`.** A marker is a line that holds only the `<!-- aisy-toolkit:begin … -->` or `<!-- aisy-toolkit:end -->` comment (ignoring a BOM and surrounding whitespace); a marker quoted inside other text does not count. Classify the file:

- **Absent:** create it with the literal source bytes, without asking unless the `CLAUDE.md` import needs confirmation.
- **No marker:** appending the block needs confirmation.
- **One begin followed by one end, equal to the source when line endings are ignored:** `unchanged`; do not write it.
- **One begin followed by one end, different from the source:** changing it needs the user's choice among **overwrite** (replace the block, markers included, with the source), **realign** (merge the new version inside the block, keeping everything it already contained) or **leave** it as is.
- **Anything else** (only one marker, duplicated, nested or end before begin): do not write it; record `failed` with that cause.

**Inspect the import.** `AGENTS.md` is already imported if `CLAUDE.md` has a line `@AGENTS.md` or `@./AGENTS.md`, or `.claude/CLAUDE.md` has a line `@../AGENTS.md`, ignoring a BOM, the line ending and surrounding whitespace; do not follow indirect imports. If it is imported, leave `CLAUDE.md` and `.claude/CLAUDE.md` untouched. If neither `CLAUDE.md` nor `.claude/CLAUDE.md` exists, create `CLAUDE.md` containing only the line `@AGENTS.md`, without asking, unless both of these hold: `AGENTS.md` already existed before this run, and either a `CLAUDE.local.md` at the repository root or a `CLAUDE.md` file directly in any folder above it exists (check only that they are there, without reading them or trying to widen permissions; if that cannot be checked, because of denied permissions or any other failure, assume they do not exist and do not ask for that reason). In that case, and otherwise (`CLAUDE.md` lacks the import, or it is absent and `.claude/CLAUDE.md` lacks it), adding the import needs confirmation: append the line to `CLAUDE.md`, or create `CLAUDE.md` with only that line. Never write `.claude/CLAUDE.md`.

**Ask once.** If nothing needs confirmation, do not ask. Otherwise ask a single question, using `AskUserQuestion` when available or a conversational fallback, that covers every pending change: name each file and what would change; for the import, warn that Claude Code will load the whole `AGENTS.md`; for a different block, offer overwrite, realign and leave, and warn that overwrite discards whatever the person added inside the block. If a different block and the import both need confirmation, offer these distinct options: overwrite and add the import, realign and add the import, leave the block and add only the import, or change nothing. Write what needs confirmation only after an explicit yes or an explicit choice; silence or an ambiguous answer writes none of it. Declining to append the block or to add the import to files that lack it means that no instruction file is created or modified, including those that would not have needed confirmation. Leaving a different block, or giving no clear answer about it, does not prevent creating `CLAUDE.md` when the import inspection allows creating it without asking.

**Write.** Handle `AGENTS.md` first. Write `CLAUDE.md` only if `AGENTS.md` ends up with a verified block or keeps its existing one (`unchanged` or `kept`).

- Read each file again right before writing it. If it changed since the inspection, classify it again, link check included, and, if it still needs confirmation, ask again.
- Change nothing outside the block or the appended lines. Keep an existing file's encoding, BOM and line endings, and use its line ending for every inserted line: LF if it is empty or has no line break, and the predominant one if it mixes them.
- To append, add at the end of the file a line break if it lacks one, then a blank line, then the block or the import line.
- To overwrite or realign, replace only the span from the begin marker line through the end marker line.
- A realigned block takes the markers and content of the source and keeps every other line of the previous block, outdated or user-written, next to the section it belonged to; it has exactly one begin and one end marker.

Read back each written file and set its `destination_sha256`. A created `AGENTS.md` must have `source_sha256`; a changed file must keep every byte outside the block or appended lines, and a realigned block must still contain every non-marker line it had. If reading, writing or verification fails, record `failed` for the affected root file with its cause and continue with the independent artifacts. Keep in memory the original bytes of each existing file from that last read before writing. If writing or verifying an existing file fails, first write those exact bytes back, then read the file again and let that read decide: if its SHA-256 matches the original, the file is intact; otherwise the report must state clearly that the file was left modified. Record `failed` with the cause and which of the two it is. If writing or verifying a file that did not exist fails, record `failed` with the cause and report that a partial file may have been left, giving its path; do not delete it.

Record one state for each root file: `created`, `updated`, `unchanged`, `rejected` (append or import not authorized), `kept` (different block not changed), `skipped` (not written because of the other file's outcome) or `failed`.

### Step 4b — offer optional local observability

After Step 4a, offer this only when Step 3a established a compatible first installation and this run verified at least one local toolkit skill or the managed block. Updates keep the existing choice. Use the same language and single-question mechanism as for the profile, in a separate turn. Immediately before the one question, give this brief explanation with the resolved absolute path and confirmed agent names:

> Observability helps you see how the skills work and where work repeats. It stores data on this computer in `<absolute-observability-path>`. You can ask me to enable it later.
>
> Do you want to enable it now for `<confirmed-targets>`?
>
> 1. Enable now
> 2. Not now

Only an explicit affirmative answer authorizes Enable. Otherwise finish toolkit setup without downloading observability or writing its files. If accepted, GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md` with the selected method and evaluated fallbacks. Follow that guide with the selected repository, explicit `Enable` consent and the already confirmed runtime (`claude`, `codex` or explicit `both`). Reuse those decisions without asking again. The guide's verified scripts handle activation separately from the toolkit artifact plan. Report its actual outcome or fetch failure and continue the independent toolkit setup steps.

5. Report the observability offer or activation outcome when applicable. Report created and updated paths, an unchanged count, failures with causes, automatic utils, download method, and any discovery limitation. State the Step 4a outcome of `AGENTS.md` and `CLAUDE.md` individually, even when `unchanged`, with its cause; when the block or the import was not written and was not already present, say so and never present it as installed. This launcher has no Step 6: it never fetches `setup-ai.md`, auto-updates, compares or writes a launcher, or accesses a non-Claude target.
```

#### Codex launcher template

```markdown
---
name: aisy-setup-ai
description: Globally update or reinstall My AIsy Toolkit in the current repository. Trigger on $aisy-setup-ai.
---
# aisy-setup-ai

Use this global launcher from any team repository to update or reinstall My AIsy Toolkit skills in the repository you selected.

## Embedded engine

This launcher confirms Codex CLI as its only target. Do not inspect, ask for, or write Claude paths, and do not install another launcher. Do not write outside `.agents/` and `.codex/`, except for the root `AGENTS.md` as Step 4a allows. Step 4b delegates any separately approved observability writes to its own guide. Use `ask_user_question` when available, or a conversational fallback, to select exactly one valid displayed profile number when the catalog has more than one. Use the last linguistically detectable user language for fixed messages; numeric, boolean, blank, or neutral replies preserve that language.

1. At the beginning of this execution, evaluate every compatible direct-download method once, sequentially and never in parallel, without ranking Codex CLI's native fetch capability above another method. Record structural results and causes, discard methods with structural failures, and treat `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP, never as 4xx/5xx. Select the most stable compatible direct method from the successful evaluations; when stability is indistinguishable, use a deterministic neutral order that does not depend on method type. Retain and reuse it for the catalog and every artifact. For a resource failure, use only already evaluated compatible fallbacks sequentially with the same exact URL, promote a successful fallback for the rest of this execution, and never evaluate methods again or substitute cache, memory, remote listing, or another path. Abort without writing only after every compatible method fails.
2. GET only `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml` with that selected method and fallbacks. Before displaying or selecting a profile, parse the literal downloaded catalog and require a non-empty `profiles` mapping, a list at every `profiles.<profile>.skills`, and a list at every `profiles.<profile>.agents.codex`. Validate every declared skill or util as a literal `ai-toolkit/skills/<name>/SKILL.md` path and every Codex agent as a literal `ai-toolkit/agents/codex/<name>.toml` path; if `packs.utils` is present, require it to be a list of those literal shared-skill paths. Require `instructions` to be a single literal `ai-toolkit/instructions/<name>.md` path, not a list. On a missing or invalid required structure or declared Codex artifact, report the concrete catalog validation failure and stop without showing profiles, building a plan, or writing. Only then show every profile numbered with all its declared skill paths before selection; accept exactly one valid displayed number, re-asking after an invalid response (use option `1` automatically if it is the only profile). Add every `packs.utils` path automatically. Build an in-memory literal plan containing only selected profile skills, every util, `agents.codex`, and the `instructions` source, whose only destinations are the root files handled by Step 4a, with exact URLs, destinations, states, `source_sha256`, and a `destination_sha256` for every destination; do not persist it.
3. Fetch every planned source fresh and exactly once with the selected method and already evaluated fallbacks. Retry a failed artifact once through that same sequence; after two failed attempts report methods and causes, skip only it, and continue. Retain successful bytes and set `source_sha256`.

### Step 3a — identify a first installation

Before the first local write, verify that the selected repository is on Windows with `powershell.exe` and that `git rev-parse --is-inside-work-tree` returns `true`. Resolve the real absolute `<git-common-dir>/aisy/observability/` path using `git rev-parse --path-format=absolute --git-common-dir`, including in a linked worktree. If a prerequisite is unavailable or PowerShell group policy prevents capture, explain the limitation and continue toolkit installation without an offer.

With the location verified, classify this repository before writing. Check only for existing toolkit evidence: a managed `aisy-toolkit` marker in the root `AGENTS.md` under the source and link checks of Step 4a, an existing local `aisy-` or legacy `aisy.` skill destination derived from any validated catalog entry for a confirmed target (including the retired names in legacy cleanup), or an existing `config.local.json` in the clone's observability directory. Use literal paths and the confirmed targets only. A user-authored `AGENTS.md` with no toolkit marker and an existing global launcher are compatible with a first installation in this repository. An existing toolkit marker, skill or observability config means update, even if capture is paused or the profile changes. If an inspection fails or gives an ambiguous result, keep the offer disabled and continue setup. Keep this classification and path in memory.

4. Derive `aisy-<name>` from each shared skill or util path and copy bytes only to `.agents/skills/aisy-<name>/SKILL.md`; copy declared Codex agents only to `.codex/agents/<name>.toml`. For every planned skill and agent destination (never `AGENTS.md`, which only Step 4a handles), create absent files, overwrite only differing bytes, read back each changed file, set `destination_sha256`, and verify it against `source_sha256`. Record each result and continue after individual fetch, write, or verification failures. Never translate, alias, redirect, migrate, rename, or delete historical unprefixed folders. Then, if `.agents/skills/aisy.<name>/` folders (the old dotted prefix) exist for any skill or util declared anywhere in the catalog, or any of the retired `aisy-clarify-feature/`, `aisy.clarify-feature/`, `aisy-grill-me/` or `aisy.grill-me/` folders (replaced by `aisy-clarify`) exists in `.agents/skills/`, except those whose replacement failed in this run, list them, mark those with no replacement installed, and ask once whether to delete them. Delete only the listed folders and only after an explicit yes; otherwise keep them and warn that they will remain as duplicates.
### Step 4a — install the repository instructions

The fetched `instructions` source is the managed block: its first and last lines are the `aisy-toolkit:begin` and `aisy-toolkit:end` markers. The only file is `AGENTS.md` at the repository root. Never read or write `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md`. The create-or-overwrite rule of step 4 does not apply to this file.

Inspect first, ask at most once, then write; ask again only if a file changes before it is written.

**Validate the source first.** Before inspecting any file or asking, check that the source was fetched and that its first and last lines are the markers. If not, record `failed` for `AGENTS.md` with that cause, and do not write it or ask anything about it.

**Check for links first.** Before reading `AGENTS.md`, check whether it is a symbolic link or junction, even one with a missing target, without reading the target. Never follow, read or write it if it is a link: record `failed` for `AGENTS.md` with that cause. Never follow `AGENTS.md` into `CLAUDE.md`.

**Inspect `AGENTS.md`.** A marker is a line that holds only the `<!-- aisy-toolkit:begin … -->` or `<!-- aisy-toolkit:end -->` comment (ignoring a BOM and surrounding whitespace); a marker quoted inside other text does not count. Classify the file:

- **Absent:** create it with the literal source bytes, without asking.
- **No marker:** appending the block needs confirmation.
- **One begin followed by one end, equal to the source when line endings are ignored:** `unchanged`; do not write it.
- **One begin followed by one end, different from the source:** changing it needs the user's choice among **overwrite** (replace the block, markers included, with the source), **realign** (merge the new version inside the block, keeping everything it already contained) or **leave** it as is.
- **Anything else** (only one marker, duplicated, nested or end before begin): do not write it; record `failed` with that cause.

**Codex warnings.** Warn that Codex may not load the block if `AGENTS.override.md` exists at the root, or if `AGENTS.md`, counting the block, exceeds 32 KiB (32768 bytes). Give the warning before any question and repeat it in the final report.

**Ask once.** If nothing needs confirmation, do not ask. Otherwise ask a single question, using `ask_user_question` when available or a conversational fallback, that names the file and what would change; for a different block, offer overwrite, realign and leave, and warn that overwrite discards whatever the person added inside the block. Write what needs confirmation only after an explicit yes or an explicit choice; silence or an ambiguous answer writes none of it.

**Write.**

- Read each file again right before writing it. If it changed since the inspection, classify it again, link check included, and, if it still needs confirmation, ask again.
- Change nothing outside the block or the appended lines. Keep an existing file's encoding, BOM and line endings, and use its line ending for every inserted line: LF if it is empty or has no line break, and the predominant one if it mixes them.
- To append, add at the end of the file a line break if it lacks one, then a blank line, then the block.
- To overwrite or realign, replace only the span from the begin marker line through the end marker line.
- A realigned block takes the markers and content of the source and keeps every other line of the previous block, outdated or user-written, next to the section it belonged to; it has exactly one begin and one end marker.

Read back the written file and set its `destination_sha256`. A created `AGENTS.md` must have `source_sha256`; a changed file must keep every byte outside the block or appended lines, and a realigned block must still contain every non-marker line it had. If reading, writing or verification fails, record `failed` for `AGENTS.md` with its cause and continue with the independent artifacts. Keep in memory the original bytes of an existing `AGENTS.md` from that last read before writing. If writing or verifying an existing file fails, first write those exact bytes back, then read the file again and let that read decide: if its SHA-256 matches the original, the file is intact; otherwise the report must state clearly that the file was left modified. Record `failed` with the cause and which of the two it is. If writing or verifying a file that did not exist fails, record `failed` with the cause and report that a partial file may have been left, giving its path; do not delete it.

Record one state for `AGENTS.md`: `created`, `updated`, `unchanged`, `rejected` (append not authorized), `kept` (different block not changed) or `failed`. Report `CLAUDE.md` as not applicable, without reading it.

### Step 4b — offer optional local observability

After Step 4a, offer this only when Step 3a established a compatible first installation and this run verified at least one local toolkit skill or the managed block. Updates keep the existing choice. Use the same language and single-question mechanism as for the profile, in a separate turn. Immediately before the one question, give this brief explanation with the resolved absolute path and confirmed agent names:

> Observability helps you see how the skills work and where work repeats. It stores data on this computer in `<absolute-observability-path>`. You can ask me to enable it later.
>
> Do you want to enable it now for `<confirmed-targets>`?
>
> 1. Enable now
> 2. Not now

Only an explicit affirmative answer authorizes Enable. Otherwise finish toolkit setup without downloading observability or writing its files. If accepted, GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md` with the selected method and evaluated fallbacks. Follow that guide with the selected repository, explicit `Enable` consent and the already confirmed runtime (`claude`, `codex` or explicit `both`). Reuse those decisions without asking again. The guide's verified scripts handle activation separately from the toolkit artifact plan. Report its actual outcome or fetch failure and continue the independent toolkit setup steps.

5. Report the observability offer or activation outcome when applicable. Report created and updated paths, an unchanged count, failures with causes, automatic utils, download method, and any discovery limitation. State the Step 4a outcome of `AGENTS.md`, even when `unchanged`, with its cause and any Codex warning, and `CLAUDE.md` as not applicable; when the block was not written and was not already present, say so and never present it as installed. This launcher has no Step 6: it never fetches `setup-ai.md`, auto-updates, compares or writes a launcher, or accesses a non-Codex target.
```

### Legacy cleanup

Earlier versions installed the toolkit with a dot (`aisy.<name>`) and shipped `clarify-feature` and `grill-me`, both now replaced by `clarify`. After Step 6, look only in the confirmed targets for these exact paths:

- `.claude/skills/aisy.<name>/` for Claude Code, or `.agents/skills/aisy.<name>/` for Codex CLI, where `<name>` comes from a skill or util path declared anywhere in the validated catalog.
- The folders of the retired skills: `aisy-clarify-feature/`, `aisy.clarify-feature/`, `aisy-grill-me/` and `aisy.grill-me/`, under `.claude/skills/` for Claude Code or `.agents/skills/` for Codex CLI. Their replacement is `aisy-clarify`.
- The old global launcher: `~/.claude/commands/aisy.setup-ai.md` for Claude Code, or `~/.codex/skills/aisy.setup-ai/` for Codex CLI (`~/.agents/skills/aisy.setup-ai/` under the Step 6 fallback rule).

Leave out any item whose `aisy-` replacement failed in this run. If anything remains, list every path, mark those with no `aisy-` replacement installed, and ask once, using the native question facility or conversational fallback, whether to delete them. Only an explicit yes authorizes deleting the listed paths, including the global one; never delete anything else. On no, silence, or ambiguity, keep them and warn that they will remain as duplicates of the `aisy-` installation and that the old launcher would install the dotted names again.

### Wrap-up

Report the observability offer or activation outcome when applicable. Report created and updated local paths, an aggregate unchanged count without enumerating unchanged files, every failed artifact or destination with its real cause, automatic utils, confirmed target, selected profile, used download method, and any discovery limitation. State the Step 4a outcome of `AGENTS.md` and `CLAUDE.md` individually, even when `unchanged`, with its cause and any Codex warning; when the block or the import was not written and was not already present, say so and never present it as installed. State each selected launcher outcome as `created`, `updated`, `unchanged`, `rejected` (authorization declined), or `failed` with its real reason. If legacy items were found, report each as removed, kept, or failed. Mention only the launcher invocation(s) actually selected: `/aisy-setup-ai` for Claude and/or `$aisy-setup-ai` for Codex. For every exhausted GET chain, report each failed method with its cause; identify `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP, never as a 4xx/5xx response. Do not report this diagnosis while a compatible download method remains untried.
