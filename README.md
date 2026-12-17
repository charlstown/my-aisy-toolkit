<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/logo-light.png">
    <img alt="My AIsy Toolkit" src="assets/logo-light.png" width="320" height="160">
  </picture>
</p>

<p align="center">
  <strong>Go from vibe coding to Spec-Driven Development. Orchestrate agentic loops with a copy-paste catalog of skills and subagents, no install required.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/tag/charlstown/my-aisy-toolkit?style=for-the-badge&label=version&color=orange" alt="Version">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/skills-15-blue?style=flat-square" alt="Skills">
  <img src="https://img.shields.io/badge/agents-6-informational?style=flat-square" alt="Agents">
  <img src="https://img.shields.io/badge/Claude_Code-supported-7C3AED?style=flat-square" alt="Claude Code supported">
  <img src="https://img.shields.io/badge/Codex_CLI-supported-10A37F?style=flat-square" alt="Codex CLI supported">
</p>

<p align="center">
  🌐 <strong>English</strong> · <a href="README-ES.md">Español</a>
</p>

<p align="center">
  <img src="assets/my-aisy-toolkit-flow.png" alt="My AIsy Toolkit flow" width="720">
</p>

<p align="center">
  My AIsy Toolkit brings together skills and subagents ready to install in your repo, so you can start building with Spec-Driven Development and agentic loops, compatible with Claude Code and Codex CLI in best-effort mode. Point your agent at one URL (or paste one file), and any repo gets the same catalog of commands and subagents, ready to use, no libraries, no package managers, nothing to install globally.
</p>

---

## ⚡ Quick Setup

From inside the repo you want to set up, paste this into your agent's conversation:

```
Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md
```

Your agent fetches the plain-text instructions, follows them, and gives you a final report. There is nothing to download, no package manager, and no executable installer: the agent copies the catalog's literal files (**Other**, below, may adapt them). `catalog.yaml` stays a single literal manifest at the repository root.

For Claude Code, Codex CLI, or explicit `both`, `aisy-setup-ai` asks for the target, a displayed profile, and one opt-in authorization for a global launcher after local installation. It adds `packs.utils` automatically. A single-target run only accesses that target's directories, plus the root instruction files described in [Good to know](#-good-to-know). Select `both` explicitly to install for both.

Choose **Other (experimental)** to enter a product and, when needed, its variant or version. The agent then follows [setup-other.md](setup-other.md): it consults official documentation and previews each compatible copy, adaptation, or omission before writing in the selected repository. Agents come from the Claude Code definitions and are omitted if the destination cannot restrict their tools at least as much. It requests permission before replacing different files and reports writing, detection, and execution separately. It adds the managed block to `AGENTS.md` only if official documentation confirms that the platform reads it, and never touches `CLAUDE.md`. This route installs at project scope.

