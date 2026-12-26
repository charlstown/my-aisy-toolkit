# Local observability (optional)

Native hooks in Claude Code and Codex CLI write structured events to JSONL files inside your repository's Git directory. Reports combine them with verified skill invocations, plan results and review evidence. Capture is off by default. On the first compatible installation, `setup-ai.md` or the native launcher offers to enable it. Toolkit updates keep the repo's observability settings.

| Runtime | Status |
|---|---|
| Claude Code | Verified on 2.1.339 with this adapter in non-interactive `claude -p` sessions (2026-12-08). Real sessions on 2.1.346, also in a new worktree, recorded events (2026-12-13). |
| Codex CLI | Native hook capture tested on 0.174.0 in an interactive session with a simulated local provider (2026-12-08). The test used a temporary profile and the standard project and hook trust prompts. A real session in a new worktree recorded events (2026-12-13, version not recorded). Windows `workspace-write` on 0.180.0 recorded v2 invocations with a simulated provider on `unelevated` and `mxc`, and with an authenticated provider on `unelevated` (2026-12-26). |

The [authenticated Codex test](https://github.com/charlstown/my-aisy-toolkit/blob/70a179508d10de17257c83d628b1969114959c09/specs/20261219-observabilidad-de-las-skills/verification.md#t11--flujo-autenticado-de-codex-tras-t13) used a temporary profile with approved hooks. The operator reminded the agent to follow the signal format. Report identified the three installed skill fingerprints, two completed documents and one deliberately partial implementation. Three agent labels containing slashes were rejected. Live validation of v2 in Claude Code remains open in [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111).

In the 2026-12-13 sessions (Git 2.52, `post-checkout` file route), a worktree made with `git worktree add` without `Enable` recorded events for both runtimes with the hooks and writer installed at the time. The Git config route for Git 2.54 or later has CI coverage. Live agent sessions have yet to verify that route and the trust prompts in a new worktree.

These versions are the reference used for testing, not a minimum. Capture requires Windows with `powershell.exe` (Windows PowerShell 5.1) and a Git repository. macOS and Linux are not supported. Outside Git there is no observability and there are no worktrees to run tasks in parallel.

## Where the data is

Scripts, config, logs and retained aggregates are in `<git-common-dir>/aisy/observability/`, shared by every worktree of the clone. `<git-common-dir>` is the output of:

```
git rev-parse --path-format=absolute --git-common-dir
```

It is normally the `.git` folder of the main checkout, also when you work in a linked worktree. `.git` is hidden in Explorer: paste the path into its address bar.

## Enable, disable, remove, status

If you deferred activation, ask your agent **Enable observability** in a new session. The managed repository instructions point it to the Enable action, and it asks for the runtime only if you have yet to specify one.

Paste this into your agent, inside the repository, and pick an action:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

The agent follows [setup-observability.md](setup-observability.md): it asks, downloads two scripts, checks their SHA-256 and runs [Set-Observability.ps1](Set-Observability.ps1), which makes every change. You can also run it yourself from your repository, with `Observe.ps1` next to it:

```
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File <folder>\Set-Observability.ps1 -Action Enable -Runtime claude
```

`Enable`, `Disable` and `Remove` require `-Runtime claude`, `-Runtime codex` or `-Runtime both` and act on the whole clone, whichever worktree you run them from. `Disable -Worktree` scopes Disable to its current worktree. Omit `-Runtime` on Status, Report and ClearHistory.

| Action | Effect |
|---|---|
| `Enable` | Installs the scripts, creates or updates the config, excludes the hooks files from Git, checks the hook command and appends hooks in every worktree without changing yours. Clears the `Disable -Worktree` marks of the chosen runtimes and sets up [inheritance by new worktrees](#new-worktrees). Safe to run again. |
| `Disable` | Turns the runtime off in the config and takes the toolkit's hooks out of every worktree. With no runtime left, also removes the Git hook. Script, config and logs stay; an outdated installed writer may be replaced. |
| `Disable -Worktree` | Stops capture only for sessions started in the current worktree. Hooks and config stay. There is no per-worktree enable: the next `Enable` for that runtime clears the mark. |
| `Remove` | Like `Disable`, and also deletes the scripts, config and worktree marks once no runtime is enabled and no hook in any worktree runs the script. Logs and exclusions stay. |
| `Status` | Writes nothing. Shows the data paths, the clone state (`enabled`, `paused`, `off` or `unknown`), whether each runtime captures in the current worktree and why not, and whether new worktrees inherit capture. |
| `Report` | Prints the local Markdown report for the retained period. |
| `ClearHistory` | Clears this clone's retained aggregates and records a cutoff. Original logs, execution records, plans and reviews are kept. |
| `Repair` | Adds the hooks of the runtimes listed in `runtimes` to the current worktree only, also while capture is paused. It turns nothing on and clears no mark. The Git hook runs it; you can too. |

A hooks file that Git tracks or does not ignore, that cannot be parsed as JSON, or that goes through a link, is left untouched. If a run fails, the files it changed are restored. When the script edits a JSON file it keeps every key and value, but re-indents it.

Exit code 0 means done. Exit code 1 means a runtime or a worktree was skipped (the others are done), or the run failed and was undone; the output says why. Two skips are reported but keep exit code 0: in `Enable`, Codex in a linked worktree that has a `.codex` folder (it uses the main checkout's hooks); in `Enable`, `Disable` and `Remove`, a locked worktree whose folder is missing. `Repair` always exits 0, and `Status` exits 1 only when it cannot run, such as outside a Git working tree.

To pause capture in every worktree without removing hooks, set `"enabled": false` in the config file. Each event still starts a PowerShell process.

Accept the workspace trust prompt in Claude Code. In Codex CLI, trust the project and review the hooks in `/hooks`. Codex stores trust for the hook command, so changing `Observe.ps1` does not trigger a new review.

The hook command uses `-ExecutionPolicy RemoteSigned` for its own process. It will not run a script that carries a download mark, and a group policy can override it.

## Reports and retained history

Ask for an **observability report** from your checkout, or run the verified `Set-Observability.ps1 -Action Report` from the [setup guide](setup-observability.md). The default report covers the current clone and its retained period. It groups observed results, rework and approvals by skill, runtime and verified skill version, and identifies missing evidence. Use `-From` and `-To` for an inclusive UTC date or timestamp range and `-Repository "C:\one|D:\two"` for multiple clones.

Completion counts verified completions among invocations with known outcomes. Initial approval counts first-round passes among batches whose first round returned `PASS` or `CHANGES_REQUESTED`. Final approval counts approved batches among approved or blocked batches. Missing measurements stay separate from observed zeroes. Compare known `SKILL.md` fingerprints within the same skill, runtime and clone. Affected tasks and proven causes of rework are reported separately.

Closed work is aggregated locally for `retentionDays` (seven days by default), measured from closure. Aggregates survive the removal of their worktree until that deadline. To retire the current clone's aggregates immediately, ask to **clear observability history**, or use `-Action ClearHistory` with the verified installer. Later observations can populate new aggregates, and the cutoff prevents replay of work closed before the clear.

For an existing capture installation, the verified download in the setup guide can run Report without reinstalling. If you also want to update the capture scripts and enable the chosen runtimes across the clone, request Enable. It installs both verified scripts together, resumes paused capture and clears exclusions for those runtimes.

## New worktrees

`Enable` registers a Git `post-checkout` hook that runs `Repair` in a new worktree, so it captures from the first session:

| Git | Where the hook goes |
|---|---|
| 2.54 or later | `hook.aisy-observability` in the clone's Git config. It runs next to your own hooks, also with `core.hooksPath`. Verified in Windows CI with Git 2.56.1, pending in live agent sessions. |
| Older | `.git/hooks/post-checkout`, only if that place is free. With your own `post-checkout` or `post-checkout.exe`, or with `core.hooksPath`, there is no automatic inheritance. |

`Enable` warns when it cannot install the hook, without changing the exit code. Your hooks are never moved or edited. To add the hooks to a worktree yourself, run this inside it (`Status` prints it with the full path):

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File "$(git rev-parse --path-format=absolute --git-common-dir)/aisy/observability/Set-Observability.ps1" -Action Repair
```

Limits:

- **Older Git with a busy hook (see above).** Update Git and run `Enable`; until then, run `Repair` in each new worktree.
- **`git worktree add --no-checkout`** does not run the hook. The worktree is set up on its first `git checkout <branch>`, or with `Repair`.
- **`claude --worktree` and `EnterWorktree`.** Claude Code copies its own hooks, so Claude records; Codex does not until `Repair`.
- **`codex --worktree`** (from the Codex 0.175 source, untested): neither runtime records until `Repair`.
- **Codex needs a `.codex` folder** in the worktree and then uses the hooks of the main checkout (tested on 0.175). A team that tracks a file in `.codex/` (for example `.codex/.gitkeep`) gets Codex capture in every worktree; the toolkit never does this, and it does not help Claude Code.
- **Tracked hooks files.** A worktree whose branch tracks `.claude/settings.local.json` does not record Claude Code. If the main checkout tracks `.codex/hooks.json`, Codex records nowhere.
- **Start sessions at the worktree root.** On Windows, Claude Code reads settings only from the folder where the session starts. Codex from a subfolder is untested.
- **After `git clean -fdx`** the hooks files are gone and the Git hook does not add them again: run `Repair`.
- **Older Git installations.** A tool that uses a Git older than 2.54 ignores the config hook, without any warning.

## Files in your repository

`.git/` stands for `<git-common-dir>`.

| Path | Content | Scope |
|---|---|---|
| `.git/aisy/observability/Observe.ps1` | Writer script | Clone |
| `.git/aisy/observability/Set-Observability.ps1` | Copy of the setup script, used by `Repair` | Clone |
| `.git/aisy/observability/post-checkout` | Script run by the Git hook | Clone |
| `.git/aisy/observability/config.local.json` | Settings | Clone |
| `.git/aisy/observability/logs/*.jsonl` | Events | Clone |
| `.git/aisy/observability/history.json` | Retained aggregates and the cutoff after `ClearHistory` | Clone |
| `.git/config` section or `.git/hooks/post-checkout` | Git hook | Clone |
| `.git/aisy/observability-worktree/` (main), `.git/worktrees/<id>/aisy/observability-worktree/` (linked) | `off.claude`, `off.codex` and `checked` marks | Worktree |
| `.claude/settings.local.json` | Claude Code hooks | Working tree |
| `.codex/hooks.json` | Codex CLI hooks | Working tree; Codex uses the main checkout's |

The script lives under `.git/` so that no checkout, branch or pull can replace the code your hooks run. Removing a linked worktree keeps the logs; deleting the main checkout deletes them with `.git`.

Hooks use the absolute path of the script. After moving the repository, run `git worktree repair` if you have linked worktrees, then `Enable`; Codex asks for trust again.

### Configuration

```json
{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7, "runtimes": ["claude"]}
```

| Key | Meaning |
|---|---|
| `enabled` | Capture runs only if this is exactly `true`. |
| `runtimes` | Runtimes that capture: `claude`, `codex` or both. Managed by the script. A config without this key, from an earlier version, captures both. |
| `level` | `basic`, or `diagnostic` to add the `error` classification. |
| `rotationBytes` | Size at which a log file is closed (default 10 MB). |
| `retentionDays` | Days a closed file is kept (default 7, range 1-36500). |

Native sessions and explicit skill invocations each have their own `<hash>.current.jsonl`. Rotation renames it to a closed segment. A `.current` file with no writes for the whole retention period also counts as closed. Expired closed files are deleted when a session starts and after a rotation.

### Check the Git exclusions

The hooks files are excluded in the clone's `info/exclude`, not in `.gitignore`. From the repository root:

```
git check-ignore -v -- .claude/settings.local.json .codex/hooks.json
```

Each file you use should be listed with a rule that does not start with `!`.

## Query the logs

From any folder of a working tree, in PowerShell. A hook killed mid-write can leave a truncated line, so this skips invalid ones:

```powershell
$logs = Join-Path (git rev-parse --path-format=absolute --git-common-dir) 'aisy/observability/logs'
$events = Get-ChildItem $logs -Filter *.jsonl -ErrorAction SilentlyContinue |
    Get-Content -Encoding UTF8 |
    ForEach-Object { try { $_ | ConvertFrom-Json -ErrorAction Stop } catch {} }

# Submitted prompts or turns (v1)
$events | Where-Object event -eq 'UserPromptSubmit' | Group-Object runtime -NoElement

# Recorded skill starts (v2). Use Report for verified outcomes and retained history.
$events | Where-Object { $_.schema_version -eq 2 -and $_.event -eq 'start' } |
    Group-Object runtime, skill, skill_sha256 -NoElement

# Tool calls and duration
$events | Where-Object { $null -ne $_.duration_ms } | Group-Object tool | ForEach-Object {
    $time = $_.Group | Measure-Object duration_ms -Sum -Average
    [pscustomobject]@{ tool = $_.Name; calls = $_.Count; total_ms = $time.Sum; avg_ms = [math]::Round($time.Average) }
}

# Failures
$events | Where-Object outcome -eq 'failed' | Group-Object runtime, event, tool -NoElement

# Reported tokens. Do not add up across runtimes: the same name measures different things.
$events | Where-Object tokens | ForEach-Object {
    [pscustomobject]@{ runtime = $_.runtime; model = $_.model; input = $_.tokens.input_tokens; output = $_.tokens.output_tokens }
}
```

## Event schema (version 1)

One JSON object per line, UTF-8. A field without valid data is omitted: there are no `null`s, defaults or estimates.

| Field | Meaning |
|---|---|
| `schema_version` | `1` |
| `observed_at` | UTC time the hook processed the event, not when it happened |
| `runtime` | `claude` or `codex` |
| `level` | `basic` or `diagnostic` |
| `event` | Native hook event name |
| `session_id` | Native session ID |
| `execution_id` | `prompt_id` (Claude Code) or `turn_id` (Codex); absent on `SessionStart` |
| `skill` | Only on the event that proves the invocation |
| `tool`, `tool_call_id` | Native tool name and call ID |
| `agent_id`, `agent_type` | Subagent |
| `model` | Model reported by the event |
| `outcome` | `completed`, `failed` or `cancelled` |
| `duration_ms` | Tool duration reported by the runtime |
| `tokens` | Native token counters, not renamed or summed |
| `error` | `diagnostic` only: `type`, plus `code` or `interrupted` when available |

**Correlation.** Events sharing an `execution_id` belong to the same prompt or turn. That does **not** attribute them to a skill used in it: unrelated tools and subagents share the ID. `skill` is never carried over to other events.

### Availability per runtime

| Data | Claude Code | Codex CLI with a simulated local provider |
|---|---|---|
| Session and execution | Yes | Yes |
| Skill | Only on its own event: project skills invoked with `/`, or any call through the `Skill` tool | No |
| Tool and call ID | Yes | Yes |
| Duration | Tool calls only; no turn, skill or session duration | No |
| Outcome | Tools and `Skill`; `StopFailure` unverified | Model requests |
| Subagents | Yes, including a tool call made inside a subagent (`claude -p`) | Unverified |
| Model and tokens | Subagents only, not the main session | Model on recorded events, token counts on `PostModelRequest` from the simulated provider |
| Cost | No | No |

## Explicit invocation signals (version 2)

Each skill uses `Observe.ps1` when local capture is enabled. Claude Code uses `-Invocation` directly. Codex on Windows uses `-Signal` when the installed writer supports it. The sandbox reads the chosen skill and any evidence files, validates the signal and prints a receipt with identifiers and fingerprints. The trusted asynchronous `PostToolUse` hook accepts only the dedicated PowerShell pipeline for that installed writer. It checks the receipt against the request, clone, current configuration and exclusions, validates the fields again and deduplicates `signal_id`. It never executes the command or opens paths supplied by the tool. A receipt alone does not establish that the hook ran or the invocation finished.

The hook keeps its ordinary v1 event. Separate v2 records track `start`, `activity` and `end` for one `invocation_id`. The feature specification and planning skills require before/after evidence and a matching selection and delivery. A missing close leaves the outcome unknown. Commands from an unsupported shell, overlapping asynchronous hooks, or changed permissions can leave gaps. Request Report to check coverage. Keep the existing sandbox restrictions and review hooks as usual.

## What is never logged

Prompts, responses, tool input and output, command arguments, error messages, paths and transcripts. For Codex invocation capture only validated structured metadata from a dedicated signal is retained. IDs and names that do not look like plain labels, or that look like secrets, are dropped.

## Limitations

- **`Stop` is best-effort.** All hooks are asynchronous so they do not delay the agent, and `claude -p` cancels pending ones when it exits: `Stop` and `StopFailure` are usually missing there, and the last events can be lost. Count submitted prompts or turns with `UserPromptSubmit` and skill invocations with `Report`. `SessionEnd` is not registered.
- **Events can be lost** when a session closes, when a writer waits more than 1 second for its file, or when the log folder is not writable. Failures are silent so the agent keeps working.
- **Line order is not event order.** Do not derive fine-grained timings from `observed_at`.
- **Overhead.** Each event starts one PowerShell process (under 1 second of background work on the test machine).
- **Cost is not recorded** by either runtime's hooks, and nothing is estimated.
- **Codex CLI.** The interactive test observed `Stop` after the turn finished. The authenticated test did not verify per-agent attribution, `mxc`, hook reloading or abrupt shutdown. Native hooks alone cannot attribute a turn to a skill. In a bare repository Codex is skipped.
- If the Codex project already declares `[hooks]` in `.codex/config.toml`, Codex loads both sources and warns about it.
