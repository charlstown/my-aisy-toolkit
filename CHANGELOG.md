# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Setup now adds a managed instruction block to the root `AGENTS.md`, sourced
  from `ai-toolkit/instructions/agents-block.md` and declared in
  `catalog.yaml` under `instructions`. For Claude Code, `CLAUDE.md` imports it
  with `@AGENTS.md`; Codex CLI only runs never touch `CLAUDE.md`, and the
  **Other** route adds the block only when official documentation confirms
  that the platform reads `AGENTS.md`.

### Changed

- Setup asks before appending the block to an existing `AGENTS.md`, adding
  the import to existing Claude instructions, or changing a block that differs
  from the source. The three fixed decisions of a run are unchanged.
- Previously installed `aisy-setup-ai` launchers do not perform this step:
  run the setup prompt again and accept the launcher to replace them.

## [1.0.0] - 2026-08-03

### Added

- `ui-ux` profile, an alternative catalog adding `ui-spec` and `clarify-uix`
  to the `default` skill set for teams that want a dedicated UI/UX design
  pass.
- Optional `utils` skill pack (`digest`, `grill-me`, `for-dummies`),
  installable on top of any profile via `catalog.yaml`'s `packs` section.

### Removed

- `grill-me` skill removed from the `default` profile catalog (10 skills now,
  down from 11); its source files (`ai-toolkit/default/commands/grill-me.md`,
  `.claude/commands/grill-me.md`) were deleted. Existing installs that already
  had `/grill-me` are unaffected — `setup-ai` never uninstalls skills a repo
  already has.

## [0.1.0] - 2026-08-01

### Added

- `default` profile catalog with 11 skills in `ai-toolkit/default/commands/`
  (`constitution`, `product-spec`, `tech-spec`, `roadmap`, `new-issue`,
  `specify-feature`, `clarify-feature`, `grill-me`, `plan-feature`,
  `implement-feature`, `clean-feature`) and 6 subagents in
  `ai-toolkit/default/agents/` (`architect`, `code-developer`,
  `test-developer`, `tester`, `ui-developer`, `judge`).
- `catalog.yaml` manifest listing the `default` profile's commands and agents.
- `setup-ai.md` installer for setting up the toolkit in a project.
- `README.md` and `README-ES.md` project documentation.
- Repository versioning: `VERSION` file, `CHANGELOG.md`, and a dynamic
  tag-based version badge.
