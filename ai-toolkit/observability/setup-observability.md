# Set up optional local observability

Turn local hook logging on or off for one repository by asking an AI agent to fetch and follow this file:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

This is separate from `setup-ai.md`: nothing here is installed unless the user asks for it. Schema, queries and limitations are in the [observability README](https://github.com/charlstown/my-aisy-toolkit/blob/main/ai-toolkit/observability/README.md).

Native hooks were tested in interactive Codex CLI 0.174.0 with a simulated local provider and a temporary profile. Authenticated providers, subagent hooks, hook reloading and abrupt shutdown remain unverified. The current hook location and command have not yet been tried from a real agent session.

---

## Instructions for the agent

Your job is to ask, download, run and report. `Set-Observability.ps1` makes every change: do not edit hooks files, Git exclusions or the installed files yourself, never write global or user configuration (`~/.claude/`, `~/.codex/`), never change an execution policy, and never accept a trust prompt for the user.

Capture needs Windows with `powershell.exe` and a Git repository. On another platform, say so and stop.

### Step 1 — ask

Ask with `AskUserQuestion` in Claude Code or `ask_user_question` in Codex CLI when it is available; otherwise ask conversationally and wait. In Codex, keep exactly one question pending per turn, with numbered options. Ask in the language of the user's last message (English if none can be detected). A missing or ambiguous answer is asked again; nothing is downloaded or written until both are answered.

```
What should I do with local observability in this repository?

  1. Enable
  2. Disable (remove the hooks from this working tree; keep script, config and logs)
  3. Remove (also delete script and config once no working tree uses them; keep logs)
```

```
Which agent?

  1. Claude Code
  2. Codex CLI (tested with a simulated local provider)
  3. Both (only if you explicitly want both)
```

Never infer the runtime from existing folders or from the agent you are running in.

### Step 2 — download and verify the scripts

Download both files into a new temporary folder outside the repository:

```powershell
$folder = Join-Path ([IO.Path]::GetTempPath()) ('aisy-observability-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $folder | Out-Null
$base = 'https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability'
foreach ($file in 'Set-Observability.ps1', 'Observe.ps1') {
    Invoke-WebRequest -UseBasicParsing -Uri "$base/$file" -OutFile (Join-Path $folder $file)
}
Get-ChildItem -LiteralPath $folder | Get-FileHash -Algorithm SHA256 | Format-List Path, Hash
$folder
```

Another direct download of those exact URLs is fine if it preserves the bytes. Do not use a tool that converts or summarizes the page, a cache, memory, a remote listing or another path.

Both SHA-256 values must match (case does not matter):

| File | SHA-256 |
|---|---|
| `Set-Observability.ps1` | `2feb970724e79fdf95ad049ec48aa364dd5d311dc3debeb36fce623d1fd49dbd` |
| `Observe.ps1` | `63e5d49a6df2144980aed208aebd532699391e8fb8c92d426ec4c3f68ed02e23` |

If a download fails or a hash differs, report the method and the cause and stop. Run nothing.

### Step 3 — run

From the repository the user selected, with `<folder>` from Step 2, `<Action>` = `Enable`, `Disable` or `Remove`, and `<runtime>` = `claude`, `codex` or `both`:

```
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<folder>\Set-Observability.ps1" -Action <Action> -Runtime <runtime>
```

The script writes inside the repository, including its `.git` directory, so your agent may ask the user for permission. If it reports that the script is not signed, the file carries a download mark: tell the user and let them decide whether to inspect and unblock it.

Exit code 0 means it was done for every requested runtime. Exit code 1 means a runtime was skipped or the run failed and its changes were undone; the output says why. Do not work around it by hand. Delete `<folder>` afterwards.

### Step 4 — report

Relay the script's output, and add:

- after **Enable**, the pending manual steps:
  - **Claude Code:** accept the workspace trust prompt in an interactive session and start a new session (whether a running session reloads hooks is unverified);
  - **Codex CLI:** trust the project and review the hooks with `/hooks`. Codex stores trust for the hook command, so updating `Observe.ps1` does not trigger a new review. Mention the simulated provider test and its limits above;
- that hooks apply to this working tree only (another worktree needs its own activation), while script, config and logs are shared by all worktrees of the clone;
- that the hooks use an absolute path: after moving the repository, run Enable again;
- that the hooks files are excluded in `.git/info/exclude`, which the team cannot see: to commit one of them later, delete its line first;
- how to disable or remove (run these instructions again) and how to query the logs (see the observability README).
