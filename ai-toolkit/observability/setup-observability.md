# Set up optional local observability

Manage local hook capture, request a report or clear the retained aggregates by asking an AI agent to fetch and follow this file:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

The toolkit installer can offer to run this guide on a first installation. Activation requires an explicit yes or a direct request to enable it. You can also ask to enable it later from a new session. Schema, queries and limitations are in the [observability README](https://github.com/charlstown/my-aisy-toolkit/blob/main/ai-toolkit/observability/README.md).

In Windows Codex sessions, update the skills and the installed writer together to capture invocations under `workspace-write`. The skills use `-Signal` to validate each event inside the sandbox. The existing trusted `PostToolUse` hook checks that dedicated command and receipt before storing metadata. No extra writable directories or permission changes are needed. Missing trust, a lost asynchronous hook or an incompatible shell can leave gaps. An invocation ID in the receipt identifies the attempt. Confirm actual capture with Report.

On Windows, authenticated Codex CLI 0.180.0 with `workspace-write`, `unelevated` and previously approved hooks recorded two verified document deliveries and one partial implementation. The operator reminded the agent of the signal format. Agent attribution, authenticated `mxc`, hook reloading and abrupt shutdown remain unverified. The [observability README](https://github.com/charlstown/my-aisy-toolkit/blob/main/ai-toolkit/observability/README.md) distinguishes simulated tests and earlier native hook checks from the [pending live Claude Code invocation test](https://github.com/charlstown/my-aisy-toolkit/issues/111).

---

## Instructions for the agent

Your job is to ask, download, run and report. `Set-Observability.ps1` makes every change: do not edit hooks files, Git exclusions or the installed files yourself, never write global or user configuration (`~/.claude/`, `~/.codex/`), never change an execution policy, and never accept a trust prompt for the user.

These scripts require Windows with `powershell.exe` and a Git working tree. Check the selected repository and resolve its absolute Git common directory with `git rev-parse --path-format=absolute --git-common-dir`. If a prerequisite is unavailable, explain the reason and return to the toolkit installer if it invoked this guide.

### Step 1 — ask

Reuse the repository, action and runtime already confirmed for this request. When `setup-ai.md` or its launcher passes explicit Enable consent and the runtime that was offered, proceed with those choices. A direct request such as “Enable observability” also selects Enable. A direct request for an observability report selects Report, and an explicit request to clear retained aggregates selects ClearHistory. Finding this guide or choosing a toolkit profile alone gives no authorization to enable capture or erase history.

Ask only for missing information, using `AskUserQuestion` in Claude Code or `ask_user_question` in Codex CLI when available and able to present the options. Otherwise ask conversationally and wait. In Codex, keep exactly one question pending per turn, with numbered options, and invite the user to reply by option or in their own words. Use the user's language (English if none can be detected). Resolve ambiguity before downloading or writing.

When the action is missing, ask:

```
What should I do with local observability in this repository?

  1. Enable (every worktree of this clone)
  2. Disable (every worktree; keep script, config and logs)
  3. Disable only in this worktree (hooks and config stay; the next Enable for that runtime clears it)
  4. Remove (every worktree; also delete scripts and config once nothing uses them; keep logs)
  5. Status (show where the data is and whether it captures; changes nothing)
  6. Report (summarize the retained local observations)
  7. ClearHistory (erase this clone's retained aggregates; keep original records)
```

Status, Report and ClearHistory take no runtime. Report defaults to the current clone and retained period. Reuse any repositories or UTC dates specified by the user. For ClearHistory, show which clone's aggregates will be cleared when asking for the action or clarifying its scope.

For Enable, Disable and Remove, ask the next question only if the runtime is missing:

```
Which agent?

  1. Claude Code
  2. Codex CLI (tested with a simulated local provider)
  3. Both (only if you explicitly want both)
```

Use both runtimes only when explicitly selected. Runtime selection comes from the user's choice for this request or the installer offer they accepted.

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
| `Set-Observability.ps1` | `472d1e61ab5d4594078602d497a58c5bc412cf051d0755d2c3a3a308d9324a16` |
| `Observe.ps1` | `e04474ecadc40e6c22b4ef0711ce95c822e9cffae415eb1eb5a38d6392763238` |

If a download fails or a hash differs, report the method and the cause and stop. Run nothing.

### Step 3 — run

From the repository the user selected, run the verified `Set-Observability.ps1` with the verified `Observe.ps1` next to it. For `Enable`, `Disable` or `Remove`, pass `-Runtime claude`, `-Runtime codex` or `-Runtime both`:

```
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "<folder>\Set-Observability.ps1" -Action <Action> -Runtime <runtime>
```

For "only in this worktree", run it from that worktree with `-Action Disable -Worktree` and the confirmed runtime. Use `-Action Status`, `-Action Report` or `-Action ClearHistory` without `-Runtime`.

Report prints Markdown for the retained period and accepts `-From` and `-To` as inclusive UTC dates or timestamps. When the user requests other repositories, pass their checkout paths as a quoted, pipe-separated `-Repository` argument, for example `-Repository "C:\one|D:\two"`. Relay the report or save it only at a user-selected destination. Status and Report are read-only with respect to the repositories. ClearHistory clears the retained aggregates for the current clone, keeps the configuration, plans, reviews and original logs, and records the cutoff that prevents rebuilding the cleared aggregates from earlier work.

An authorized Enable installs or updates both verified scripts under the Git common directory and updates the hooks for the selected runtimes. Toolkit updates by themselves preserve observability settings. For an existing installation, use the verified scripts for Report immediately. Run Enable again only if the user requests an update that also enables capture in every worktree for their chosen runtimes. Enable resumes paused capture and clears those runtimes' worktree exclusions.

Actions that write in the repository may need the user's permission. If Windows reports a download mark or an unsigned script, relay the diagnostic and let the user decide whether to inspect and unblock the downloaded files.

Exit code 0 means the request was handled. Exit code 1 can indicate a failure or partial coverage, including a repository skipped by Report or a runtime or worktree skipped by Enable. Use the script output to identify the actual result. Remove the temporary download folder created in Step 2 afterwards.

### Step 4 — report

Relay the script's output, and add:

- after **Enable**, the pending manual steps:
  - **Claude Code:** accept the workspace trust prompt in an interactive session and start a new session (whether a running session reloads hooks is unverified);
  - **Codex CLI:** trust the project and review the hooks with `/hooks`. Codex stores trust for the hook command, so updating `Observe.ps1` does not trigger a new review. Mention the scope of the authenticated test and its limits above.
- that Enable, Disable and Remove apply to every worktree of the clone, and disabling only one worktree is the sole per-worktree action (the next Enable for that runtime clears it);
- after **Enable**, that new worktrees inherit capture through a Git hook unless the output warns that they will not. With Git 2.54 or later that hook goes in the Git config, a route verified in Windows CI and still pending in live agent sessions. The other limits are in the observability README;
- where the data is: `<git-common-dir>/aisy/observability/`, with `<git-common-dir>` from `git rev-parse --path-format=absolute --git-common-dir`. `.git` is hidden in Explorer: paste the path into its address bar;
- that the hooks use an absolute path: after moving the repository, run `git worktree repair` if it has linked worktrees, then Enable again;
- that the hooks files are excluded in `.git/info/exclude`, which the team cannot see: to commit one of them later, delete its line first;
- that the user can ask for a report or to disable, remove, check status or clear retained aggregates in a later session.