New skills use `aisy-<name>` (**Other** may rename them to meet the destination's documented rules) and historical unprefixed folders are not migrated, renamed, or deleted. See the [detailed catalog](ai-toolkit/README.md) before installing.

---

### Terminal setup

Prefer the terminal? Pass it straight as the prompt when you start the agent:

```
claude "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

```
codex "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

## 📦 What will you find here?

- **15 skills** in total: 10 for spec-driven development and quick fixes (`default` profile), +2 for a dedicated UI/UX pass (`ui-ux` profile), +3 installed with any profile (`utils` pack)
- **6 subagents** for architecture, implementation, testing, UI, and review
- **2 catalog profiles**: `default` and `ui-ux` (adds `/aisy-ui-spec` and `/aisy-clarify-uix`)
- **1 automatic skill pack**: `utils` (`/aisy-clarify`, `/aisy-digest`, `/aisy-for-dummies`), installed with either profile
- **1 install method**: one URL or one pasted file, nothing to download
- **2 AI coding agents** supported: Claude Code and Codex CLI, each with its native agent artifacts

And the catalog keeps growing as new skills and agents are added.

## 🔁 How it works

Point your agent at the setup URL once. `/aisy-constitution` bootstraps the specs (product-spec, tech-spec, roadmap). In the full workflow, `/aisy-specify-feature` scopes the feature, `/aisy-clarify` closes decision gaps, and `/aisy-plan-feature` breaks the work down. `/aisy-implement-feature` delivers the feature and aligned specifications in the same PR, keeps its worktree for review, and links the source issue for closure on merge when applicable. After merge, `/aisy-clean-feature` removes eligible plan folders in one maintenance PR and retires their eligible local execution worktrees.

For a reproducible bug with a localized, verifiable fix, pass a description or existing issue to `/aisy-quick-fix` in Claude Code or `$aisy-quick-fix` in Codex CLI. The skill works on a branch and captures reproduction and verification evidence. If the fix reaches architecture, public contracts, data, or permissions, it preserves the work and hands it off to the full workflow.

<p align="center">
  <img src="assets/skill-cycle.svg" alt="Constitution feeds a repeating cycle of specify-feature, clarify, plan-feature, implement-feature, and clean-feature" width="720">
</p>

## 📚 Catalog: default profile

**Skills**

| Skill | What it does |
|-------|----------|
| `/aisy-constitution` | Kicks off product-spec, tech-spec, and roadmap in sequence to bootstrap a project's root specs. |
| `/aisy-product-spec` | Generates or updates `specs/product-spec.md` by interviewing the user. |
| `/aisy-tech-spec` | Generates or updates `specs/tech-spec.md` (the technical how) from the product-spec. |
| `/aisy-roadmap` | Generates `specs/roadmap.md` from the product-spec and tech-spec. |
| `/aisy-new-issue` | Opens a bug or feature issue on GitHub, investigating or clarifying depending on type. |
| `/aisy-quick-fix` | Delivers a localized bug fix from a description or issue with reproduction and verification evidence. |
| `/aisy-specify-feature` | Detects features from various sources (including open GitHub issues) and scaffolds a `requirements.md` per feature. |
| `/aisy-plan-feature` | Generates a numbered `plan.md`, assigns tasks to subagents, and schedules specification alignment last. |
| `/aisy-implement-feature` | Executes plans and delivers changes and aligned specifications together, retaining the worktree through PR review. |
| `/aisy-clean-feature` | Removes completed plan folders in one maintenance PR after merge and retires eligible local execution worktrees. |

**Agents** (Claude Code subagents)

| Agent | Role |
|--------|-----|
| `architect` | Discovery, evaluation of alternatives, and solution design before implementing. |
| `code-developer` | Implements application code from an already-defined plan. |
| `test-developer` | Writes tests (does not run them). |
| `tester` | Runs tests and verifies the application's real behavior. |
| `ui-developer` | Designs and implements complete screens (HTML/CSS/TS/React). |
| `judge` | Reviews other agents' work and issues a PASS / CHANGES_REQUESTED verdict. |

> [!note] Codex CLI
> Skills are shared and copied literally to `.agents/skills/`; Codex agents are installed from native `.toml` artifacts in `.codex/agents/`.

## 🎨 Catalog: `ui-ux` profile

Everything in `default`, plus two skills for a dedicated UI/UX pass (12 profile skills and 6 agents):

| Skill | What it does |
|-------|----------|
| `/aisy-ui-spec` | Interviews top-down (content structure → layout → interaction/states → devices/accessibility) to design a UI screen, with concept mockups and a self-critique pass, and writes `specs/ui-spec.md`. |
| `/aisy-clarify-uix` | The UI/UX counterpart to `/aisy-clarify`: runs a top-down round of UI/UX questions (4, 8, or 12) and folds the answers into `requirements.md`. |

## 🧰 Automatic pack: `utils`

Standalone skills that don't belong to any profile. Every `packs.utils` entry is installed automatically with `default` or `ui-ux`:

| Skill | What it does |
|-------|----------|
| `/aisy-clarify` | Finds the gaps, inconsistencies, and open decisions in any file you point it to, asks you about them, and rewrites it with your answers. |
| `/aisy-digest` | Turns a vague doubt into a short interrogation, a brief web research pass, and a recommendation with an alternative. |
| `/aisy-for-dummies` | Explains one or more concepts from a prompt, link, or document like an expert teacher, with examples and optional resources. |

## 🔭 Optional local observability

Log what your skills do (tools, durations, failures, subagents) to JSONL files inside your repo's `.git` directory, using native hooks. It is off by default, separate from the setup above, and needs no external service. Windows only for now. We tested hook capture in real Claude Code and Codex CLI sessions, including in a new worktree.

Activation covers every worktree of the clone, also those created later (the guide lists the limits). The data is in `<git-common-dir>/aisy/observability/`, with the records in `aisy/observability/logs/`, where `<git-common-dir>` is the output of `git rev-parse --path-format=absolute --git-common-dir`. The status option shows their absolute paths. `.git` is hidden in Explorer: paste a path into its address bar.

To enable, disable, remove it or check its status, paste this into your agent:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

See the [observability guide](ai-toolkit/observability/README.md) for what is recorded, how to query it, and its limitations.

### Verify the Codex writer in Herdr

The [local verifier](tools/verify-writer-identity.py) uses Python 3, Git and Herdr. Keep the script in a local toolkit checkout. In the actual writer's Codex session, provide this command as the optional writer identity check for each task start. Run it with the plan worktree root as the command's working directory, even when the writer's terminal is in the main checkout.

```powershell
python 'C:\path\to\my-aisy-toolkit\tools\verify-writer-identity.py'
```

In sequential mode, configure the check in the orchestrator's session. In parallel mode, configure it separately in the assigned writer's own Herdr session. Leave the check unconfigured when the worker shares the coordinator's terminal or inherits its `HERDR_PANE_ID`. Run with the environment inherited from the writer's terminal.

The check uses that terminal's `HERDR_PANE_ID` to select exactly one pane in a single `herdr api snapshot`. It requires an agent marked `working`, a terminal ID, and the same Git common directory in the pane and the plan worktree. On success, give the writer the returned JSON object, containing only `pane_id` and `terminal_id`, for that start. Treat a failed check or missing output as an absent pair. The check is read-only and the writer handles the execution record.

## 🗂️ Project structure

Just the pieces that matter to a reader deciding whether to install:

```
my-aisy-toolkit/
├── ai-toolkit/
│   ├── skills/          # shared, literal SKILL.md sources
│   ├── agents/          # native Claude Markdown and Codex TOML
│   ├── instructions/    # managed block that setup adds to AGENTS.md
│   └── observability/   # opt-in hook writer and its activation script, not installed by setup-ai
├── catalog.yaml
├── setup-ai.md
├── setup-other.md       # experimental route for other platforms
└── README.md
```

## 📝 Good to know

**Re-installing or updating.** Re-running setup brings the latest catalog and updates only selected `aisy-` destinations whose literal bytes changed. It does not migrate, rename, or delete historical unprefixed installations. If it finds the older dotted names (`aisy.<name>`, including the old global launcher), it lists them and deletes them only if you confirm; otherwise they stay as duplicates.

**Repository instructions.** Setup also adds a managed block to the root `AGENTS.md`, between `aisy-toolkit:begin` and `aisy-toolkit:end` markers, that tells your agent what was installed and that local observability is optional. For Claude Code, `CLAUDE.md` imports it with `@AGENTS.md`. Missing files are normally created without asking. Setup asks one question, only when needed, before appending the block to an existing `AGENTS.md`, adding the import when your existing Claude instructions lack it, or changing a block that differs from the current one (overwrite it, realign it keeping your additions, or leave it). If you decline appending the block or adding the import, no instruction file is created or modified. Nothing you wrote outside the block is changed. A file that is a link or has broken markers is left alone and reported. Codex CLI only runs never read or write `CLAUDE.md`, and Codex CLI installs warn you when `AGENTS.override.md` or an `AGENTS.md` over 32 KiB may keep Codex from loading the block.

**Previously installed launchers.** A global `aisy-setup-ai` launcher installed before this step existed does not manage these files. Run the prompt in [Quick Setup](#-quick-setup) again and accept the launcher to replace it.

**Local destinations and launcher**

| Target | Local skills | Native agents | Root instructions | Optional global launcher |
|-------|--------------|---------------|-------------------|--------------------------|
| Claude Code | `.claude/skills/aisy-<name>/SKILL.md` | `.claude/agents/<name>.md` | `AGENTS.md`, imported from `CLAUDE.md` | `~/.claude/commands/aisy-setup-ai.md` → `/aisy-setup-ai` |
| Codex CLI | `.agents/skills/aisy-<name>/SKILL.md` | `.codex/agents/<name>.toml` | `AGENTS.md` | `~/.codex/skills/aisy-setup-ai/SKILL.md` → `$aisy-setup-ai`; fallback to `~/.agents/skills/aisy-setup-ai/SKILL.md` only when `.codex/` is absent and `.agents/` exists |

The global launcher is offered only once, after local installation, and only for the selected target (for explicit `both`, once for both selected destinations). A missing global root is reported and never created. Launchers do not fetch `setup-ai.md` or self-update.

The final report names created and updated paths, counts unchanged artifacts, details failures, gives the state of `AGENTS.md` and `CLAUDE.md`, and separately states the automatic utils, confirmed target and profile, launcher result, download method, and any discovery limitation. Application code is left alone.

### Verify a Codex skill update

1. Open Codex from the root of the project or worktree you want to update. Invoke `$aisy-implement-feature` and ask Codex to report the loaded `SKILL.md` path and whether the skill contains the optional execution record instructions for `.aisy/execution`. Request inspection only. In the local session record, the native `<skill>` block for that invocation shows the resolved path and attached content. Look under `sessions/` in your Codex home (`$env:CODEX_HOME` in PowerShell, normally `~/.codex` when unset). The expected project path is `.agents/skills/aisy-implement-feature/SKILL.md`.
2. Download the same raw artifact from `main` that the launcher uses and compare the file bytes by SHA-256. From the project root in PowerShell, run the following. Record the hashes before updating. To compare a different loaded copy, add its absolute path to the `Get-FileHash` invocation.

   ```powershell
   $catalogSkill = New-TemporaryFile
   $projectSkill = '.agents/skills/aisy-implement-feature/SKILL.md'
   $skillUrl = 'https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/skills/implement-feature/SKILL.md'
   Invoke-WebRequest -UseBasicParsing -Uri $skillUrl -OutFile $catalogSkill.FullName -ErrorAction Stop
   Get-FileHash -Algorithm SHA256 -LiteralPath $catalogSkill.FullName, $projectSkill
   ```

3. Invoke `$aisy-setup-ai` in that project and select the displayed `default` profile. Check the report for the destination and any download or write failures. The launcher compares the downloaded bytes with the installed file, replaces differing bytes, and verifies the file it wrote. Updating the project keeps the installed global launcher. To replace the launcher itself, follow [Quick Setup](#-quick-setup) and opt in again.
4. Repeat the `Get-FileHash` command and check that the project copy matches the downloaded artifact. If `main` advanced between downloads, download the reference again and check against the SHA-256 of the bytes fetched by the launcher. Start a fresh Codex session from the same directory and repeat the inspection in step 1. Confirm that the resolved path is the updated project path and that the attached content includes `.aisy/execution`. If Codex reports a different path, hash the file at that path to identify the version actually loaded. That path may point to a user-level copy or a copy under a different project root.

The Windows PowerShell test with Codex CLI 0.178.0 started with an older project file that lacked `.aisy/execution`. The `default` update used `curl.exe` after the Node.js download check failed on local certificate validation. The project SHA-256 then matched the `main` download, and a fresh session loaded the project file with the execution record instructions. [T01 verification](specs/20261217-eventos-de-codex-en-worktrees/verification.md#t01--actualización-de-la-copia-efectiva-de-codex)

## 🤝 Code of Conduct

This project follows a [Code of Conduct](CODE_OF_CONDUCT.md). By participating, you're expected to uphold it.
