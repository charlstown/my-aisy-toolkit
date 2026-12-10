> [!abstract] Metadata
> | | |
> |---|---|
> | **Status** | 🟡 Draft |
> | **Owner** | Carlos |
> | **Created** | 2026-08-01 |
> | **Updated** | 2026-12-10 |
> | **Version** | v0.1 |
> | **ProductSpec** | [[product-spec]] |

## 📌 Scope

> **Current catalog architecture.** `ai-toolkit/skills/<name>/SKILL.md` is the sole distributable skill source. Native installs copy it byte-for-byte. Native agents are stored independently under `ai-toolkit/agents/claude/` and `ai-toolkit/agents/codex/`, with literal source paths in `/catalog.yaml`. The experimental route may adapt a copy under ADR-008.

This document covers `setup-ai`, its `default` and `ui-ux` profiles and `packs.utils`, the experimental project-level installation route in `setup-other.md`, and the separately activated local observability module. [[product-spec]] defines the product behavior.

## 🧱 Tech Stack

| Component | Technology | Version | Rationale |
|-----------|------------|---------|-----------|
| Installer | Plain-text instructions (Markdown), interpreted and executed by the target AI agent with its own tools | — | Zero dependencies: no bash, Node, or any runtime required; portable across operating systems and agents |
| Catalog manifest | YAML (`catalog.yaml`) | — | Human-readable and easy for an LLM to parse; follows the same pattern as `reference.yaml` in the reference repo (FlorianBruniaux/claude-code-ultimate-guide) |
| Shared skills | `ai-toolkit/skills/<name>/SKILL.md` | — | One distributable source. Native installs copy it literally. Other can produce a verified, documented adaptation. |
| Agents — Claude Code | Markdown (`ai-toolkit/agents/claude/*.md`) | — | Copied literally to `.claude/agents/` in native installs. Also the sole agent source for Other. |
| Agents — Codex | TOML (`ai-toolkit/agents/codex/*.toml`) | — | Native Codex agent artifacts, copied literally to `.codex/agents/` |
| File transport | Direct HTTPS to `raw.githubusercontent.com` | — | The agent evaluates compatible direct methods once, reuses the most stable byte-preserving method, and never substitutes search, cache, listing, or another URL |
| Experimental installation | Agent-interpreted Markdown (`setup-other.md`) | — | The selected product's official documentation determines project destinations and allowed transformations. |
| Local observability (optional) | `Observe.ps1`, `Set-Observability.ps1`, native asynchronous hooks and local JSONL | Windows PowerShell 5.1 | Deterministic activation and capture with Windows and Git. |

> [!tip] Installer dependencies
> The Markdown installation flows use the running agent's tools and require no additional runtime. Optional observability uses the Windows PowerShell and Git already available in its supported environment.

> [!tip] Internal vs. distributed catalog
> This repo's own local configuration is not a distribution source. The distributable catalog is explicit: shared skills live only in `ai-toolkit/skills/<name>/SKILL.md`, while native agents live in their platform-specific directories. `catalog.yaml` declares every source path literally; no profile-folder convention, remote directory listing, or runtime conversion determines installed content.

## 🏗️ Module Design

```mermaid
flowchart LR
    U[AI agent in the target repo] -->|"one-liner / copy-paste"| S[setup-ai.md]
    U -->|"/aisy-setup-ai or $aisy-setup-ai"| L["Global launcher<br/>(selected target)"]
    S -.fetch HTTPS.-> RAW[(raw.githubusercontent.com)]
    RAW -->|catalog.yaml + declared artifacts| U
    U -->|"literal copies"| DEST[(Target repo<br/>.claude/skills · .claude/agents<br/>.agents/skills · .codex/agents)]
    S -->|"Other (experimental)"| SO[setup-other.md]
    SO -->|consults| DOCS[Official product documentation]
    SO -->|"preview, then copy or adapt"| OTHER[Documented paths in target repo]
```

The copy-paste route follows `setup-ai.md`. Step 6 optionally installs the native `aisy-setup-ai` launcher only for the selected target after one explicit authorization; `both` is processed only when it was selected explicitly. Its sole purpose is to make the same maintenance workflow available from another repository.

