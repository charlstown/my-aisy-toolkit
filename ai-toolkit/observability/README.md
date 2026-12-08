# Local observability (optional)

Native hooks in Claude Code and Codex CLI that write structured events to JSONL files inside your repository. It is off by default, needs no service or extra dependency, and `setup-ai.md` does not install it.

| Runtime | Status |
|---|---|
| Claude Code | Verified on 2.1.339 with this adapter in non-interactive `claude -p` sessions (2026-12-08). Interactive sessions and the workspace trust prompt are unverified. |
| Codex CLI | Native hook capture tested on 0.174.0 in an interactive session with a simulated local provider (2026-12-08). The test used a temporary profile and the standard project and hook trust prompts. |

These versions are the reference used for testing, not a minimum. Capture requires Windows with `powershell.exe` (Windows PowerShell 5.1). macOS and Linux are not supported.

## Enable, disable, remove

Paste this into your agent, inside the repository, and pick an action:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

The exact steps are in [setup-observability.md](setup-observability.md).

| Action | Effect |
|---|---|
| Enable | Copies `Observe.ps1`, creates or updates the local config, adds Git exclusions and appends hooks without changing yours. |
| Disable | Sets `"enabled": false`. Nothing is logged, but each hook still starts a PowerShell process. |
| Remove | Takes out only the toolkit's hooks. Script, config, logs and exclusions stay; delete `.aisy/observability/` yourself if you no longer want them. |

You can also disable by hand: set `"enabled": false` in the config file.

Accept the workspace trust prompt in Claude Code. In Codex CLI, trust the project and review the hooks in `/hooks`. Codex stores trust for the hook command, so changing `Observe.ps1` does not trigger a new review.

The hook command uses `-ExecutionPolicy RemoteSigned` for its own process. It will not run a script that carries a download mark, and a group policy can override it.

## Files in your repository

| Path | Content |
|---|---|
| `.aisy/observability/Observe.ps1` | Writer script |
| `.aisy/observability/config.local.json` | Settings |
| `.aisy/observability/logs/*.jsonl` | Events |
| `.claude/settings.local.json` | Claude Code hooks |
| `.codex/hooks.json` | Codex CLI hooks |

Activation is per working tree: a new worktree starts with capture off.

### Configuration

```json
{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7}
```

| Key | Meaning |
|---|---|
| `enabled` | Capture runs only if this is exactly `true`. |
| `level` | `basic`, or `diagnostic` to add the `error` classification. |
| `rotationBytes` | Size at which a log file is closed (default 10 MB). |
| `retentionDays` | Days a closed file is kept (default 7, range 1-36500). |

Each session writes its own `<hash>.current.jsonl`. Rotation renames it to a closed segment. A `.current` file with no writes for the whole retention period also counts as closed. Expired closed files are deleted when a session starts and after a rotation.

### Check the Git exclusions

Exclusions go in the clone's `info/exclude`, not in `.gitignore`. From the repository root:

```
git check-ignore -v -- .aisy/observability/config.local.json .aisy/observability/logs/check.jsonl .claude/settings.local.json .codex/hooks.json
```

Each path you use should be listed with a rule that does not start with `!`.

## Query the logs

From the repository root, in PowerShell. A hook killed mid-write can leave a truncated line, so this skips invalid ones:

```powershell
$events = Get-ChildItem .aisy/observability/logs -Filter *.jsonl -ErrorAction SilentlyContinue |
    Get-Content -Encoding UTF8 |
    ForEach-Object { try { $_ | ConvertFrom-Json -ErrorAction Stop } catch {} }

# Executions (one per prompt in Claude Code, per turn in Codex)
$events | Where-Object event -eq 'UserPromptSubmit' | Group-Object runtime -NoElement

# Skill usage
$events | Where-Object skill | Group-Object runtime, skill -NoElement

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

## What is never logged

Prompts, responses, tool input and output, command arguments, error messages, paths and transcripts. Of the tool input only the skill name is read. IDs and names that do not look like plain labels, or that look like secrets, are dropped.

## Limitations

- **`Stop` is best-effort.** All hooks are asynchronous so they do not delay the agent, and `claude -p` cancels pending ones when it exits: `Stop` and `StopFailure` are usually missing there, and the last events can be lost. Count executions with `UserPromptSubmit`. `SessionEnd` is not registered.
- **Events can be lost** when a session closes, when a writer waits more than 1 second for its file, or when the log folder is not writable. Failures are silent so the agent keeps working.
- **Line order is not event order.** Do not derive fine-grained timings from `observed_at`.
- **Overhead.** Each event starts one PowerShell process (under 1 second of background work on the test machine).
- **Cost is not recorded** by either runtime's hooks, and nothing is estimated.
- **Codex CLI.** The interactive test observed `Stop` after the turn finished. Authenticated providers, subagent hooks, hook reloading and abrupt shutdown remain unverified. Codex cannot attribute recorded events to skills.
- If the Codex project already declares `[hooks]` in `.codex/config.toml`, Codex loads both sources and warns about it.
