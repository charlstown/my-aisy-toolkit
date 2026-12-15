# Set up My AIsy Toolkit on another platform (experimental)

Custom, project-level installation for an agent platform other than Claude Code or Codex CLI. `setup-ai.md` sends you here when the user chooses **Other (experimental)**. You can also fetch and follow this file directly:

```
Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-other.md
```

---

## Instructions for the agent

Run Steps 1–6 in order in the repository the user selected.

- Keep the catalog, downloaded bytes, SHA-256 values, candidate list and per-artifact results only in memory.
- The selected repository is the write boundary: write only to destinations that the platform documents inside it, and to the root `AGENTS.md` only as 4.5 allows. There is no global launcher.
- Report failures as they occur and continue with independent artifacts.

**Questions.** Use the platform's native question facility when it is available; otherwise ask conversationally and wait for an answer before any dependent step. Present one pending question at a time, with identifiable choices when appropriate, and say that the user can choose an option or answer in their own words. Use the language of the user's last linguistically detectable message (English if none exists). A numeric, boolean, blank or otherwise language-neutral reply preserves that language.

**Downloads.** If this run already evaluated the download methods (as `setup-ai.md` does), reuse that selection. Otherwise evaluate every compatible direct-download method once, sequentially and never in parallel, without ranking the native fetch capability above another method. Record each result and cause, discard methods with structural failures, and select the most stable remaining one (a deterministic neutral order if indistinguishable). Use it for every GET. If it fails for a resource, try only the already evaluated fallbacks, sequentially, with the same exact URL; a successful fallback becomes the preferred method. Treat `CRYPT_E_NO_REVOCATION_CHECK` as a fetch/schannel failure before HTTP, never as a 4xx/5xx response. Never substitute a cache, memory, a remote listing or another path.

### Step 1 — identify the platform

Ask the user which product to install for, in free text. Use any variant or version they already supplied. If installation requirements differ by variant or version and that information is missing, ask for it before proceeding with the affected candidates. Treat the product name as input for research, never as a path or command.

Consult the product's current official documentation for that variant, and keep the links for the preview and the report. Find:

- the project-level locations and the artifact kinds they accept;
- the required format, metadata and naming rules, including whether names may use `aisy-` and whether frontmatter `name` must match the directory;
- how an agent definition restricts the tools it may use;
- the documented discovery and invocation methods;
- whether the platform reads the repository's root `AGENTS.md` as project instructions.

Record each relevant capability as confirmed, unsupported or unknown.

### Step 2 — catalog, profile and candidates

GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml`. If every method fails, stop without writing.

Validate the downloaded catalog before showing anything:

- `profiles` is a non-empty mapping and every `profiles.<profile>.skills` is a list.
- Every declared skill or util path is a literal `ai-toolkit/skills/<name>/SKILL.md`. `packs.utils`, if present, is a list of those paths.
- Every `profiles.<profile>.agents.claude`, if present, is a list of literal `ai-toolkit/agents/claude/<name>.md` paths.
- `instructions` is a single literal `ai-toolkit/instructions/<name>.md` path, not a list.

If validation fails, report the concrete cause and stop without writing. Otherwise show every profile as a numbered option with its skill paths, and ask for exactly one displayed number (if there is only one profile, select it).

Build the candidate list: the profile's skills, every `packs.utils` path (added without asking) and the profile's agents.

- **Agents come only from `profiles.<profile>.agents.claude`.** Ignore `profiles.<profile>.agents.codex`.
- Use only paths declared in the catalog. Deduplicate identical paths.
- The `instructions` source is not a candidate: it is the managed block of 4.5.

Then check each candidate against the evidence from Step 1. Mark candidates whose kind is unsupported, or whose evidence is insufficient, as omitted and record why. If no candidate remains (for example, because the official sources are inaccessible), explain what could not be verified and stop without writing.

### Step 3 — fetch the candidates

GET `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/<path>` for each remaining candidate, and for the `instructions` source if 4.5 does not omit the block, fresh and exactly once. If the first complete attempt fails, retry that artifact once. Keep the exact response bytes and their SHA-256. After two failed attempts, record every method and cause, mark only that artifact failed and continue.

### Step 4 — decide what to install

#### 4.1 Disposition

Give each downloaded artifact exactly one:

- **Direct copy:** the exact source bytes already meet the documented requirements.
- **Verified adaptation:** the installed output changes only what a documented format, name or reference requirement demands.
- **Omission:** requirements or adaptation cannot be verified.

Preserve the artifact's purpose and permission constraints. Leave the distributed source untouched.

**Agent permissions.** The `tools` list in the Claude agent's frontmatter is the maximum the installed agent may do. If the destination cannot express a tool list that is equal or more restrictive, omit the agent.

#### 4.2 Adaptation rules

- Do not rewrite prose, delete paragraphs or rename tools without a documented destination requirement.
- If you rename a skill, map its source name to the destination name. Before the preview, search every adapted output, frontmatter included, for the source name of any renamed skill (its own too, and its `/` forms) and replace each occurrence with the mapped name. Direct copies stay unchanged.
- Record every transformation with its evidence: name mapping, format or metadata, invocation form, or delegation.
- Before the preview, compare each output with the source bytes. Every difference must belong to a recorded transformation; otherwise revert it or omit the artifact.
- Validate the adapted format and metadata with the tools available before writing.

#### 4.3 Destinations

- Resolve each path under the selected repository, following existing parent links or junctions. Omit the artifact if the effective path escapes the repository or cannot be verified.
- If several candidates propose the same destination, resolve the mapping with evidence or omit the conflicting ones.
- Identify existing files whose bytes differ from the planned output.

#### 4.4 References between skills

Record the references to other skills in direct copies and adaptations alike, and classify each one:

- **Required** to complete the skill: verify the expected name and a compatible artifact at an existing destination in the repository, or identify the candidate that will provide it. A reference written without the prefix, such as "Run the `product-spec` skill" in `aisy-constitution`, is satisfied by the corresponding installed artifact (`aisy-product-spec` or its mapped name). An existing file kept after the user denied overwriting counts only if its identity and compatibility can be verified. If a required reference cannot be satisfied, omit the dependent skill.
- **Optional** next action: if it has no available destination, keep the suggestion and list the reference as unavailable, with its reason, under the recommending artifact. This alone never disqualifies or changes a direct copy.

A name mapping never changes a direct copy: a candidate that needs a reference changed is an adaptation.

#### 4.5 Repository instructions

The `instructions` source is the managed block: its first and last lines are the `aisy-toolkit:begin` and `aisy-toolkit:end` markers. The only instruction file this route handles is `AGENTS.md` at the repository root: never read or write `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md`, and create no import or settings file for the block. The dispositions of 4.1, the adaptations of 4.2, the per-file overwrite permission of 5.2 and the create-or-overwrite rule of 5.3 do not apply to `AGENTS.md`; the path rules of 4.3 do.

**Require evidence.** Copy the block only if the current official documentation for that variant and version confirms that the platform reads the root `AGENTS.md` of this repository, with no other file or setting to create or change. The block is copied unadapted: omit it too if the platform would require changing it. When you omit it, do not read or write `AGENTS.md`, and state the cause in the preview and the report.

**Validate the source first.** Before inspecting `AGENTS.md` or asking, check that the source was fetched and that its first and last lines are the markers. If not, record `failed` for `AGENTS.md` with that cause, and do not write it or ask anything about it.

**Check for links first.** Before reading `AGENTS.md`, check whether it is a symbolic link or junction, even one with a missing target, without reading the target. Never follow, read or write it if it is a link: record `failed` for `AGENTS.md` with that cause. Never follow `AGENTS.md` into `CLAUDE.md`, and do not check or touch `CLAUDE.md`.

**Inspect `AGENTS.md`.** A marker is a line that holds only the `<!-- aisy-toolkit:begin … -->` or `<!-- aisy-toolkit:end -->` comment (ignoring a BOM and surrounding whitespace); a marker quoted inside other text does not count. Classify the file:

- **Absent:** create it with the literal source bytes, without asking.
- **No marker:** appending the block needs confirmation.
- **One begin followed by one end, equal to the source when line endings are ignored:** `unchanged`; do not write it.
- **One begin followed by one end, different from the source:** changing it needs the user's choice among **overwrite** (replace the block, markers included, with the source), **realign** (merge the new version inside the block, keeping everything it already contained) or **leave** it as is.
- **Anything else** (only one marker, duplicated, nested or end before begin): do not write it; record `failed` with that cause.

**Change only the block.**

- Change nothing outside the block or the appended lines. Keep an existing file's encoding, BOM and line endings, and use its line ending for every inserted line: LF if it is empty or has no line break, and the predominant one if it mixes them.
- To append, add at the end of the file a line break if it lacks one, then a blank line, then the block.
- To overwrite or realign, replace only the span from the begin marker line through the end marker line.
- A realigned block takes the markers and content of the source and keeps every other line of the previous block, outdated or user-written, next to the section it belonged to; it has exactly one begin and one end marker.

### Step 5 — preview, authorize and write

#### 5.1 Preview

Show the complete preview before writing any file:

- product, variant or version, official links, and discovery and invocation support (known or unknown);
- per candidate: source, proposed project-relative path, name, format, destination requirements, disposition and rationale;
- per adaptation: its recorded transformations and their evidence;
- per artifact: its unavailable optional references and why;
- for candidates that cannot be mapped: the missing details and the reason;
- for `AGENTS.md`: the source, the official evidence, its classification under 4.5 and the proposed change, or why the block is omitted.

#### 5.2 Conflicts

Before replacing a different file, show its path and ask for explicit permission to overwrite that file, one conflict at a time. If permission is denied, absent or unclear, keep the file and omit that candidate.

Recheck the effective path and existing bytes immediately before writing. If they changed since the preview or the approval, show the revised entry and ask again before any overwrite.

If the block needs confirmation under 4.5, ask a single question, separate from the file conflicts, that names `AGENTS.md` and what would change; for a different block, offer overwrite, realign and leave, and warn that overwrite discards whatever the person added inside the block. Write only after an explicit yes or an explicit choice; silence or an ambiguous answer writes nothing. The recheck above also applies to `AGENTS.md`: if it changed, classify it again and, if it still needs confirmation, ask again.

#### 5.3 Write and verify

- Write required destinations first and verify them (read them back) before writing their dependents.
- If a destination changes, is omitted or fails, reevaluate the references that point to it, omit only the artifacts whose required destinations can no longer be verified, update the optional-reference limitations, and show the revised preview entries before writing the affected artifacts.
- Create only the directories you need. Create absent files and overwrite only the confirmed conflicts. A file that already has the planned bytes is `unchanged`.
- Read back each file and compare it with the planned output. A direct copy must also match the source SHA-256. An adaptation must match its validated output, and every difference from the source must belong to a recorded transformation.
- Report write or verification failures and continue with independent artifacts.
- Write `AGENTS.md` last, as 4.5 and the answer in 5.2 allow. Read it back: a created file must match the source SHA-256, a changed file must keep every byte outside the block or appended lines, and a realigned block must still contain every non-marker line it had. If reading, writing or verification fails, record `failed` for `AGENTS.md` with its cause and continue. Keep in memory the original bytes of an existing `AGENTS.md` from the last read before writing, including the 5.2 recheck. If writing or verifying an existing file fails, first write those exact bytes back, then read the file again and let that read decide: if its SHA-256 matches the original, the file is intact; otherwise the report must state clearly that the file was left modified. Record `failed` with the cause and which of the two it is. If writing or verifying a file that did not exist fails, record `failed` with the cause and report that a partial file may have been left, giving its path; do not delete it.

#### 5.4 Detection and execution

Record writing, detection and execution as separate outcomes. Check detection with the platform's documented mechanism when the session can. Mark execution as verified only after the documented invocation completes successfully with a result attributable to that artifact. Keep checks safe and inside the repository. Anything you cannot check is `unverified`, with the reason. A successful write proves neither detection nor execution.

### Step 6 — report

State:

- the product and variant, the selected profile, the official evidence and the download method used;
- for each candidate: its path and its writing (written, unchanged, omitted or failed), detection and execution outcomes;
- one state for `AGENTS.md`, with its cause: `created`, `updated`, `unchanged`, `rejected` (append not authorized), `kept` (different block not changed), `omitted` (4.5) or `failed`; and `CLAUDE.md` as not applicable, without reading it;
- every unavailable optional reference, under its artifact, with the final reason;
- every omission, failure and unverified check, and any unsupported capability;
- for an exhausted download chain, each method and cause.

Never report a failed or omitted artifact as installed. When the block was not written and was not already present, say so and never present it as installed. Finish here: do not inspect global locations or offer a launcher.