```mermaid
flowchart TB
    SA["setup-ai.md<br/>(instructions, root)"] --> CAT["catalog.yaml<br/>(manifest)"]
    SA -->|"Step 1: Other (experimental)"| SO[setup-other.md]
    SO --> CAT
    CAT --> SK["ai-toolkit/skills/<name>/SKILL.md<br/>(shared skills)"]
    CAT --> CA["ai-toolkit/agents/claude/*.md<br/>(native Claude agents)"]
    CAT --> CO["ai-toolkit/agents/codex/*.toml<br/>(native Codex agents)"]
    SK --> RM[README.md]
    CA --> RM
    CO --> RM
    SA -.->|"Step 6: selected native template copied verbatim after one authorization"| GL["~/.claude/commands/aisy-setup-ai.md<br/>or ~/.codex/skills/aisy-setup-ai/SKILL.md<br/>(global launcher, outside any repo)"]
    INT[".claude/<br/>(internal only, not distributed)"]
    OBS[setup-observability.md] --> SET[Set-Observability.ps1]
    SET --> HOOKS[Worktree hooks]
    HOOKS --> WRITER[Observe.ps1]
    WRITER --> LOGS[(Local JSONL in shared Git directory)]
```

#### `setup-ai.md` — Installation instructions

Natural-language guide an AI agent follows step by step. Step 1 asks for a target and, when **Other (experimental)** is selected, fetches and follows `setup-other.md` in place of Steps 2–6. On the native routes the agent fetches exactly root `/catalog.yaml` using the retained stable direct method. It checks `profiles` and the explicit paths for the confirmed target before displaying profiles, adding utils, and planning writes. An invalid or incomplete catalog stops execution before any write. Step 6 contains the literal native launcher templates and their authorization contract.

#### `setup-other.md` — Experimental project-level installation

The agent asks for the product and any variant or version that affects compatibility. It records confirmed, unsupported, or unknown capabilities from official documentation, including project paths, artifact formats, tool restrictions, discovery, and invocation. It validates the root catalog and selects the chosen profile's skills, `packs.utils`, and only the profile's Claude agent definitions. The preview assigns each candidate to a direct copy, a verified adaptation whose differences are all recorded, or an omission with a reason. The agent requests permission for each conflicting file before writing. It verifies copies by source SHA-256 and adaptations against the planned output. Detection and execution use documented mechanisms when available and are reported separately from writing.

#### Global launcher — user-level command

User-level shortcut, written outside any repo so the user can run `aisy-setup-ai` from anywhere to update or reinstall skills. Step 6 targets only the selected agent; it is neither a local-repository launcher nor a self-updating template mechanism.

| Target agent | Path | Format | Invoked as |
|---|---|---|---|
| Claude Code | `~/.claude/commands/aisy-setup-ai.md`, when `~/.claude/` exists | Markdown + frontmatter (`description`, `argument-hint`), same shape as any user-level slash command | `/aisy-setup-ai` |
| Codex CLI | `~/.codex/skills/aisy-setup-ai/SKILL.md`, or `~/.agents/skills/aisy-setup-ai/SKILL.md` only when `.codex/` is absent and `.agents/` exists | Folder with `SKILL.md` + frontmatter (`name`, `description`) | `$aisy-setup-ai` |

Before writing, Step 6 shows the selected target's exact destination and requests one authorization only. It checks only that target's root; a missing root is reported and never created. It copies the corresponding template from the already retained bootstrap byte-for-byte, treating identical content as unchanged, and verifies exact path, bytes, transient SHA-256 and recognizable native frontmatter afterwards. If a runtime discovery check is available, it is attempted; otherwise the limitation is reported rather than claiming executable discoverability. Catalog artifacts and launcher templates are copied literally, never translated. No historical unprefixed destination is migrated, renamed, or removed. Older dotted `aisy.<name>` skill folders and the old `aisy.setup-ai` launcher are listed and removed only after explicit confirmation.

#### `catalog.yaml` — Catalog manifest

Single root index declaring each profile's included skills and native agents, plus the automatic `packs.utils` skill paths. Every artifact source path is explicit and literal; the manifest stores neither persistent hashes nor integrity metadata.

#### `ai-toolkit/skills/` — Shared skill catalog

Distributable source of truth for all shared skills. Each skill is a single `ai-toolkit/skills/<name>/SKILL.md` artifact referenced explicitly by root `/catalog.yaml` and copied byte-for-byte to `.claude/skills/aisy-<name>/SKILL.md` or `.agents/skills/aisy-<name>/SKILL.md`. Every distributable skill declares the same `aisy-<name>` namespace in its frontmatter.

The experimental route uses those same sources and can change a destination's naming, metadata, or invocation references according to documented requirements. It leaves the tracked source intact.

#### `ai-toolkit/agents/` — Native agent catalog

Native source of truth for agents: Claude Markdown in `ai-toolkit/agents/claude/*.md` is installed literally in `.claude/agents/`; Codex TOML in `ai-toolkit/agents/codex/*.toml` is installed literally in `.codex/agents/`. `catalog.yaml` decides which explicit artifacts belong to each selected profile or pack.

