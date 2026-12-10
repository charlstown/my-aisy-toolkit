# Detailed catalog

## `aisy-setup-ai` and this catalog

The [main README](../README.md) explains how to run `aisy-setup-ai`. It is a plain-text, dependency-free instruction flow, not an executable installer: the agent reads the root `catalog.yaml` literal manifest and copies the declared bytes. For Claude Code, Codex CLI, and Both, the flow makes exactly three decisions: target, displayed profile, and optional global-launcher authorization. `both` is valid only when explicitly selected and is never inferred from folders.

**Other (experimental)** has its own instructions, [setup-other.md](../setup-other.md). It works at project scope, writes to the product's officially documented destinations, and offers no launcher. It takes agents only from `agents.claude` and omits any whose tool list the destination cannot match or narrow.

Every newly installed skill uses `aisy-<name>`, except where Other renames it to meet the destination's documented rules. Existing unprefixed folders are neither migrated, renamed, nor deleted. Older `aisy.<name>` installs are listed and deleted only after confirmation. `packs.utils` is added automatically to every selected profile; it does not add a fourth decision.

## What to install

| If you need… | Choose… | You will get |
|---|---|---|
| The complete feature workflow and a quick path for localized bug fixes | **`default`** | 10 skills and 6 specialized agents. |
| The above plus interface design and UI/UX decision clarification | **`ui-ux`** | Everything in `default` + 2 UI/UX skills. |
| Extra help to research, understand, or review documents | **`utils`** | An automatic pack of 3 skills, installed with either profile. |

The tables below describe every installed item.

## Skill profiles

### `default` profile

This profile covers the full spec-driven development workflow and localized fixes.

| Skill | What it does |
|---|---|
| `aisy-constitution` | Creates the project's documentation foundation by running ProductSpec, TechSpec, and roadmap in the correct order. |
| `aisy-product-spec` | Defines or updates the vision, users, scope, and deliverables in `specs/product-spec.md`. |
| `aisy-tech-spec` | Documents the technical solution—stack, architecture, data, integrations, and operations—in `specs/tech-spec.md`. |
| `aisy-roadmap` | Turns the ProductSpec and TechSpec into phases, dependencies, and completion criteria in `specs/roadmap.md`. |
| `aisy-new-issue` | Investigates a bug or feature request and opens a well-documented GitHub issue. |
| [`aisy-quick-fix`](skills/quick-fix/SKILL.md) | Reproduces and verifies a localized bug fix from a description or existing issue, on a working branch. |
| `aisy-specify-feature` | Turns an idea, issue, URL, document, or roadmap into a numbered folder with `requirements.md`. |
| `aisy-plan-feature` | Generates an actionable `plan.md` from requirements and assigns each task to the right agent. |
| `aisy-implement-feature` | Executes pending plans and manages dependencies, retries, and task status. |
| `aisy-clean-feature` | Aligns root specs with a completed feature, archives its folder, and closes the related issue. |

Use `/aisy-quick-fix` in Claude Code or `$aisy-quick-fix` in Codex CLI. When the correction affects architecture, public contracts, data, or permissions, the skill preserves the work and hands it off to the full workflow.

### `ui-ux` profile

Includes **everything in the `default` profile** and adds these two skills for designing and refining the interface.

| Additional skill | What it does |
|---|---|
| `aisy-ui-spec` | Designs a screen from the top down: content, layout, interaction, states, devices, and accessibility; writes `specs/ui-spec.md`. |
| `aisy-clarify-uix` | Resolves UI/UX decisions in `requirements.md` through structured question rounds. |

### Automatic `utils` pack

This pack belongs to neither profile. When `catalog.yaml` declares `packs.utils`, every entry is automatically installed alongside `default` or `ui-ux`; its destinations use the `aisy-` prefix to avoid collisions with skills in the target repository.

| Skill | What it does |
|---|---|
| `aisy-clarify` | Finds the *gaps*, inconsistencies, and open decisions in any document, resolves them with you, and consolidates the decisions in the file. |
| `aisy-digest` | Researches an uncertain question or decision, asks only the necessary questions, and concludes with a reasoned recommendation and alternative. |
| `aisy-for-dummies` | Explains concepts, links, or documents in a teaching-oriented way, with examples and optional resources. |

## Native agents

Each profile installs the same six roles. Their responsibility is equivalent, but Claude uses Markdown files and Codex uses TOML files; neither variant is translated or generated from the other.

| Agent | Responsibility | Claude Code | Codex CLI |
|---|---|---|---|
| `architect` | Investigates, compares alternatives, and designs a solution with decisions and actionable steps. | `agents/claude/architect.md` | `agents/codex/architect.toml` |
| `code-developer` | Implements changes from a plan and verifies compilation or relevant checks. | `agents/claude/code-developer.md` | `agents/codex/code-developer.toml` |
| `test-developer` | Designs and writes tests without running the suite. | `agents/claude/test-developer.md` | `agents/codex/test-developer.toml` |
| `tester` | Runs tests, checks real behavior, and diagnoses failures. | `agents/claude/tester.md` | `agents/codex/tester.toml` |
| `ui-developer` | Designs and implements accessible, responsive interfaces. | `agents/claude/ui-developer.md` | `agents/codex/ui-developer.toml` |
| `judge` | Reviews completed work and returns `PASS` or `CHANGES_REQUESTED`. | `agents/claude/judge.md` | `agents/codex/judge.toml` |

## Installation destinations

| Artifact | Claude Code | Codex CLI |
|---|---|---|
| Any skill | `.claude/skills/aisy-<name>/SKILL.md` | `.agents/skills/aisy-<name>/SKILL.md` |
| Native agent | `.claude/agents/<name>.md` | `.codex/agents/<name>.toml` |

For a single-target installation, only that target's local directories are accessed. Explicit `both` installs both sets. After the local copy for Claude Code, Codex CLI, or Both, the third and final decision asks once whether to install the selected target's global launcher:

| Target | Global destination | Invocation |
|---|---|---|
| Claude Code | `~/.claude/commands/aisy-setup-ai.md` | `/aisy-setup-ai` |
| Codex CLI | `~/.codex/skills/aisy-setup-ai/SKILL.md`; fallback `~/.agents/skills/aisy-setup-ai/SKILL.md` only if `.codex/` is absent and `.agents/` exists | `$aisy-setup-ai` |

The installer never creates a missing global root. Its launchers reuse the retained local template, never fetch `setup-ai.md`, and never self-update. The final report lists created and updated paths, an unchanged count, failures with causes, automatic utils, target and profile, launcher outcome, download method, and any discovery limitation.

## Maintenance

- Change a skill only in `skills/<name>/SKILL.md`, then review its path in the root `../catalog.yaml`; do not move or duplicate the manifest.
- Change an agent only in its corresponding native variant.
- When profiles or utils change, check that `default`, `ui-ux`, and `utils` retain their intended coverage for both platforms.

The repository's mandatory maintenance rules are in [`../AGENTS.md`](../AGENTS.md).
