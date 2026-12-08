# Set up optional local observability

Turn local hook logging on or off for one repository by asking an AI agent to fetch and follow this file:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

This is separate from `setup-ai.md`: nothing here is installed unless the user asks for it. Schema, queries and limitations are in the [observability README](https://github.com/charlstown/my-aisy-toolkit/blob/main/ai-toolkit/observability/README.md).

Native hooks were tested in interactive Codex CLI 0.174.0 with a simulated local provider and a temporary profile. Authenticated providers, subagent hooks, hook reloading and abrupt shutdown remain unverified.

---

## Instructions for the agent

Work only inside the current Git working tree. Never write global or user configuration (`~/.claude/`, `~/.codex/`), never write `.claude/settings.json` or `.gitignore`, never change an execution policy, and never accept a trust prompt for the user.

Ask with `AskUserQuestion` in Claude Code or `ask_user_question` in Codex CLI when it is available; otherwise ask conversationally and wait. In Codex, keep exactly one question pending per turn, with numbered options. Ask in the language of the user's last message (English if none can be detected). A missing or ambiguous answer is asked again; nothing is written until it is answered.

### Step 1 — preconditions

Run `git rev-parse --show-toplevel`. If it fails, stop without writing: keeping the files out of Git is part of the contract. Use that directory as `<root>` and run every command below from it.

If `<root>/.aisy`, `<root>/.aisy/observability` or anything inside it is a reparse point (symbolic link or junction), stop without writing.

### Step 2 — choose the action

```
What should I do with local observability in this repository?

  1. Enable
  2. Disable (stop logging, keep the hooks)
  3. Remove (take the hooks out, keep config and logs)
```

For **Disable**: if `.aisy/observability/config.local.json` does not exist, report that capture is already off and stop. Otherwise change only the value of `enabled` to `false`, keep every other setting, and report. Do not touch hooks, logs or exclusions, and skip the remaining steps. If the file is tracked by Git or is not valid JSON, leave it untouched and tell the user.

### Step 3 — choose the runtime (Enable and Remove)

```
Which agent?

  1. Claude Code
  2. Codex CLI (tested with a simulated local provider)
  3. Both (only if you explicitly want both)
```

Never infer the runtime from existing folders or from the agent you are running in.

| Runtime | `<rt>` | Hooks file |
|---|---|---|
| Claude Code | `claude` | `.claude/settings.local.json` |
| Codex CLI | `codex` | `.codex/hooks.json` |

For **Remove**, go to [Remove](#remove). The steps below are for **Enable**.

### Step 4 — check the executor

Capture needs Windows with `powershell.exe` (Windows PowerShell 5.1, part of Windows 10 and 11). Run:

```
powershell.exe -NoProfile -NonInteractive -Command "Get-ExecutionPolicy -List"
```

Stop without writing anything, and report that this machine has no compatible executor, if the platform is not Windows, the command cannot run, or `MachinePolicy` or `UserPolicy` is `Restricted` or `AllSigned` (a group policy overrides the hook's own setting). Do not substitute `pwsh`, `sh`, Python or Node.

### Step 5 — check what may be modified

Do all of these checks before writing anything:

- `git ls-files -- .aisy/observability` must print nothing. If it lists a file, stop.
- For each chosen runtime, `git ls-files -- <hooks file>` must print nothing. If the file is tracked, skip that runtime: changing it would share the activation with the team.
- If the hooks file exists, it must parse as a JSON object, `hooks` (when present) must be an object, and each event under it must be a list. Otherwise skip that runtime and leave the file as it is.
- For Codex, skip it if `<root>` contains `"` or `%`.
- If `.aisy/observability/config.local.json` exists, it must parse as a JSON object. Otherwise stop.

If no chosen runtime remains, stop without writing and explain why.

### Step 6 — copy the writer script

GET exactly `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/Observe.ps1` with a direct download that preserves the bytes (not a tool that converts or summarizes the page). Do not use a cache, memory, a remote listing or another path. If the download fails, report the method and the cause and stop: register no hooks.

Write those bytes to `.aisy/observability/Observe.ps1`. Create it if absent and overwrite it only if the bytes differ. Read it back and compare the bytes (for example with `Get-FileHash`). If they differ, stop and register no hooks.

### Step 7 — local configuration

If `.aisy/observability/config.local.json` does not exist, create it as UTF-8 without BOM:

```json
{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7}
```

If it exists, change only the value of `enabled` to `true`.

### Step 8 — Git exclusions

The exclude file is the one printed by `git rev-parse --git-path info/exclude`. It is local to this clone. Append only the lines that are missing, each on its own line, without changing the rest:

```
/.aisy/observability/
/.claude/settings.local.json
/.codex/hooks.json
```

Add the second line only for Claude Code and the third only for Codex CLI. Then verify each of these paths (the runtime ones only for the chosen runtime) with `git check-ignore -q -- <path>`, which must exit with code 0:

- `.aisy/observability/config.local.json`
- `.aisy/observability/logs/check.jsonl`
- `.claude/settings.local.json`
- `.codex/hooks.json`

`git check-ignore -v -- <path>` shows which rule applies. If a path is not ignored (for example a `!` rule in `.gitignore` re-includes it), set `enabled` to `false`, register no hooks and report the rule.

### Step 9 — register the hooks

Each registration is one group appended **at the end** of the event's list:

```json
{ "hooks": [ <handler> ] }
```

inside the hooks file's `hooks` object:

```json
{ "hooks": { "<Event>": [ { "hooks": [ <handler> ] } ] } }
```

No `matcher`. Create the file, the `hooks` object or an event list only when missing.

**Claude Code** — events: `SessionStart`, `UserPromptSubmit`, `UserPromptExpansion`, `PostToolUse`, `PostToolUseFailure`, `SubagentStart`, `SubagentStop`, `Stop`, `StopFailure`.

Handler, copied literally (Claude Code expands `${CLAUDE_PROJECT_DIR}`):

```json
{
  "type": "command",
  "command": "powershell.exe",
  "args": ["-NoLogo", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned", "-File", "${CLAUDE_PROJECT_DIR}/.aisy/observability/Observe.ps1", "-Runtime", "claude"],
  "async": true
}
```

**Codex CLI** — events: `SessionStart`, `UserPromptSubmit`, `PostToolUse`, `PostModelRequest`, `SubagentStart`, `SubagentStop`, `Stop`.

Handler, with `<root>` replaced by the absolute repository root using backslashes, JSON-escaped (`C:\\work\\repo`):

```json
{
  "type": "command",
  "command": "powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File \"<root>\\.aisy\\observability\\Observe.ps1\" -Runtime codex",
  "async": true,
  "timeout": 30
}
```

Codex rejects top-level keys other than `description` and `hooks`; add none.

**Rules for editing the hooks file**

- A handler is **ours** when its `command` followed by its `args`, with `\` read as `/` and quotes ignored, contains both `.aisy/observability/Observe.ps1` and `-Runtime <rt>`. Every other handler, group and key belongs to the user and must stay exactly as it was, in the same order.
- Re-running is idempotent. If an event already has our handler and it equals the template, leave it. If it differs, replace that handler where it is. If an event has more than one of ours, keep the first and remove the others. Never append a second one.
- If nothing needs to change, do not rewrite the file.
- Prefer editing the text with your file editing tool. If you re-serialize with a JSON library, keep every key and every array, including one-item and empty arrays (in Windows PowerShell 5.1, `ConvertTo-Json` needs `-Depth 100`).
- Write UTF-8 without BOM, then parse the file again. If it does not parse or a user entry changed, restore the original content and report the failure.

### Step 10 — smoke test

For each registered runtime, run the exact hook command with a synthetic event:

```powershell
$runtime = 'claude'   # or 'codex'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$root = (git rev-parse --show-toplevel) -replace '/', '\'
$flags = '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File'
$script = "$root\.aisy\observability\Observe.ps1"
$start = [Diagnostics.ProcessStartInfo]::new()
if ($runtime -eq 'claude') {
    $start.FileName = 'powershell.exe'
    $start.Arguments = "$flags `"$script`" -Runtime claude"
} else {
    # Codex runs the command string through cmd.exe.
    $start.FileName = $env:ComSpec
    $start.Arguments = "/C `"powershell.exe $flags `"$script`" -Runtime codex`""
}
$start.WorkingDirectory = $root
$start.UseShellExecute = $false
$start.RedirectStandardInput = $true
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
$process = [Diagnostics.Process]::Start($start)
$process.StandardInput.Write('{"hook_event_name":"SessionStart","session_id":"aisy-activation-check"}')
$process.StandardInput.Close()
$output = $process.StandardOutput.ReadToEnd()
$errors = $process.StandardError.ReadToEnd()
$process.WaitForExit()
$written = @(Get-ChildItem -LiteralPath "$root\.aisy\observability\logs" -Filter '*.current.jsonl' -ErrorAction SilentlyContinue |
    Where-Object { Select-String -LiteralPath $_.FullName -SimpleMatch '"session_id":"aisy-activation-check"' -Quiet })
$records = @($written | Get-Content -Encoding UTF8 | ForEach-Object { $_ | ConvertFrom-Json })
"exit=$($process.ExitCode) stdout=$($output.Length) records=$($records.Count) runtime=$($records.runtime)"
$errors
$written | Remove-Item
```

It passes with `exit=0 stdout=0 records=1` and the expected runtime. The last line deletes only the synthetic session's file.

If it fails, set `enabled` to `false`, remove the handlers you added in this run, and report the output. If the error says the script is not signed, the file carries a download mark: tell the user, and let them decide whether to inspect and unblock it.

### Step 11 — report

State:

- the paths written, per runtime registered or skipped (with the reason), and the verified exclusions;
- the executor and the smoke test result;
- pending manual steps:
  - **Claude Code:** accept the workspace trust prompt in an interactive session and start a new session (whether a running session reloads hooks is unverified);
  - **Codex CLI:** the user trusts the project and reviews the hooks with `/hooks`. The agent leaves `~/.codex/config.toml` alone. Codex stores trust for the hook command, so changing `Observe.ps1` does not trigger a new review. Mention the simulated provider test and its limits above;
- how to disable and remove (run these instructions again) and how to query the logs (see the observability README);
- that capture applies to this working tree only: another worktree needs its own activation;
- that `info/exclude` is invisible to the team and shared by all worktrees of the clone: if the user later wants to commit one of those hooks files, they must delete its line first.

## Remove

For each chosen runtime:

1. If the hooks file does not exist, report that there is nothing to remove. If it is tracked by Git or is not valid JSON, leave it untouched and report it.
2. Remove only handlers that are **ours** (rules in Step 9). Drop a group only if removing our handler left it empty, and an event list only if removing our group left it empty. Drop the `hooks` object only if it ends up empty. Keep the file and everything else in it.
3. Write and validate as in Step 9. If there was nothing of ours, do not rewrite the file.

Do not delete `.aisy/observability/` (script, configuration, logs) or any exclusion line, and do not change `enabled`. Report what was removed and what was kept. For Codex, if a user group came after one of ours in the same event, its position changed and Codex will ask to trust it again: say so.