Other can derive agents only from `profiles.<profile>.agents.claude`. The Claude definition's `tools` list sets the maximum permissions. If the destination cannot express the same or a stricter list, the agent is omitted.

#### `ai-toolkit/observability/` — Opt-in hooks

`setup-observability.md` asks for the action and runtime, stages two scripts, validates their pinned SHA-256, invokes activation, and reports the result. `Set-Observability.ps1` implements `Enable`, `Disable`, and `Remove`, stages updates with rollback on failure, and preserves existing hooks. `Observe.ps1` is invoked asynchronously by each registered event and writes sanitized JSONL when capture is enabled.

Hooks are stored per worktree in `.claude/settings.local.json` or `.codex/hooks.json`. Git's `info/exclude` covers the local hook file. The writer, `config.local.json`, and logs live under `aisy/observability/` in the path returned by `git rev-parse --git-common-dir`. `Disable` removes the toolkit hooks from the current worktree. `Remove` also deletes the shared writer and config after the last worktree stops using them. Logs and exclusions are retained.

#### `.claude/` — Internal Claude Code setup (this repo only)

This repo's own commands/agents, used to develop my-aisy-toolkit itself; never read or fetched by `setup-ai` and not part of what gets installed elsewhere.

#### `README.md` — Project entry point

Presents the kit, documents both installation methods and the experimental Other target, and offers a separate section for optional local observability.

## 🔄 Integration Mapping

| Internal operation | Method | External service | Notes |
|---------------------|--------|-------------------|-------|
| Global launcher invocation (`/aisy-setup-ai`, `$aisy-setup-ai`) | Native command/skill installed by Step 6 | Selected user-level agent directory | Invokes the embedded maintenance instructions from any repository; Step 6 does not self-update launcher templates |
| Global launcher installation (Step 6) | Target-root check, one authorization, literal copy and post-copy checks | Selected Claude or Codex user-level directory | Never reads or writes the other target. It creates only a needed subdirectory under an existing root and reuses the retained bootstrap template. |
| Fetch the manifest | Stable direct GET (agent/environment capability) | `raw.githubusercontent.com/<org>/my-aisy-toolkit/main/catalog.yaml` | The exact URL only. Structural method failures are remembered for the run; resource failures retry the remaining compatible chain. |
| Validate the manifest | Literal structural validation before profile display or planning | In-memory root `/catalog.yaml` | Requires `profiles` and a present, explicit literal path for every artifact declared for the confirmed target; an invalid or incomplete catalog is reported and terminates before any write. |
| Fetch each declared artifact | Stable direct GET | `raw.githubusercontent.com/.../main/ai-toolkit/skills/<name>/SKILL.md`, `ai-toolkit/agents/claude/*.md`, or `ai-toolkit/agents/codex/*.toml` | One request per manifest-declared file; bytes are retained in memory when possible and copied literally to the selected target-native destination. |
| Install shared skill | Literal byte copy | Target repo | `.claude/skills/aisy-<name>/SKILL.md` for Claude; `.agents/skills/aisy-<name>/SKILL.md` for Codex |
| Install native agent | Literal file copy | Target repo | `.claude/agents/*.md` for Claude; `.codex/agents/*.toml` for Codex |
| Resolve requirements for Other | Read the product's official documentation | Chosen platform | Verify project locations, names and formats, restrictions, and runtime checks. |
| Write a candidate for Other | Compare, preview, authorize any conflict, and read back | Documented paths in target repo | Record the source-to-output transformations and the writing, detection, and execution outcomes. |
| Stage observability scripts | Direct download and pinned SHA-256 verification | `ai-toolkit/observability/` on GitHub | The temporary downloads are removed when setup ends. |
| Register observability hooks | Windows PowerShell and Git | Native local hook files and shared Git directory | Activation uses process-scoped `RemoteSigned` and preserves existing hooks. |
| Capture events | Asynchronous runtime hooks invoke the writer | Git-local JSONL | No external service. Failed writes are silent. |

> [!warning] Anonymous GitHub rate limit
> Requests to `raw.githubusercontent.com` carry no authentication and share GitHub's unauthenticated per-IP rate limit. Profiles with many files could approach that limit on fast, consecutive installations.

## ⚠️ Error Handling

**Expected errors**

| Source | Error | Action | Description |
|--------|-------|--------|--------------|
| Bootstrap or manifest fetch | No compatible direct method succeeds for the exact URL | Report each method and cause; terminate before writing | There is no search, cache, listing, alternate URL, or similar-content fallback. |
| Direct download method | Structural capability failure, including `CRYPT_E_NO_REVOCATION_CHECK` before HTTP | Mark the method unavailable for this execution and continue with remaining direct methods | A structural method failure is never retried for every artifact. |
| Manifest or artifact URL | Resource-specific 404, timeout, or other URL failure | Retry once through the remaining compatible method chain | A URL failure does not permanently disqualify an otherwise usable method. |
| Writing to target repo | File already exists | Compare literal bytes and transient SHA-256; write only if different, then read back and verify hash/frontmatter | Each artifact is `created`, `updated`, `unchanged`, or `failed`; a failure does not block remaining artifacts. |
| Target agent selection | No explicit target selected | Ask and wait for Claude Code, Codex CLI, explicit `both`, or Other | Target is never inferred from folders. |
| Other candidate | Compatibility is unconfirmed or replacement permission is declined | Preserve the existing file when present and report the omission with its reason | An unavailable runtime check is reported as `unverified`. |
| Observability activation | Unsupported environment, SHA-256 mismatch, tracked or invalid hook configuration, or a failed command check | Stop the attempted change, restore affected files on failure, and report the cause | An existing tracked or invalid hook file is left untouched. |
| Observability writer | Timeout, unwritable directory, or invalid event data | Drop the failed write or omit invalid fields | Capture failures do not interrupt the agent. |
| Global launcher (Step 6) | Selected root is absent | Report the expected root and skip the global write | No root is created; the other target is not accessed. |
| Global launcher copy or verification (Step 6) | Permission denied, byte/hash/frontmatter mismatch, or available discovery failure | Report the selected target, destination, and concrete result; do not delete copies | Discovery is conditional. Its absence is a limitation, not a failed structural verification. |

**Propagation**

The agent reports errors in the conversation in natural language. It keeps per-artifact state throughout the run, completes independent artifacts after individual failures, removes only execution-scoped staging, then gives a balanced close: created and updated paths, an unchanged count without enumeration, every failure and cause, automatic utils, launcher result, download method, and any discovery limitation.

The experimental route keeps one report entry per candidate with separate write, detection, and execution outcomes.

## 🩺 Healthcheck

Manual verification: compare the selected target's `aisy-<name>` skills and native agents with the literal paths selected in root `/catalog.yaml`. Confirm source and destination by transient SHA-256 over literal bytes, without persisting hashes in the catalog. Staging, if necessary, may exist only at `.claude/.aisy-setup-tmp/` for Claude or `.agents/.aisy-setup-tmp/` for Codex, after target/profile confirmation, and must be removed at run completion. For Step 6, verify only the selected global destination: path, bytes, transient SHA-256 and native frontmatter. Run discovery only when exposed by the active session; otherwise record the limitation.

For Other, verify the output against the preview and record discovery and invocation only when the target documents a check the session can run. For observability, check the installed hook command and the Git exclusion for the hook file used in that worktree.

## 📋 Logging

`setup-ai` does not generate persistent logs and uses no logging library. The agent reports in the conversation itself, in natural language, what it did with each file.

| Event | Level | Fields |
|-------|-------|--------|
| Artifact created | info | name, target path |
| Artifact updated | info | name, target path, reason (literal bytes changed) |
| Artifact unchanged | info | aggregate count only in final report |
| Artifact failed | warning | name, source URL or target path, cause |

Optional observability writes versioned UTF-8 JSONL, one object per line, to the shared Git directory. Each writer has its own files. Rotation defaults to 10 MB and closed-file retention to 7 days, both configurable. Cleanup runs at session start and after rotation. Schema v1 uses native event metadata and omits unavailable fields. Diagnostic level adds the sanitized error classification. Capture excludes prompts, responses, tool input and output, command arguments, error messages, paths, and transcripts. No costs are estimated.

## 🧪 Testing Strategy

**Unit Tests**

The Markdown installer is verified through its contracts and representative agent sessions. The observability PowerShell runner exercises executable behavior without Pester.

**Integration Tests**

Prerequisite: an empty scratch repo. Flow verified manually before merging relevant changes to `catalog.yaml`, `setup-ai.md`, or the catalog: run both installation methods (one-liner and copy-paste) against Claude Code and, when possible, against Codex CLI, and confirm the files land in the correct location and format.

For changes to `setup-other.md`, review the preview against documented destinations, the transformation record, permission-preserving agent decisions, conflict handling, and per-stage results. Use the supported checks available in the tested session. Observability integration coverage exercises the actual activation script and registered hook commands in disposable Git repositories.

Verify launcher scenarios independently in the same temporary-HOME run: Claude, Codex, and `both` only when explicitly selected. Confirm exactly one authorization after the local installation, no access to the other agent's root for a single-target run, no root creation when the selected root is absent, literal template reuse without a new `setup-ai.md` fetch, idempotent reruns, and post-copy path/bytes/transient-hash/frontmatter checks. From a second scratch repository, invoke the selected launcher and use discovery only when the session exposes it; otherwise record the limitation. Also verify automatic utils, all `aisy-<name>` destinations, an unchanged aggregate in the final report, and detailed per-artifact failures.

> [!warning] Never verify the launcher against the real home directory
> Testing Step 6 **must** be done with `HOME` pointed at a throwaway scratch directory, never against the maintainer's real `~/.claude/` or `~/.codex/`. There is already a legacy, unrelated `~/.claude/commands/setup-ai.md` on that machine, and nothing in this flow may write, overwrite, move, or delete anything there. A test that touches the real home is a failed test, whatever its result.

**Tools**

The persistent contract test `.github/scripts/verify-setup-fetch-contract.test.sh` checks the written fetch-recovery rules without making network requests. It must cover bootstrap/catalog/artifact direct-download recovery, structural-method memory, exact-URL-only behavior, and the absence of launcher auto-update, including the `CRYPT_E_NO_REVOCATION_CHECK` diagnosis. Manual scratch-repo verification remains necessary for real agent behavior and destination writes.

The `.github/workflows/verify.yml` Windows job runs `verify-aisy-install-matrix.ps1`, `verify-aisy-prefix.ps1`, and `verify-observability.ps1`. The first two check simulated installation and catalog naming. The observability runner checks script hashes, event sanitization and storage, rotation and retention, activation, rollback, and preservation of existing hooks.

## 🔌 Deployment

```mermaid
flowchart LR
    D[Change to distributed artifacts] -->|manual checks in scratch repo| PR[Pull request]
    PR -->|Windows PowerShell checks| M[Merge to main]
    M -->|instantly available, no build| RAW[(raw.githubusercontent.com serves main)]
```

Build command:

```
None. There is no build step: content is served as-is from the main branch.
```

**Local development**

1. Edit shared skills, native agents, setup instructions, observability scripts, or `catalog.yaml` on a working branch.
2. In an empty scratch repo, ask the agent: `Fetch and follow the onboarding instructions from: https://raw.githubusercontent.com/<org>/my-aisy-toolkit/<branch>/setup-ai.md`, pointing at the test branch instead of `main`.
3. Verify literal bytes, transient hashes, frontmatter and `aisy-` destinations for the selected target and automatic utils, then exercise the target-specific global launcher, idempotency, no-auto-update and conditional-discovery paths with a temporary HOME.
4. For Other, verify each candidate against its documented decision and preview. When either observability script changes, update the corresponding SHA-256 in `setup-observability.md` in the same change.

## 📦 Dependencies

**Runtime**

```
None for the Markdown installer. Optional observability requires Windows PowerShell 5.1 (powershell.exe) and Git.
```

**Dev**

```
No additional packages. The PowerShell checks use Windows PowerShell 5.1 and Git.
```

GitHub Actions runs `pr-title-check.yml`, `publish-version-tag.yml`, and the `verify.yml` job on `windows-latest`.

## 📐 ADRs (Architecture Decision Records)

### ADR-001: Plain-text instructions interpreted by the agent, not an executable script

**Decision**: `setup-ai` is a natural-language instructions file that the target AI agent reads and executes with its own tools, not a bash script or an npx package.

**Context**: A bash+curl one-liner and an npx wrapper were both evaluated. Both broke the zero-dependencies principle (they require bash or Node to be present) or left out Windows without WSL/Git Bash. The reference repo (FlorianBruniaux/claude-code-ultimate-guide) shows that a Markdown prompt, executed by the agent itself, works just as well and is OS-agnostic.

**Consequences**:
- (+) Works the same on any operating system and with any agent that can read instructions and fetch.
- (+) Zero maintenance surface for a script (no bash or Node versions to support).
- (-) Behavior depends on the agent correctly interpreting natural-language instructions; it's not deterministic like code.
- Mitigation: explicit, step-by-step instructions in `setup-ai.md`, manually verified in a scratch repo before publishing changes.

### ADR-002: Shared skills and native agents

**Decision**: Each distributable skill exists once at `ai-toolkit/skills/<name>/SKILL.md` and is copied byte-for-byte to either agent's native skill destination. Agents remain native artifacts: Claude Markdown under `ai-toolkit/agents/claude/` and Codex TOML under `ai-toolkit/agents/codex/`.

**Context**: Runtime translation made installs non-deterministic. A shared `SKILL.md` preserves a single skill source without asking the installer to reinterpret it, while agents retain the formats their platforms require.

**Consequences**:
- (+) Reproducible, byte-for-byte skill installation for both platforms.
- (+) Deliberate agent differences are explicit and independently reviewable.
- (-) Maintainers must keep the manifest coverage current.
- Mitigation: `AGENTS.md` is the maintenance source of truth and PR review checks `default`, `ui-ux`, and `utils` coverage.

### ADR-003: `catalog.yaml` as an explicit catalog manifest

**Decision**: A single root `catalog.yaml` declares every profile artifact and every automatic `packs.utils` artifact with its literal source path: shared skills under `ai-toolkit/skills/<name>/SKILL.md`, Claude agents under `ai-toolkit/agents/claude/*.md`, and Codex agents under `ai-toolkit/agents/codex/*.toml`. After fetching exactly that root manifest, the installer requires `profiles` and validates that every artifact declared for the confirmed target is present with an explicit literal path before it displays profiles or skills, asks for the profile, or constructs the plan; an invalid or incomplete catalog is reported and stops execution before any write. It contains no persistent hashes or other integrity metadata. The installer never derives paths from a profile-folder convention or dynamically lists remote directories.

**Context**: Having the agent list `.claude/commands/` and `.claude/agents/` directly via the GitHub API was considered. It was discarded because it depends on the agent having a tool to list remote directories (not all do), and because an explicit manifest lets profiles be defined independently of the repo's folder structure.

**Consequences**:
- (+) Explicit, versioned definition of what each profile contains, including platform-native agent variants.
- (+) Compatible with any agent that can only fetch a known URL.
- (-) Risk of the manifest drifting out of sync if a skill is added without updating it.
- Mitigation: the manual scratch-repo test (see Testing Strategy) must include checking that every new file in the profile appears in `catalog.yaml`.

### ADR-004: Target selection always by explicit question

**Decision**: `setup-ai` always asks for the target: Claude Code, Codex CLI, explicit `both`, or **Other (experimental)**. Repository folders do not select a target.

**Context**: A heuristic based on whether `.claude/` or `.codex/` already exists in the target repo was considered. It was discarded as the sole mechanism because a first installation (clean repo) has no signal to detect at all, and a silent heuristic could write in the wrong format without the user noticing.

**Consequences**:
- (+) Zero ambiguity: the wrong format is never written due to a failed detection, and a single-target answer cannot trigger the other target as a side effect.
- (-) One extra question even on re-installs where the context was already obvious.

### ADR-005: Shared skills and native agents are separate distributable artifacts

**Decision**: Distributable skills exist only once under `ai-toolkit/skills/<name>/SKILL.md` and are copied byte-for-byte to either platform. Agents are maintained as separate native artifacts under `ai-toolkit/agents/claude/` and `ai-toolkit/agents/codex/`. This repo's local `.claude/` configuration is internal-only and never read by `setup-ai`.

**Context**: Reusing local `.claude/` files or translating one platform's artifacts at install time would couple development tooling to distribution and make output dependent on agent interpretation. Both were discarded in favor of one literal skill source and explicit native agent variants.

**Consequences**:
- (+) Skills install reproducibly and identically on both platforms, without translation.
- (+) Native agent differences are explicit and reviewable.
- (-) Maintainers must update the explicit manifest when adding or moving an artifact.

### ADR-006: Repo-level SemVer via PR-title-driven GitHub Actions and git tags, decoupled from catalog distribution

**Decision**: The repo adopts Semantic Versioning at the repository level: there is no `VERSION` file — the git tag `vX.Y.Z` is the sole source of truth — plus a `CHANGELOG.md` following [Keep a Changelog](https://keepachangelog.com/), still hand-maintained. The tag is computed and pushed automatically by `.github/workflows/publish-version-tag.yml` (via `.github/scripts/compute-next-tag.sh`) from the prefix of the PR title that was just merged to `main`, following the table in `CLAUDE.md` (`release:`→major, `feature:`→minor, `fix:`→patch, `chore:`→no tag). That prefix is validated up front by `.github/workflows/pr-title-check.yml`, a required status check that blocks the merge of any PR whose title doesn't start with one of those four prefixes. The tag is surfaced by a dynamic shields.io badge (`img.shields.io/github/v/tag/...`) in both `README.md` and `README-ES.md`, replacing the previous hand-maintained static badge.

**Context**: Two distinct things could be called "versioning" here, and only one of them changes. (a) *Catalog distribution versioning* — unchanged: `setup-ai` always fetches `main`, there is no version selection for the end user and no SemVer involved in installing or re-installing, exactly as [[product-spec]] states ("always the latest version"); change detection keeps comparing content directly, never version numbers. (b) *Repo versioning* — new, and its only purpose is maintainer visibility: knowing at a glance which state the catalog is in without reading the commit history. Two alternatives that would have collapsed that distinction were discarded: adding a `version` field to `catalog.yaml`, or to each skill's/agent's frontmatter. Both push version numbers into the distribution path, turn every catalog edit into a per-file bump, and invite `setup-ai` to compare versions instead of content — while ADR-003 keeps `catalog.yaml` as a pure "what's in each profile" manifest. Publishing GitHub Releases and pointing the badge at the `/github/v/release/` endpoint was also considered and discarded for now: it adds a publishing step to every release without adding information that plain tags don't already carry; it is left as a possible future improvement if releases ever need attached notes or assets.

**Consequences**:
- (+) The repo's version is visible on the front page and traceable in `CHANGELOG.md`, with no manual badge editing to keep in sync.
- (+) The installation path is untouched: no `version` field enters `catalog.yaml` or any catalog file, so nothing about what users get changes.
- (-) The topmost `CHANGELOG.md` entry can still drift out of sync with the latest git tag, since `CHANGELOG.md` remains hand-maintained while the tag itself is now computed and pushed automatically; there is no `VERSION` file left for either of them to drift from.
- Mitigation: keep adding the version entry to `CHANGELOG.md` as part of the PR that triggers the tag-bumping merge (see the automated process below).
- (-) Until the first tag exists in the repo, the badge renders as "version | no tags found" in red on both READMEs (verified against the shields.io API); it does not break the layout, but it does look like an error.
- Mitigation: `publish-version-tag.yml` publishes the first tag automatically on the first qualifying merge to `main` (`v0.1.0` for the first `feature:`/`fix:`, `v1.0.0` for the first `release:`), no manual step required.
- (-) `github/v/tag` without `sort=semver` picks the most recently created tag, not the highest SemVer, so an out-of-order tag (e.g. a `v0.1.1` hotfix cut after `v0.2.0`) would show the wrong version.
- Mitigation: harmless while releases stay strictly linear; revisit the badge query if maintenance branches ever appear.

**Release process (automated via GitHub Actions)**: the maintainer's whole "release step" is opening a PR titled with the correct prefix (`release:`/`feature:`/`fix:`/`chore:`, case-insensitive, per the table in `CLAUDE.md`). `pr-title-check.yml` runs as a required status check on `opened`/`edited`/`synchronize` and blocks the merge of any PR whose title doesn't start with one of those prefixes. On merge to `main`, `publish-version-tag.yml` reads the merged PR's title prefix and the latest existing `vX.Y.Z` tag, computes the next tag via `.github/scripts/compute-next-tag.sh`, and pushes it — no manual `VERSION` bump, no manual `git tag`/`git push`, and no GitHub Release created. `CHANGELOG.md` remains hand-maintained and is not touched by either workflow.

### ADR-007: Target-scoped canonical launcher without self-update

**Decision**: Step 6 optionally installs exactly the `aisy-setup-ai` launcher for the confirmed target: `/aisy-setup-ai` at `~/.claude/commands/aisy-setup-ai.md` for Claude, or `$aisy-setup-ai` at `~/.codex/skills/aisy-setup-ai/SKILL.md` for Codex (with the documented `~/.agents/` fallback only when `.codex/` is absent). `both` is processed only when explicitly requested. The launcher copies the literal template retained from the bootstrap, never downloads `setup-ai.md` at invocation time, and is successful when path, bytes, transient SHA-256 and frontmatter pass; discovery is conditional.

**Discarded alternatives**: dual preflight/all-or-nothing installation; reading or writing both roots after a single-target choice; a self-updating launcher that re-fetches `setup-ai.md`; and creating a missing agent root.

**Why**: The selected target must govern the entire operation. A dual contract caused Codex-only installations to access Claude paths, while self-update added an avoidable GET and possible global write. Target-scoped literal copying retains a simple, auditable launcher and preserves the zero-dependency instruction model.

**Consequences**:
- (+) A Claude-only or Codex-only run has zero reads, checks, or writes in the other agent's launcher root.
- (+) The canonical `aisy-` name avoids collisions and aligns launcher discovery with all distributed skills.
- (+) The separator is a hyphen because Codex `$` mentions and the Agent Skills `name` rules do not accept dots.
- (+) The launcher remains reproducible from its retained bootstrap bytes, without routine network work or hidden updates.
- (-) A missing selected root prevents only that optional global launcher, even though local installation has completed.
- Mitigation: report the exact expected root and do not create it; an explicit future reinstall may retry.
- (-) Runtime discoverability depends on capabilities exposed by the current session.
- Mitigation: use structural verification as sufficient and state discovery unavailability as a limitation, never as a passed test.

### ADR-008: Experimental installation derived from official platform documentation

**Decision**: Keep native Claude Code and Codex distribution byte-for-byte under ADR-002 and ADR-005. For Other, use documented project destinations and permit only documented transformations with a verifiable output. Preview every candidate before writing. Agents derive only from Claude definitions and are omitted if the selected platform cannot enforce an equal or stricter tool list. Existing different files require individual authorization.

**Context**: Other platforms can use different names, metadata, invocation conventions, and permission models. Each installation bases its compatibility decisions on current official documentation.

**Consequences**: The repository remains the write boundary, with no global launcher for Other. Unknown capabilities can produce omissions or unverified runtime checks. The versioned catalog and native sources remain the source of candidates.

### ADR-009: Separate opt-in Windows PowerShell observability

**Decision**: Keep observability outside `setup-ai` and the catalog. `setup-observability.md` stages and verifies two scripts, then runs `Set-Observability.ps1` with process-scoped `RemoteSigned`. `Observe.ps1` captures native events on Windows.

**Context**: Hook JSON merges, exclusions, idempotency, and rollback need deterministic execution. Windows supplies `powershell.exe` without an extra package. The Windows verification runner follows the repository's existing plain PowerShell checks.

**Consequences**: Activation is off by default and adds no service or resident process. A script change requires updating its pinned hash. Group policy or a download mark can prevent execution. Each hook starts a PowerShell process. ADR-001 still applies to the Markdown installer.

### ADR-010: Git-local storage and asynchronous hook contract

**Decision**: Store the writer, configuration, and logs in the shared Git directory. Register hooks per worktree, append them after existing groups, and exclude the local hook file through `info/exclude`. Hooks are asynchronous. Codex uses a 30-second timeout, `Stop` is best-effort, and `SessionEnd` is omitted. Each writer uses its own active JSONL file. Use the native prompt or turn ID for correlation, and omit missing fields and unreported measurements.

**Context**: Git-local storage keeps branch changes from replacing the hook writer. Per-worktree registration keeps activation local to the selected checkout. Appending preserves existing hook order and trust keys. Asynchronous events avoid adding capture latency to agent turns.

**Consequences**: Existing hooks are preserved. Cleanup touches only closed files. Abrupt termination can lose pending events. Codex events cannot be attributed to skills, and the toolkit records no costs. Moving the repository requires enabling the hooks again because they reference the writer by absolute path.

## ⚠️ Known Limitations

- CI verifies the simulated installation matrix, prefix contract, and observability scripts. The network-free shell test for setup fetch recovery runs separately. Checking the behavior of installation in a real agent session still requires a scratch repo.
- Other is experimental and project-scoped. The evidence available for each product and session determines which artifacts can be installed and which checks can be verified.
- Observability v1 requires Windows. Claude Code was tested in non-interactive `claude -p` sessions and Codex CLI in an interactive session with a simulated provider. Those tests preceded the current activation script and Git-local hook command. The current commands were verified by direct execution. Authenticated Codex providers, subagent hooks, hook reloading, and abrupt shutdown remain unverified.
- Observability may lose asynchronous events on exit. Use `UserPromptSubmit` to count executions. Claude Code main-session events do not supply model or token counts, and neither runtime's hooks expose cost.
- Codex CLI support is best-effort: it hasn't been possible to verify it in a real Codex environment.
- Shared skills and each platform's native agents are maintained manually; changes require keeping their explicit `catalog.yaml` entries current.
- Requests to `raw.githubusercontent.com` are anonymous and subject to GitHub's unauthenticated rate limit.
- Correct installation depends on the target agent faithfully following the natural-language instructions in `setup-ai.md`; there's no deterministic behavior guarantee like with a script.
- The Codex global destination (`~/.codex/skills/aisy-setup-ai/SKILL.md`, fallback `~/.agents/skills/aisy-setup-ai/SKILL.md`) is best-effort until verified in a real Codex CLI install. If discovery differs, the launcher is inert rather than destructive; the selected-target contract and structural checks remain intact.
- Launchers do not self-update. Updating or reinstalling the toolkit is an explicit `setup-ai` maintenance action, not a background template refresh.
- Step 6 can verify the selected written file, its bytes, transient SHA-256 and native frontmatter in a temporary HOME, but executable discovery/invocation is only asserted when the active session exposes a supported discovery check. It reports that limitation explicitly rather than treating it as a failed structural installation.

## ❓ Discovery

- [x] ~~Will `catalog.yaml` need to be split into several files if the number of profiles or skills grows a lot?~~ → No: profiles are not expected to grow that much for now; a single `catalog.yaml` is assumed sufficient.
