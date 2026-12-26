# Exercises the real observability writer (normalization, sanitization, storage) and activation script
# (Set-Observability.ps1) in isolated directories. Needs git.
# Each hook or skill signal runs ai-toolkit/observability/Observe.ps1 as a child process with synthetic stdin.
# Per-session invocation by Claude Code / Codex and runtime failure isolation are verified manually.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$source = Join-Path $root 'ai-toolkit/observability/Observe.ps1'
$installer = Join-Path $root 'ai-toolkit/observability/Set-Observability.ps1'
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('aisy-obs-' + [guid]::NewGuid().ToString('N'))
$utf8 = [Text.UTF8Encoding]::new($false)
$failures = [Collections.Generic.List[string]]::new()
$processes = [Collections.Generic.List[Diagnostics.Process]]::new()
$repoCount = 0
$cases = 0
# Present in every sensitive synthetic value: it must never reach a log.
$marker = 'SENSITIVE'
$envelope = @('schema_version', 'observed_at', 'runtime', 'level', 'event')

function Assert-True([bool] $Condition, [string] $Message) {
  if (-not $Condition) { throw $Message }
}

function Assert-Equal($Expected, $Actual, [string] $Message) {
  if ($Expected -cne $Actual) { throw "$Message (expected '$Expected', got '$Actual')" }
}

# Exact property set: catches both a lost field and an unexpected (possibly leaked or estimated) one.
function Assert-Fields($Object, [string[]] $Expected, [string] $Message) {
  $actual = @($Object.PSObject.Properties | ForEach-Object { $_.Name } | Sort-Object) -join ','
  Assert-Equal (@($Expected | Sort-Object) -join ',') $actual $Message
}

function Test-Case([string] $Name, [scriptblock] $Body) {
  $script:cases++
  try {
    & $Body
    Write-Host "PASS: $Name"
  } catch {
    $script:failures.Add($Name)
    Write-Host "FAIL: $Name -- $($_.Exception.Message)"
  }
}

# A throwaway target repository with the production layout <repo>/.git/aisy/observability/.
function New-Repo($Config = @{ enabled = $true }) {
  $script:repoCount++
  $path = Join-Path $tempRoot "r$script:repoCount"
  $directory = Join-Path $path '.git\aisy\observability'
  [void] [IO.Directory]::CreateDirectory($directory)
  $copy = Join-Path $directory 'Observe.ps1'
  [IO.File]::WriteAllBytes($copy, [IO.File]::ReadAllBytes($source))
  if ($null -ne $Config) {
    [IO.File]::WriteAllText((Join-Path $directory 'config.local.json'), ($Config | ConvertTo-Json -Compress), $utf8)
  }
  return [pscustomobject]@{ Root = $path; Script = $copy; Logs = (Join-Path $directory 'logs') }
}

function Start-Observer($Repo, [string] $Runtime, [switch] $Invocation, [switch] $Signal) {
  $info = [Diagnostics.ProcessStartInfo]::new()
  $info.FileName = $powershell
  $info.Arguments = "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$($Repo.Script)`" -Runtime $Runtime"
  if ($Signal) { $info.Arguments += ' -Signal' }
  elseif ($Invocation) { $info.Arguments += ' -Invocation' }
  elseif ($Runtime -eq 'claude') { $info.Arguments += " -Project `"$($Repo.Root)`"" }
  $info.WorkingDirectory = $Repo.Root
  return Start-Hook $info
}

# Starts a process with redirected streams, as a runtime starts a hook.
function Start-Hook([Diagnostics.ProcessStartInfo] $info) {
  $info.UseShellExecute = $false
  $info.CreateNoWindow = $true
  $info.RedirectStandardInput = $true
  $info.RedirectStandardOutput = $true
  $info.RedirectStandardError = $true
  $process = [Diagnostics.Process]::Start($info)
  $script:processes.Add($process)
  return [pscustomobject]@{
    Process = $process
    Output = $process.StandardOutput.ReadToEndAsync()
    Errors = $process.StandardError.ReadToEndAsync()
  }
}

# A string payload is sent verbatim; anything else is serialized to JSON.
function Send-Payload($Observer, $Payload) {
  $json = if ($Payload -is [string]) { $Payload } else { $Payload | ConvertTo-Json -Depth 6 -Compress }
  $bytes = $utf8.GetBytes($json)
  try {
    $Observer.Process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $Observer.Process.StandardInput.Close()
  } catch [IO.IOException] {
    # A disabled writer can exit without reading stdin.
  }
}

# Only a persisted explicit start may print anything. Hook output can reach the model.
function Wait-Observer($Observer, [switch] $ExpectId) {
  if (-not $Observer.Process.WaitForExit(60000)) {
    $Observer.Process.Kill()
    throw 'Observe.ps1 did not finish within 60 s'
  }
  Assert-Equal 0 $Observer.Process.ExitCode 'exit code'
  Assert-Equal '' $Observer.Errors.Result 'stderr must stay empty'
  if ($ExpectId) {
    Assert-True ($Observer.Output.Result -cmatch '^[0-9a-f]{32}\r?\n\z') 'start must return just its invocation ID'
    return $Observer.Output.Result.TrimEnd()
  }
  Assert-Equal '' $Observer.Output.Result 'stdout must stay empty'
}

function Invoke-Observer($Repo, [string] $Runtime, $Payload) {
  $observer = Start-Observer $Repo $Runtime
  Send-Payload $observer $Payload
  Wait-Observer $observer
}

function Invoke-Signal($Repo, [string] $Runtime, $Payload, [switch] $ExpectId) {
  $observer = Start-Observer $Repo $Runtime -Invocation
  Send-Payload $observer $Payload
  Wait-Observer $observer -ExpectId:$ExpectId
}

# Codex CLI 0.180.0 PostToolUse gives the literal PowerShell pipeline and its stdout.
# Run the read-only sender separately to check what it can produce inside workspace-write.
function New-CodexSignal($Repo, $Event, [switch] $Silent) {
  $json = $Event | ConvertTo-Json -Compress
  $observer = Start-Observer $Repo 'codex' -Signal
  Send-Payload $observer $json
  if ($Silent) { Wait-Observer $observer; return }
  Assert-True ($observer.Process.WaitForExit(10000)) 'sender timeout'
  Assert-Equal 0 $observer.Process.ExitCode 'sender exit'
  Assert-Equal '' $observer.Errors.Result 'sender stderr'
  $output = $observer.Output.Result
  Assert-True ($output -cmatch '^AISY2 (\{[ -~]+\})\r?\n\z') 'single JSON receipt'
  Assert-True (-not $output.Contains($marker)) 'sender exposed sensitive text'
  $command = "'$json' | powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '$($Repo.Script)' -Runtime codex -Signal"
  return @{ hook_event_name = 'PostToolUse'; session_id = 's-sandbox'; turn_id = 't-sandbox'
    tool_name = 'Bash'; tool_use_id = [guid]::NewGuid().ToString(); tool_input = @{ command = $command }; tool_response = $output }
}

function Get-LogFiles($Repo) {
  if (Test-Path -LiteralPath $Repo.Logs -PathType Container) {
    Get-ChildItem -LiteralPath $Repo.Logs -File | Sort-Object Name
  }
}

function Get-LogText($Repo) {
  return (@(Get-LogFiles $Repo | ForEach-Object { [IO.File]::ReadAllText($_.FullName, $utf8) }) -join '')
}

function Read-Records([string] $Path) {
  foreach ($line in [IO.File]::ReadAllLines($Path, $utf8)) { $line | ConvertFrom-Json }
}

function Get-LogRecords($Repo) {
  Get-LogFiles $Repo | ForEach-Object { Read-Records $_.FullName }
}

# Runs one event in its own repository and returns the single record it must produce.
function Get-SingleRecord($Repo, [string] $Runtime, $Payload) {
  Invoke-Observer $Repo $Runtime $Payload
  $files = @(Get-LogFiles $Repo)
  Assert-Equal 1 $files.Count 'log file count'
  $records = @(Read-Records $files[0].FullName)
  Assert-Equal 1 $records.Count 'record count'
  return $records[0]
}

# 64 lowercase hex characters, as Observe.ps1 names its files. The key also names a machine-wide mutex,
# so a fixed one would let parallel runs of this script block each other's cleanup.
function New-WriterKey {
  return [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
}

function New-AgedFile($Repo, [string] $Name, [int] $AgeDays) {
  [void] [IO.Directory]::CreateDirectory($Repo.Logs)
  $path = Join-Path $Repo.Logs $Name
  [IO.File]::WriteAllText($path, "{}`n", $utf8)
  [IO.File]::SetLastWriteTimeUtc($path, [DateTime]::UtcNow.AddDays(-$AgeDays))
  return $path
}

# --- Activation helpers ---

function Invoke-TestGit([string] $Directory, [string[]] $Arguments) {
  $ErrorActionPreference = 'Continue'
  $output = & git -C $Directory @Arguments 2>$null
  if ($LASTEXITCODE -ne 0) { throw "git $($Arguments -join ' ') failed in $Directory" }
  return $output
}

function New-GitRepo([string] $Name) {
  $path = Join-Path $tempRoot $Name
  [void] [IO.Directory]::CreateDirectory($path)
  [void] (Invoke-TestGit $path @('init', '-q'))
  return $path
}

function Write-Text([string] $Path, [string] $Text) {
  [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $Path))
  [IO.File]::WriteAllText($Path, $Text, $utf8)
}

function Write-TestPlan([string] $File, [string] $Plan) {
  $folder = Split-Path -Leaf (Split-Path -Parent $File)
  $dot = [char] 0x00B7
  Write-Text $File (@('---', 'aisy_plan: 1', "id: $Plan", "title: 'f01-Sample'", "requirements: specs/$folder/requirements.md",
    'issue: null', 'roadmap: null', "branch: $Plan", 'depends_on: []', '---', "# Plan $dot f01-Sample",
    "## Batch 1 $dot Sample", "- [ ] T01 $dot Update specs: document the $marker change.") -join "`n")
}

# Runs Set-Observability.ps1 in a repository and checks its exit code. Returns its output.
function Invoke-Installer([string] $Directory, [string] $Action, [string] $Runtime, [int] $ExitCode = 0,
    [switch] $Worktree, [string] $Repository, [string] $From, [string] $To) {
  $info = [Diagnostics.ProcessStartInfo]::new()
  $info.FileName = $powershell
  $info.Arguments = "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$installer`" -Action $Action"
  if ($Runtime) { $info.Arguments += " -Runtime $Runtime" }
  if ($Worktree) { $info.Arguments += ' -Worktree' }
  if ($Action -eq 'Report') { $info.StandardOutputEncoding = $utf8 }
  if ($Repository) { $info.Arguments += " -Repository `"$Repository`"" }
  if ($From) { $info.Arguments += " -From $From" }
  if ($To) { $info.Arguments += " -To $To" }
  $info.WorkingDirectory = $Directory
  $info.CreateNoWindow = $true
  $run = Start-Hook $info
  $run.Process.StandardInput.Close()
  if (-not $run.Process.WaitForExit(120000)) { throw "$Action $Runtime did not finish within 120 s" }
  Assert-Equal $ExitCode $run.Process.ExitCode "$Action $Runtime exit code. Output: $($run.Output.Result) $($run.Errors.Result)"
  return $run.Output.Result
}

# Not ConvertFrom-Json: the fixtures have keys that differ only in case.
function Read-JsonFile([string] $Path) {
  Add-Type -AssemblyName System.Web.Extensions
  return [Web.Script.Serialization.JavaScriptSerializer]::new().DeserializeObject([IO.File]::ReadAllText($Path))
}

# JSON text without the whitespace outside strings: equal text means same keys, order and literal values.
function Get-CompactJson([string] $Text) {
  return [regex]::Replace($Text, '("(?:[^"\\]|\\.)*")|\s+', '$1')
}

function Get-Bytes([string] $Path) {
  if (-not [IO.File]::Exists($Path)) { return '<absent>' }
  return [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
}

function Get-ToolkitHandlers($Document, [string] $EventName) {
  foreach ($group in $Document['hooks'][$EventName]) {
    foreach ($handler in $group['hooks']) {
      if ((@($handler['command']) + @($handler['args']) -join ' ') -match 'aisy[\\/]observability[\\/]Observe\.ps1') { $handler }
    }
  }
}

$claudeEvents = @('SessionStart', 'UserPromptSubmit', 'UserPromptExpansion', 'PostToolUse', 'PostToolUseFailure',
  'SubagentStart', 'SubagentStop', 'Stop', 'StopFailure')
$codexEvents = @('SessionStart', 'UserPromptSubmit', 'PostToolUse', 'PostModelRequest', 'SubagentStart',
  'SubagentStop', 'Stop')
$claudeUserHooks = @'
{
  "permissions": { "allow": ["Bash(ls:*)"], "deny": [] },
  "env": { "Name": "upper", "name": "lower" },
  "number": 1.50,
  "hooks": {
    "PreToolUse": [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "python guard.py & echo <done>" } ] } ],
    "Stop": [ { "hooks": [ { "type": "command", "command": "echo user-stop" } ] } ]
  }
}
'@
$codexUserHooks = @'
{
  "description": "my hooks",
  "hooks": { "Stop": [ { "hooks": [ { "type": "command", "command": "echo user-codex" } ] } ] }
}
'@

function New-ActivationRepo([string] $Name) {
  $path = New-GitRepo $Name
  Write-Text (Join-Path $path '.claude\settings.local.json') $claudeUserHooks
  Write-Text (Join-Path $path '.codex\hooks.json') $codexUserHooks
  return [pscustomobject]@{
    Root = $path
    Claude = Join-Path $path '.claude\settings.local.json'
    Codex = Join-Path $path '.codex\hooks.json'
    Exclude = Join-Path $path '.git\info\exclude'
    Installed = Join-Path $path '.git\aisy\observability'
  }
}

# --- Worktree helpers ---

# A repository with one commit, which "git worktree add" needs.
function New-CommittedRepo([string] $Name) {
  $path = New-GitRepo $Name
  [void] (Invoke-TestGit $path @('-c', 'user.name=t', '-c', 'user.email=t@example.invalid', 'commit', '-q', '--allow-empty', '-m', 'init'))
  return $path
}

function New-LinkedWorktree([string] $Main, [string] $Name) {
  $path = Join-Path $tempRoot $Name
  [void] (Invoke-TestGit $Main @('worktree', 'add', '-q', '--detach', $path))
  return $path
}

# Where a worktree keeps its own marks (off.<runtime>, checked).
function Get-WorktreeState([string] $Path) {
  return [IO.Path]::GetFullPath((Invoke-TestGit $Path @('rev-parse', '--path-format=absolute', '--git-path', 'aisy/observability-worktree')))
}

# The installed writer of a clone, run as a hook of a session started in one of its worktrees.
function Get-SessionRepo([string] $Main, [string] $Tree) {
  $directory = Join-Path $Main '.git\aisy\observability'
  return [pscustomobject]@{ Root = $Tree; Script = (Join-Path $directory 'Observe.ps1'); Logs = (Join-Path $directory 'logs') }
}

# Sends one SessionStart and says whether it reached the log.
function Test-Records($Session, [string] $Runtime) {
  $id = 's-' + [guid]::NewGuid().ToString('N')
  Invoke-Observer $Session $Runtime @{ hook_event_name = 'SessionStart'; session_id = $id }
  return (Get-LogText $Session).Contains($id)
}

# Pauses or resumes capture by hand, as a user edits the config; every other key stays.
function Set-CaptureEnabled([string] $Main, [bool] $Enabled) {
  $path = Join-Path $Main '.git\aisy\observability\config.local.json'
  $value = if ($Enabled) { 'true' } else { 'false' }
  $text = [IO.File]::ReadAllText($path) -replace '"enabled"\s*:\s*(true|false)', "`"enabled`": $value"
  Assert-True ($text -cmatch "`"enabled`": $value") 'the config has an "enabled" key'
  Write-Text $path $text
}

# Toolkit handlers in the hooks file of a runtime in a worktree; 0 if there is no file.
function Get-HandlerCount([string] $Tree, [string] $Runtime) {
  $relative = if ($Runtime -eq 'claude') { '.claude\settings.local.json' } else { '.codex\hooks.json' }
  $path = Join-Path $Tree $relative
  if (-not [IO.File]::Exists($path)) { return 0 }
  $document = Read-JsonFile $path
  if (-not $document.ContainsKey('hooks')) { return 0 }
  $names = if ($Runtime -eq 'claude') { $claudeEvents } else { $codexEvents }
  return @($names | Where-Object { $document['hooks'].ContainsKey($_) } |
    ForEach-Object { Get-ToolkitHandlers $document $_ }).Count
}

# Every folder and file, with its content.
function Get-Snapshot([string[]] $Directories) {
  return @(foreach ($directory in $Directories) {
    Get-ChildItem -LiteralPath $directory -Recurse -Force | Sort-Object FullName | ForEach-Object {
      if ($_.PSIsContainer) { $_.FullName } else { "$($_.FullName)=$(Get-Bytes $_.FullName)" }
    }
  }) -join "`n"
}

# Long lines of a redirected Windows PowerShell can be wrapped.
function Join-Output([string] $Text) {
  return $Text -replace "`r?`n", ''
}

# --- Report and history helpers ---

# The first row for each indicator is the repository total, followed by one per group.
function Assert-ReportRate([string] $Markdown, [string] $Indicator, [string] $Rate, [int] $Missing) {
  $row = [regex]::Match($Markdown, "(?m)^\| $Indicator \| ([^|]+) \| (\d+) \|")
  Assert-Equal $Rate $row.Groups[1].Value "$Indicator rate"
  Assert-Equal "$Missing" $row.Groups[2].Value "$Indicator missing cases"
}

function Save-TestRevision([string] $Tree, [string] $Subject) {
  [void] (Invoke-TestGit $Tree @('add', '--', 'specs'))
  [void] (Invoke-TestGit $Tree @('-c', 'user.name=t', '-c', 'user.email=t@example.invalid', 'commit', '-q', '-m', $Subject))
  return Invoke-TestGit $Tree @('rev-parse', 'HEAD')
}

function Write-TestExecution($Tree, $Plan, [int] $Number, $Fields) {
  $directory = Join-Path $Tree '.aisy\execution'
  Write-Text (Join-Path $directory '.gitignore') "*`n"
  $event = if ($Fields.baseline) { 'start' } else { 'end' }
  $record = @{ aisy_execution = 1; kind = 'task'; plan = $Plan; task = 'T01'; exec = $Number; event = $event } + $Fields
  $file = Join-Path $directory ("{0}\{1:0000}-{2}.json" -f $Plan, $Number, $event)
  Write-Text $file ($record | ConvertTo-Json -Compress)
}

# Real branch, task commits, review tips, requirements blobs and verdict commits. No precomputed report input.
function New-ReviewedReport([string] $Name, [switch] $WithCorrections, [switch] $InterruptAfterReview,
    [switch] $PlannerOrigin, [scriptblock] $BeforeCorrections, [switch] $BlockFirstCycle) {
  $main = New-CommittedRepo $Name
  $tree = New-LinkedWorktree $main "$Name-linked"
  $plan = '20261219-sample'
  [void] (Invoke-TestGit $tree @('checkout', '-q', '-b', $plan))
  $runtime = if ($PlannerOrigin) { 'both' } else { 'codex' }
  [void] (Invoke-Installer $main 'Enable' $runtime)
  $session = Get-SessionRepo $main $tree
  $file = Join-Path $tree "specs\$plan\plan.md"
  $progress = Join-Path $tree "specs\$plan\progress.md"
  Write-Text (Join-Path $tree "specs\$plan\requirements.md") "# $marker"
  Write-TestPlan $file $plan
  $text = [IO.File]::ReadAllText($file).Replace('## Batch 1', "Batch review: required`n`n## Batch 1")
  $dot = [char]0xB7
  if ($WithCorrections) { $text += "`n`n## Batch 2 $dot Check`n- [ ] T02 $dot Verify: check the sample." }
  Write-Text $file $text
  $base = Save-TestRevision $tree "chore: $plan plan"
  $blob = Invoke-TestGit $tree @('rev-parse', "HEAD:specs/$plan/requirements.md")
  if ($PlannerOrigin) {
    # A verified intervention can precede a review even if the planner never signalled an end.
    $skillFile = Join-Path $root 'ai-toolkit/skills/plan-feature/SKILL.md'
    $hash = (Get-FileHash -LiteralPath $skillFile -Algorithm SHA256).Hash.ToLowerInvariant()
    $pin = @{ skill = 'aisy-plan-feature'; version = 'v1.2.3'; sha256 = $hash }
    $config = Join-Path (Split-Path -Parent $session.Script) 'config.local.json'
    Write-Text $config (@{ enabled = $true; releases = @($pin) } | ConvertTo-Json -Compress)
    $planner = Invoke-Signal $session 'claude' @{ event = 'start'; skill = $pin.skill; skill_file = $skillFile } -ExpectId
    Invoke-Signal $session 'claude' @{ event = 'activity'; invocation_id = $planner; activity = 'artifact'
      plan = $plan; artifact = 'plan'; artifact_file = $file; commit = $base }
  }
  $id = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature'
    skill_file = Join-Path $root 'ai-toolkit/skills/implement-feature/SKILL.md' } -ExpectId
  $activity = @{ invocation_id = $id; event = 'activity'; plan = $plan }
  Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' })
  Write-TestExecution $tree $plan 1 @{ baseline = $base }
  $history = Join-Path $main '.git\aisy\observability\history.json'
  if ($InterruptAfterReview) {
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'task'; task = 'T01'; exec = 1 })
    Assert-True (-not [IO.File]::Exists($history)) 'dispatch alone closes nothing'
  }
  if ($WithCorrections) {
    # Same plan, task and ordinal, different series. The other worktree has only v1 execution files.
    Write-TestExecution $main $plan 1 @{ baseline = $base }
    Write-TestExecution $main $plan 1 @{ outcome = 'stopped'; cause = 'review_required' }
    foreach ($event in 'intervention', 'decision', 'resume') {
      Invoke-Signal $session 'codex' ($activity + @{ activity = $event; task = 'T01'; decision = 1 })
    }
  }
  $memory = "# Progreso`n`nPlan: $plan`n`n## Tareas`n`n## Lotes"
  $corrections = @()
  $titles = @('Update specs')
  if ($WithCorrections) { $titles += 'Verify' }
  for ($batch = 1; $batch -le $titles.Count; $batch++) {
    $task = "T0$batch"
    $text = $text.Replace("- [ ] $task", "- [x] $task")
    $text = $text -replace "(?m)^(- \[x\] $task .+)$", "`$1`n  - Evidence: verified."
    $memory = $memory.Replace('## Lotes', "### $task`n`nEstado: x`nResumen: done`nEvidencia: [plan](plan.md)`n`n## Lotes")
    Write-Text $file $text
    Write-Text $progress $memory
    $tip = Save-TestRevision $tree "feature: $plan $task $($titles[$batch - 1])"
    $taskSignal = $activity + @{ activity = 'task'; task = $task; commit = $tip }
    if ($batch -eq 1) {
      Write-TestExecution $tree $plan 1 @{ outcome = 'completed'; commit = $tip }
      $taskSignal.exec = 1
    }
    if ($InterruptAfterReview) {
      $taskSignal.activity = 'artifact'
      $taskSignal.artifact = 'plan'
      $taskSignal.artifact_file = $file
    }
    Invoke-Signal $session 'codex' $taskSignal
    if ($InterruptAfterReview -and $batch -eq 1) {
      $groups = ([IO.File]::ReadAllText($history) | ConvertFrom-Json).groups
      Assert-Equal $tip ($groups.Executions.commit -join ',') 'verified task archived before review'
    }

    $memory += "`n`n### Lote $batch`n`nTareas: $task`nBase: $base`nCiclo: 1`nEstado: pending"
    $rounds = if ($BlockFirstCycle) { @('CHANGES_REQUESTED', 'invalid') }
      elseif ($batch -eq 1) { @('PASS') } else { @('CHANGES_REQUESTED', 'PASS') }
    $round = 0
    foreach ($result in $rounds) {
      $round++
      $review = $activity + @{ batch = $batch; cycle = 1; round = $round }
      $memory += "`n`n#### Ronda $round`n`nPunta: $tip`nRequisitos: $blob`nResultado: in_progress"
      Write-Text $progress $memory
      [void] (Save-TestRevision $tree "chore: $plan batch $batch round $round start")
      if ($result -eq 'CHANGES_REQUESTED') {
        $memory = $memory.Replace('in_progress', "CHANGES_REQUESTED`n`n1. $task reason: verification $marker`n2. $task $marker")
      } elseif ($result -eq 'invalid') {
        $memory = $memory.Replace('in_progress', "invalid`nMotivo: $marker").Replace('Estado: pending', "Estado: blocked`nMotivo: $marker")
      } else {
        $memory = $memory.Replace('in_progress', 'PASS').Replace('Estado: pending', 'Estado: approved')
      }
      Write-Text $progress $memory
      $verdict = Save-TestRevision $tree "chore: $plan batch $batch round $round result"
      Invoke-Signal $session 'codex' ($review + @{ activity = 'review'; commit = $verdict })
      if ($result -eq 'CHANGES_REQUESTED') {
        # A task alone is not a causal link. The reopened case also tests conflicting claims.
        Invoke-Signal $session 'codex' ($review + @{ activity = 'finding'; task = $task; finding = 1
          commit = $verdict; source_invocation_id = if ($PlannerOrigin) { $planner } else { $id } })
        if ($BlockFirstCycle) {
          Invoke-Signal $session 'codex' ($review + @{ activity = 'finding'; task = $task; finding = 2
            commit = $verdict; source_invocation_id = $planner; reason = 'planning' })
        }
        if ($BeforeCorrections) { & $BeforeCorrections $main $plan $id $planner $history }
        foreach ($n in 1, 2) {
          Write-Text (Join-Path $tree "specs\$plan\check.txt") "fix $n"
          $tip = Save-TestRevision $tree "fix: $plan batch $batch cycle 1 round 1 finding $n"
          $corrections += $tip
        }
      }
    }
    $base = $tip
  }
  if (-not $InterruptAfterReview) {
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'delivery'; commit = $verdict })
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $id; outcome = 'completed'; evidence = 'verified' }
  }
  return @{ Main = $main; Session = $session; Plan = $plan; Id = $id; Corrections = $corrections
    History = $history; Progress = $progress; Planner = $planner; PlannerHash = $hash }
}

$gitConfigGlobal = $env:GIT_CONFIG_GLOBAL
$gitConfigNoSystem = $env:GIT_CONFIG_NOSYSTEM
try {
  [void] [IO.Directory]::CreateDirectory($tempRoot)
  # A core.hooksPath or a hook of this machine must not change what the Git cases see. Nothing is written there.
  $env:GIT_CONFIG_GLOBAL = Join-Path $tempRoot 'no-global-gitconfig'
  $env:GIT_CONFIG_NOSYSTEM = '1'
  # Git 2.54 or later gets the hook in the clone's config; an older Git gets a file in .git/hooks.
  $gitVersion = [version] [regex]::Match([string] (& git version), '\d+\.\d+').Value
  $gitHasConfigHooks = $gitVersion -ge [version] '2.54'
  Write-Host "Git $gitVersion`: inheritance is tested through the $(if ($gitHasConfigHooks) { 'config hook' } else { 'hook file' }) route."

  # --- Normalization ---

  Test-Case 'capture is off without a config and unless enabled is the boolean true' {
    foreach ($config in @($null, @{ enabled = 'true' })) {
      $repo = New-Repo $config
      Invoke-Observer $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-off' }
      Assert-True (-not (Test-Path -LiteralPath $repo.Logs)) 'a disabled writer must not create the log directory'
    }
  }

  Test-Case 'Claude Agent result: provided data is copied, omitted or invalid data is not filled in' {
    $repo = New-Repo
    $record = Get-SingleRecord $repo 'claude' @{
      hook_event_name = 'PostToolUse'; session_id = 's-agent'; prompt_id = 'p-1'; turn_id = 'not-for-claude'
      tool_name = 'Agent'; tool_use_id = 'toolu_1'; duration_ms = 1234; total_cost_usd = 0.5; cost_usd = 0.5
      tool_response = @{
        agentId = 'agent-7'; resolvedModel = 'claude-test-model'; totalTokens = 999
        usage = @{ input_tokens = 120; output_tokens = 0; cache_creation_input_tokens = '15'
          cache_read_input_tokens = -1; total_tokens = 135 }
      }
    }
    Assert-Fields $record ($envelope + @('session_id', 'execution_id', 'tool', 'tool_call_id', 'model',
        'agent_id', 'outcome', 'duration_ms', 'tokens')) 'record fields'
    Assert-Equal 1 $record.schema_version 'schema_version'
    Assert-Equal 'claude' $record.runtime 'runtime'
    Assert-Equal 'basic' $record.level 'default level'
    Assert-Equal 'PostToolUse' $record.event 'event'
    Assert-Equal 's-agent' $record.session_id 'session_id'
    Assert-Equal 'p-1' $record.execution_id 'execution_id comes from prompt_id'
    Assert-Equal 'toolu_1' $record.tool_call_id 'tool_call_id'
    Assert-Equal 'agent-7' $record.agent_id 'agent_id from tool_response'
    Assert-Equal 'claude-test-model' $record.model 'subagent model'
    Assert-Equal 'completed' $record.outcome 'outcome'
    Assert-Equal 1234 $record.duration_ms 'duration_ms'
    Assert-Fields $record.tokens @('input_tokens', 'output_tokens') 'only valid native token counts'
    Assert-Equal 120 $record.tokens.input_tokens 'input_tokens'
    Assert-Equal 0 $record.tokens.output_tokens 'a reported zero is kept'

    $raw = Get-LogText $repo
    Assert-True ($raw -cmatch '"observed_at":"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?Z"') 'observed_at must be ISO 8601 UTC'
    Assert-True ($raw.StartsWith('{', [StringComparison]::Ordinal) -and $raw.EndsWith("}`n", [StringComparison]::Ordinal)) 'one newline-terminated object'
    Assert-True ([IO.File]::ReadAllBytes(@(Get-LogFiles $repo)[0].FullName)[0] -eq 123) 'UTF-8 without BOM'
    Assert-True (@(Get-LogFiles $repo)[0].Name -cmatch '^[a-f0-9]{64}\.current\.jsonl$') 'active file name must not expose IDs'
  }

  Test-Case 'a minimal event yields only the envelope and the IDs it brought' {
    $repo = New-Repo
    $record = Get-SingleRecord $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-min' }
    Assert-Fields $record ($envelope + @('session_id')) 'record fields'
  }

  Test-Case 'payload with BOM, empty and case-colliding keys and over 2 MB is still recorded' {
    $repo = New-Repo
    $big = 'x' * 3MB
    $json = [string] [char] 0xFEFF + '{"hook_event_name":"PostToolUse","session_id":"s-big","tool_name":"Read",' +
      '"tool_response":{"a":1,"A":2,"":3,"content":"' + $big + '"}}'
    $record = Get-SingleRecord $repo 'claude' $json
    Assert-Equal 'Read' $record.tool 'tool'
    Assert-True ((Get-LogText $repo).Length -lt 1000) 'tool output must not be copied'
  }

  Test-Case 'Claude skill is recorded only on the event that proves it' {
    $repo = New-Repo
    $skillDirectory = Join-Path $repo.Root '.claude\skills\local-skill'
    [void] [IO.Directory]::CreateDirectory($skillDirectory)
    [IO.File]::WriteAllText((Join-Path $skillDirectory 'SKILL.md'), 'synthetic', $utf8)
    $expansion = @{ hook_event_name = 'UserPromptExpansion'; session_id = 's-skill'; prompt_id = 'p-1'
      expansion_type = 'slash_command'; command_name = 'local-skill'; command_args = "$marker args" }
    Invoke-Observer $repo 'claude' $expansion
    $expansion.command_name = 'legacy-command'
    Invoke-Observer $repo 'claude' $expansion
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'PostToolUse'; session_id = 's-skill'; prompt_id = 'p-1'
      tool_name = 'Skill'; tool_input = @{ skill = 'tool-skill'; args = "$marker args" }
      tool_response = @{ success = $false } }
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'PostToolUse'; session_id = 's-skill'; prompt_id = 'p-1'
      tool_name = 'Bash'; tool_input = @{ skill = 'not-a-skill-call' } }

    $files = @(Get-LogFiles $repo)
    Assert-Equal 1 $files.Count 'one writer per session'
    $records = @(Read-Records $files[0].FullName)
    Assert-Equal 4 $records.Count 'record count'
    Assert-Equal 'local-skill' $records[0].skill 'slash command backed by a local SKILL.md'
    Assert-True ($null -eq $records[1].PSObject.Properties['skill']) 'a command without SKILL.md is not a skill'
    Assert-Equal 'tool-skill' $records[2].skill 'Skill tool call'
    Assert-Equal 'failed' $records[2].outcome 'Skill with success=false'
    Assert-True ($null -eq $records[3].PSObject.Properties['skill']) 'skill must not propagate to other events'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'skill arguments must not be logged'
  }

  Test-Case 'Codex model request: turn_id and native tokens, nothing derived' {
    $repo = New-Repo
    $record = Get-SingleRecord $repo 'codex' @{
      hook_event_name = 'PostModelRequest'; session_id = 's-codex'; turn_id = 't-1'; prompt_id = 'not-for-codex'
      model = 'gpt-test'; status = 'completed'
      token_usage = @{ input_tokens = 10; cached_input_tokens = 4; cache_write_input_tokens = 2
        output_tokens = 5; total_tokens = 999 }
    }
    Assert-Fields $record ($envelope + @('session_id', 'execution_id', 'model', 'outcome', 'tokens')) 'record fields'
    Assert-Equal 'codex' $record.runtime 'runtime'
    Assert-Equal 't-1' $record.execution_id 'execution_id comes from turn_id'
    Assert-Equal 'completed' $record.outcome 'outcome comes from status'
    Assert-Fields $record.tokens @('input_tokens', 'cached_input_tokens', 'cache_write_input_tokens',
      'output_tokens', 'total_tokens') 'only reported token keys'
    Assert-Equal 2 $record.tokens.cache_write_input_tokens 'cache_write_input_tokens'
    Assert-Equal 999 $record.tokens.total_tokens 'total_tokens is copied, not recomputed'
  }

  Test-Case 'Codex tool event: no skill, outcome, duration or tokens' {
    $repo = New-Repo
    $record = Get-SingleRecord $repo 'codex' @{
      hook_event_name = 'PostToolUse'; session_id = 's-codex'; turn_id = 't-1'; tool_name = 'Skill'
      tool_use_id = 'call_1'; duration_ms = 50; tool_input = @{ skill = 'not-provable' }
      tool_response = @{ success = $false; usage = @{ input_tokens = 1 } }
    }
    Assert-Fields $record ($envelope + @('session_id', 'execution_id', 'tool', 'tool_call_id')) 'record fields'
  }

  Test-Case 'events outside the runtime list and unreadable input write nothing' {
    $repo = New-Repo
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'PreToolUse'; session_id = 's-x'; tool_name = 'Bash' }
    Invoke-Observer $repo 'codex' @{ hook_event_name = 'PostToolUseFailure'; session_id = 's-x' }
    Invoke-Observer $repo 'claude' "{ not json $marker"
    Assert-Equal 0 @(Get-LogFiles $repo).Count 'log file count'
  }

  # --- Explicit skill invocations ---

  $invocationFields = $envelope + @('worktree_id', 'invocation_id')

  Test-Case 'Codex signal transport validates file evidence, orders a late start and deduplicates replay' {
    $repo = New-Repo @{ enabled = $true; runtimes = @('codex'); rotationBytes = 1 }
    $skill = Join-Path $repo.Root '.agents\skills\aisy-specify-feature\SKILL.md'
    Write-Text $skill "---`nname: aisy-specify-feature`n---`n$marker"
    $hash = (Get-FileHash -LiteralPath $skill -Algorithm SHA256).Hash.ToLowerInvariant()
    $plan = '20261226-sandbox'
    $file = Join-Path $repo.Root "specs\$plan\requirements.md"
    $start = New-CodexSignal $repo @{ event = 'start'; skill = 'aisy-specify-feature'; skill_file = $skill }
    $id = ($start.tool_response.Substring(6) | ConvertFrom-Json).invocation_id
    Assert-Equal 0 @(Get-LogFiles $repo).Count 'sender cannot create logs'
    Write-Text $skill "changed after projection"
    $activity = @{ event = 'activity'; invocation_id = $id; plan = $plan }
    $late = Start-Observer $repo 'codex'
    Send-Payload $late $start
    $selection = New-CodexSignal $repo ($activity + @{ activity = 'selection' })
    Wait-Observer $late
    Invoke-Observer $repo 'codex' $start
    Invoke-Observer $repo 'codex' $selection
    $document = $activity + @{ artifact = 'requirements'; artifact_file = $file }
    $before = New-CodexSignal $repo ($document + @{ activity = 'baseline' })
    Write-Text $file "# $marker"
    Invoke-Observer $repo 'codex' $before
    $after = New-CodexSignal $repo ($document + @{ activity = 'artifact' })
    Invoke-Observer $repo 'codex' $after
    Invoke-Observer $repo 'codex' $selection
    Invoke-Observer $repo 'codex' (New-CodexSignal $repo ($activity + @{ activity = 'delivery' }))
    $end = New-CodexSignal $repo @{ event = 'end'; invocation_id = $id; outcome = 'completed'; evidence = 'verified' }
    Invoke-Observer $repo 'codex' $end
    Invoke-Observer $repo 'codex' $end
    $all = @(Get-LogRecords $repo)
    $v2 = @($all | Where-Object schema_version -eq 2 | Sort-Object observed_at)
    Assert-Equal 9 @($all | Where-Object schema_version -eq 1).Count 'native hooks preserved'
    Assert-Equal 6 $v2.Count 'each explicit signal once across rotation'
    Assert-Equal $hash $v2[0].skill_sha256 'sender checked effective copy'
    Assert-Equal 's-sandbox' $v2[0].session_id 'native session'
    Assert-Equal 't-sandbox' $v2[0].execution_id 'native turn'
    Assert-Equal $true $v2[2].absent 'absence before generation'
    Assert-Equal 'completed' $v2[-1].outcome 'document delivered'
    Assert-Equal $id ($v2.invocation_id | Select-Object -Unique) 'one invocation'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'sensitive data in transport'
    Assert-True (-not (Get-LogText $repo).Contains('Observe.ps1')) 'command persisted'
  }

  Test-Case 'Codex signal transport rejects unrelated commands, altered receipts and excluded senders' {
    $repo = New-Repo @{ enabled = $true; runtimes = @('codex') }
    $start = @{ event = 'start'; skill = 'aisy-digest' }
    $one = New-CodexSignal $repo $start
    $two = New-CodexSignal $repo $start
    Assert-True ($one.tool_response -cne $two.tool_response) 'distinct receipts in a turn'
    $command = $one.tool_input.command
    $other = New-Repo
    foreach ($bad in @("Write-Output '$marker'", "$command; echo $marker", $command.Replace('digest','clarify'),
        $command.Replace($repo.Script,$other.Script))) {
      $copy = $one.Clone()
      $copy.tool_input = @{ command = $bad }
      Invoke-Observer $repo 'codex' $copy
    }
    $copy = $one.Clone()
    $copy.tool_response = $one.tool_response -creplace '"invocation_id":"[a-f0-9]{32}"','"invocation_id":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"'
    Invoke-Observer $repo 'codex' $copy
    $copy = $one.Clone()
    $copy.tool_name = 'Skill'
    Invoke-Observer $repo 'codex' $copy
    Invoke-Observer $other 'codex' $one
    Assert-Equal 0 @(Get-LogRecords $other | Where-Object schema_version -eq 2).Count 'foreign receipt'
    $off = Join-Path $repo.Root '.git\aisy\observability-worktree\off.codex'
    Write-Text $off ''
    Invoke-Observer $repo 'codex' $one
    New-CodexSignal $repo $start -Silent
    Remove-Item -LiteralPath $off
    Write-Text (Join-Path (Split-Path $repo.Script) 'config.local.json') '{"enabled":true,"level":"diagnostic"}'
    Invoke-Observer $repo 'codex' $two
    New-CodexSignal $repo @{ event = 'start'; skill = 'unknown' } -Silent
    New-CodexSignal (New-Repo @{ enabled = $false }) $start -Silent
    Assert-Equal 0 @(Get-LogRecords $repo | Where-Object schema_version -eq 2).Count 'invalid signal accepted'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'command content leaked'
  }

  Test-Case 'two concurrent starts in one Codex turn keep separate activity and functional outcomes' {
    $repo = New-Repo
    $file = Join-Path $repo.Root '.agents\skills\aisy-implement-feature\SKILL.md'
    Write-Text $file "---`nname: aisy-implement-feature`n---`n$marker"
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    $turn = @{ session_id = 's-shared'; execution_id = 't-shared' }
    $start = $turn + @{ event = 'start'; skill = 'aisy-implement-feature'; skill_file = $file }
    $writers = @(1..2 | ForEach-Object { Start-Observer $repo 'codex' -Invocation })
    foreach ($writer in $writers) { Send-Payload $writer $start }
    $first, $second = foreach ($writer in $writers) { Wait-Observer $writer -ExpectId }
    Assert-True ($first -cne $second) 'each start gets its own ID'

    Invoke-Signal $repo 'codex' ($turn + @{ event = 'activity'; invocation_id = $first
      activity = 'tool'; tool_call_id = 'call-1' })
    Invoke-Signal $repo 'codex' ($turn + @{ event = 'activity'; activity = 'tool'; tool_call_id = 'unlinked' })
    Invoke-Observer $repo 'codex' @{ hook_event_name = 'PostModelRequest'; session_id = 's-shared'
      turn_id = 't-shared'; status = 'completed'; token_usage = @{ output_tokens = 13 } }
    Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $second; outcome = 'unknown' }
    Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $first; outcome = 'blocked'; evidence = 'intervention' }

    $records = @(Get-LogRecords $repo)
    Assert-Equal 6 $records.Count 'two starts, one linked activity, one hook and two ends'
    $hook = @($records | Where-Object { $_.event -eq 'PostModelRequest' })[0]
    Assert-Fields $hook ($envelope + @('session_id', 'execution_id', 'outcome', 'tokens')) 'native request stays unattributed'
    Assert-Equal 1 $hook.schema_version 'hook schema'
    Assert-Equal 'completed' $hook.outcome 'technical outcome'
    Assert-Equal 13 $hook.tokens.output_tokens 'native usage'
    $blocked = @($records | Where-Object { $_.invocation_id -ceq $first })
    $unknown = @($records | Where-Object { $_.invocation_id -ceq $second })
    Assert-Equal 'start,activity,end' ($blocked.event -join ',') 'first invocation'
    Assert-Equal 'start,end' ($unknown.event -join ',') 'second invocation'
    foreach ($record in ($blocked + $unknown)) {
      Assert-Equal 2 $record.schema_version 'explicit schema'
      Assert-Equal 'codex' $record.runtime 'runtime'
      Assert-Equal $blocked[0].worktree_id $record.worktree_id 'same worktree'
    }
    Assert-True ($blocked[0].worktree_id -cmatch '^[0-9a-f]{64}$') 'opaque worktree identity'
    foreach ($record in @($blocked[0], $unknown[0])) {
      Assert-Fields $record ($invocationFields + @('session_id', 'execution_id', 'skill', 'skill_sha256')) 'start fields'
      Assert-Equal 's-shared' $record.session_id 'same session'
      Assert-Equal 't-shared' $record.execution_id 'same turn'
      Assert-Equal 'aisy-implement-feature' $record.skill 'same skill'
      Assert-Equal $hash $record.skill_sha256 'same effective copy'
    }
    Assert-Equal 'tool' $blocked[1].activity 'activity kind'
    Assert-Equal 'call-1' $blocked[1].tool_call_id 'only the linked call'
    Assert-Equal 'blocked' $blocked[2].outcome 'functional outcome'
    Assert-Equal 'intervention' $blocked[2].evidence 'blocked for human input'
    Assert-Fields $unknown[1] ($invocationFields + @('outcome')) 'no invented evidence'
    Assert-Equal 'unknown' $unknown[1].outcome 'no outcome inferred from a successful model request'
  }

  Test-Case 'the pinned version follows the loaded bytes and an update preserves earlier fingerprints' {
    $file = Join-Path $tempRoot "$marker profile\aisy-digest\SKILL.md"
    Write-Text $file "---`r`nname: aisy-digest`r`n---`r`n$marker"
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    $repo = New-Repo @{ enabled = $true; releases = @(@{ skill = 'aisy-digest'; sha256 = $hash; version = 'v1.2.3' }) }
    $start = @{ event = 'start'; skill = 'aisy-digest'; skill_file = $file
      skill_sha256 = $hash; toolkit_version = 'v9.9.9' }
    $original = Invoke-Signal $repo 'codex' $start -ExpectId
    [IO.File]::AppendAllText($file, 'local change', $utf8)
    $changedHash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    $changed = Invoke-Signal $repo 'codex' $start -ExpectId
    Write-Text $file "---`nname: aisy-for-dummies`n---`n$marker"
    $mismatch = Invoke-Signal $repo 'codex' $start -ExpectId

    $records = @(Get-LogRecords $repo)
    Assert-Equal 3 $records.Count 'three starts'
    $official = @($records | Where-Object { $_.invocation_id -ceq $original })[0]
    $local = @($records | Where-Object { $_.invocation_id -ceq $changed })[0]
    $unverified = @($records | Where-Object { $_.invocation_id -ceq $mismatch })[0]
    Assert-Equal $hash $official.skill_sha256 'historical bytes'
    Assert-Equal 'v1.2.3' $official.toolkit_version 'version from the matching pin'
    Assert-Equal $changedHash $local.skill_sha256 'local bytes override caller claims'
    Assert-Fields $local ($invocationFields + @('skill', 'skill_sha256')) 'no pin for local changes'
    Assert-Fields $unverified ($invocationFields + @('skill')) 'wrong skill header leaves version unknown'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'no skill path or content'
  }

  Test-Case 'only the planner that generated a plan can close as verified across rotated segments' {
    $repo = New-Repo @{ enabled = $true; rotationBytes = 1 }
    $plan = '20261219-sample'
    $file = Join-Path $repo.Root "specs\$plan\plan.md"
    $start = @{ event = 'start'; skill = 'aisy-plan-feature' }
    $document = @{ event = 'activity'; plan = $plan; artifact = 'plan'; artifact_file = $file }
    $end = @{ event = 'end'; outcome = 'completed'; evidence = 'verified' }
    $author = Invoke-Signal $repo 'codex' $start -ExpectId
    Invoke-Signal $repo 'codex' @{ event = 'activity'; invocation_id = $author; activity = 'selection'; plan = $plan }
    Invoke-Signal $repo 'codex' ($document + @{ invocation_id = $author; activity = 'baseline' })
    Write-TestPlan $file $plan
    Invoke-Signal $repo 'codex' ($document + @{ invocation_id = $author; activity = 'artifact' })
    Invoke-Signal $repo 'codex' @{ event = 'activity'; invocation_id = $author; activity = 'delivery'; plan = $plan }
    Invoke-Signal $repo 'codex' ($end + @{ invocation_id = $author })

    # A later invocation sees the same file before and after. The first baseline belongs to the author.
    $later = Invoke-Signal $repo 'codex' $start -ExpectId
    Invoke-Signal $repo 'codex' @{ event = 'activity'; invocation_id = $later; activity = 'selection'; plan = $plan }
    Invoke-Signal $repo 'codex' ($document + @{ invocation_id = $later; activity = 'baseline' })
    Invoke-Signal $repo 'codex' ($document + @{ invocation_id = $later; activity = 'artifact' })
    Invoke-Signal $repo 'codex' @{ event = 'activity'; invocation_id = $later; activity = 'delivery'; plan = $plan }
    Invoke-Signal $repo 'codex' ($end + @{ invocation_id = $later })
    Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $later; outcome = 'partial'; evidence = 'verified' }

    $records = @(Get-LogRecords $repo)
    $before = @($records | Where-Object { $_.activity -eq 'baseline' -and $_.invocation_id -ceq $author })[0]
    Assert-Equal $true $before.absent 'plan initially absent'
    Assert-True ($before.artifact_id -cmatch '^[0-9a-f]{64}$') 'opaque document identity'
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    $proofs = @($records | Where-Object { $_.artifact_sha256 })
    Assert-Equal 3 $proofs.Count 'new artifact, then unchanged baseline and artifact'
    foreach ($proof in $proofs) {
      Assert-Equal $hash $proof.artifact_sha256 'actual plan bytes'
      Assert-Equal $before.artifact_id $proof.artifact_id 'same document'
    }
    $ends = @($records | Where-Object { $_.event -eq 'end' })
    Assert-Equal 1 $ends.Count 'unchanged plan is insufficient'
    Assert-Equal 0 @($records | Where-Object { $_.invocation_id -ceq $later -and $_.outcome }).Count 'later start remains unresolved'
    Assert-Equal $author $ends[0].invocation_id 'verified author'
    Assert-Equal 'completed' $ends[0].outcome 'functional outcome'
    Assert-Equal 'verified' $ends[0].evidence 'file verification'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'no document contents'
  }

  $plan = '20261219-sample'
  $other = '20261219-other'
  foreach ($scenario in @(
    @{ name = 'different selection'; selected = $other; delivered = $plan }
    @{ name = 'missing selection'; delivered = $plan }
    @{ name = 'conflicting selections'; selected = @($plan, $other); delivered = $plan }
    @{ name = 'different delivery'; selected = $plan; delivered = $other }
    @{ name = 'missing delivery'; selected = $plan }
    @{ name = 'another dated folder'; selected = $plan; delivered = $plan; folder = $other }
    @{ name = 'unrelated folder'; selected = $plan; delivered = $plan; folder = 'other' }
  )) {
    Test-Case "planner refuses completed and partial with $($scenario.name)" {
      $repo = New-Repo
      $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-plan-feature' } -ExpectId
      $activity = @{ event = 'activity'; invocation_id = $id }
      foreach ($selected in $scenario.selected) {
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'selection'; plan = $selected })
      }
      $folder = if ($scenario.folder) { $scenario.folder } else { $plan }
      $file = Join-Path $repo.Root "specs\$folder\plan.md"
      $document = $activity + @{ plan = $plan; artifact = 'plan'; artifact_file = $file }
      Invoke-Signal $repo 'codex' ($document + @{ activity = 'baseline' })
      Write-TestPlan $file $plan
      Invoke-Signal $repo 'codex' ($document + @{ activity = 'artifact' })
      if ($scenario.delivered) {
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'delivery'; plan = $scenario.delivered })
      }
      foreach ($outcome in 'completed', 'partial') {
        Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $id; evidence = 'verified'; outcome = $outcome }
        $records = @(Get-LogRecords $repo)
        Assert-Equal 0 @($records | Where-Object { $_.event -eq 'end' }).Count "unproved $outcome"
      }
      $selections = @($records | Where-Object { $_.activity -eq 'selection' })
      $deliveries = @($records | Where-Object { $_.activity -eq 'delivery' })
      $pair = @($records | Where-Object { $_.artifact_id })
      Assert-Equal ($scenario.selected -join ',') ($selections.plan -join ',') 'recorded selection'
      Assert-Equal ($scenario.delivered -join ',') ($deliveries.plan -join ',') 'recorded delivery'
      if ($scenario.folder) {
        Assert-Equal 0 $pair.Count 'wrong plan folder excluded'
      } else {
        Assert-Equal 'baseline,artifact' ($pair.activity -join ',') 'valid pair present'
        Assert-Equal "$plan,$plan" ($pair.plan -join ',') 'document identity'
      }
    }
  }

  Test-Case 'planner can close partial after changing the selected v1 plan in its historical folder' {
    $repo = New-Repo
    $file = Join-Path $repo.Root 'specs\005-legacy\plan.md'
    Write-TestPlan $file $plan
    $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-plan-feature' } -ExpectId
    $activity = @{ event = 'activity'; invocation_id = $id; plan = $plan }
    Invoke-Signal $repo 'codex' ($activity + @{ activity = 'selection' })
    $document = $activity + @{ artifact = 'plan'; artifact_file = $file }
    Invoke-Signal $repo 'codex' ($document + @{ activity = 'baseline' })
    [IO.File]::AppendAllText($file, "`n  - Check: Verify the new behavior.", $utf8)
    Invoke-Signal $repo 'codex' ($document + @{ activity = 'artifact' })
    Invoke-Signal $repo 'codex' ($activity + @{ activity = 'delivery' })
    Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $id; outcome = 'partial'; evidence = 'verified' }
    $records = @(Get-LogRecords $repo)
    Assert-Equal 'selection,baseline,artifact,delivery' (@($records | Where-Object { $_.activity }).activity -join ',') 'plan evidence'
    Assert-Equal 'partial' $records[-1].outcome 'changed historical plan'
  }

  Test-Case 'specification refuses completed and partial when one delivery replaced existing requirements' {
    $repo = New-Repo
    $plans = @('20261219-new', '20261219-existing')
    Write-Text (Join-Path $repo.Root "specs\$($plans[1])\requirements.md") '# Previous requirements'
    $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-specify-feature' } -ExpectId
    $activity = @{ event = 'activity'; invocation_id = $id }
    foreach ($plan in $plans) {
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'selection'; plan = $plan })
    }
    foreach ($plan in $plans) {
      $file = Join-Path $repo.Root "specs\$plan\requirements.md"
      $document = $activity + @{ plan = $plan; artifact = 'requirements'; artifact_file = $file }
      Invoke-Signal $repo 'codex' ($document + @{ activity = 'baseline' })
      Write-Text $file "# Requirements for $plan"
      Invoke-Signal $repo 'codex' ($document + @{ activity = 'artifact' })
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'delivery'; plan = $plan })
    }
    $records = @(Get-LogRecords $repo)
    $pairs = @($records | Where-Object { $_.artifact_id })
    Assert-Equal 'baseline,artifact,baseline,artifact' ($pairs.activity -join ',') 'both pairs recorded'
    Assert-Equal $true $pairs[0].absent 'first document created'
    Assert-True ($pairs[2].artifact_sha256 -and $pairs[2].artifact_sha256 -cne $pairs[3].artifact_sha256) 'second document replaced'
    Assert-Equal 2 @($records | Where-Object { $_.activity -eq 'delivery' }).Count 'both deliveries claimed'
    foreach ($outcome in 'completed', 'partial') {
      Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $id; evidence = 'verified'; outcome = $outcome }
      Assert-Equal 0 @(Get-LogRecords $repo | Where-Object { $_.event -eq 'end' }).Count "unproved $outcome"
    }
  }

  Test-Case 'specification can close partially with one of two selected features and complete only with both' {
    foreach ($outcome in 'partial', 'completed') {
      $repo = New-Repo @{ enabled = $true; rotationBytes = 1 }
      $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-specify-feature' } -ExpectId
      $activity = @{ event = 'activity'; invocation_id = $id }
      $plans = @('20261219-first', '20261219-second')
      foreach ($plan in $plans) {
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'selection'; plan = $plan })
      }
      foreach ($plan in $plans) {
        $file = Join-Path $repo.Root "specs\$plan\requirements.md"
        $document = $activity + @{ plan = $plan; artifact = 'requirements'; artifact_file = $file }
        Invoke-Signal $repo 'codex' ($document + @{ activity = 'baseline' })
        if ($outcome -eq 'partial' -and $plan -eq $plans[1]) { continue }
        Write-Text $file "# Requirements for $plan"
        Invoke-Signal $repo 'codex' ($document + @{ activity = 'artifact' })
        if ($outcome -eq 'partial') {
          Invoke-Signal $repo 'codex' @{ event = 'end'; invocation_id = $id; evidence = 'verified'; outcome = 'partial' }
          Assert-Equal 0 @(Get-LogRecords $repo | Where-Object { $_.event -eq 'end' }).Count 'requirements not delivered yet'
        }
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'delivery'; plan = $plan })
      }

      $end = @{ event = 'end'; invocation_id = $id; evidence = 'verified' }
      Invoke-Signal $repo 'codex' ($end + @{ outcome = 'completed' })
      if ($outcome -eq 'partial') {
        Assert-Equal 0 @(Get-LogRecords $repo | Where-Object { $_.event -eq 'end' }).Count 'second selection still pending'
        Invoke-Signal $repo 'codex' ($end + @{ outcome = 'partial' })
      }
      $records = @(Get-LogRecords $repo)
      Assert-Equal 2 @($records | Where-Object { $_.activity -eq 'selection' }).Count 'both selections recorded'
      $ends = @($records | Where-Object { $_.event -eq 'end' })
      Assert-Equal 1 $ends.Count 'one verified close'
      Assert-Equal $outcome $ends[0].outcome 'coverage of selected requirements'
    }
  }

  Test-Case 'a verified subset and a cancellation keep their distinct outcomes and evidence' {
    foreach ($result in @(@{ outcome = 'partial'; evidence = 'verified' }, @{ outcome = 'abandoned'; evidence = 'cancelled' })) {
      $repo = New-Repo
      $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
      Invoke-Signal $repo 'codex' ($result + @{ event = 'end'; invocation_id = $id })
      $records = @(Get-LogRecords $repo)
      Assert-Equal 'start,end' ($records.event -join ',') "one $($result.outcome) close"
      Assert-Equal $id $records[1].invocation_id 'closed invocation'
      Assert-Equal $result.outcome $records[1].outcome 'functional outcome'
      Assert-Equal $result.evidence $records[1].evidence 'supporting evidence'
    }
  }

  Test-Case 'Claude conversation accepts only explicit goal completion and excludes sensitive signal fields' {
    $repo = New-Repo @{ enabled = $true; level = 'diagnostic' }
    $private = @{ prompt = "$marker prompt"; response = "$marker answer"; arguments = "$marker args"
      transcript_path = "C:\$marker\chat"; tool_input = @{ command = $marker }; tool_response = @{ stdout = $marker } }
    $id = Invoke-Signal $repo 'claude' ($private + @{ event = 'start'; skill = 'aisy-digest' }) -ExpectId
    $activity = $private + @{ event = 'activity'; invocation_id = $id; activity = 'tool' }
    Invoke-Signal $repo 'claude' ($activity + @{ tool_call_id = "sk-$marker" })
    Invoke-Signal $repo 'claude' ($activity + @{ tool_call_id = 'call-1' })
    $end = $private + @{ event = 'end'; invocation_id = $id; outcome = 'completed' }
    Invoke-Signal $repo 'claude' $end
    Invoke-Signal $repo 'claude' ($end + @{ evidence = 'verified' })
    Invoke-Signal $repo 'codex' ($end + @{ evidence = 'goal_met' })
    Assert-Equal 2 @(Get-LogRecords $repo).Count 'no unsafe activity, incomplete, mismatched or cross-runtime close'

    $writers = @(1..2 | ForEach-Object { Start-Observer $repo 'claude' -Invocation })
    foreach ($writer in $writers) { Send-Payload $writer ($end + @{ evidence = 'goal_met' }) }
    foreach ($writer in $writers) { Wait-Observer $writer }
    Invoke-Signal $repo 'claude' ($activity + @{ tool_call_id = 'too-late' })
    $records = @(Get-LogRecords $repo)
    Assert-Equal 'start,activity,end' ($records.event -join ',') 'one terminal event and no later activity'
    foreach ($record in $records) {
      Assert-Equal $id $record.invocation_id 'same invocation'
      Assert-Equal 'claude' $record.runtime 'runtime'
      Assert-Equal 'diagnostic' $record.level 'level'
    }
    Assert-Fields $records[0] ($invocationFields + @('skill')) 'unknown fingerprint without a file'
    Assert-Fields $records[1] ($invocationFields + @('activity', 'tool_call_id')) 'only the tool link'
    Assert-Equal 'call-1' $records[1].tool_call_id 'safe tool ID'
    Assert-Fields $records[2] ($invocationFields + @('outcome', 'evidence')) 'no conversation'
    Assert-Equal 'completed' $records[2].outcome 'conversational completion'
    Assert-Equal 'goal_met' $records[2].evidence 'explicit evidence'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'sensitive signal content reached the log'
  }

  Test-Case 'disabled, excluded, invalid and unwritable starts stay silent and return no ID' {
    $start = @{ event = 'start'; skill = 'aisy-digest' }
    foreach ($config in @($null, @{ enabled = $false }, @{ enabled = $true; runtimes = @('claude') })) {
      $repo = New-Repo $config
      Invoke-Signal $repo 'codex' $start
      Assert-True (-not (Test-Path -LiteralPath $repo.Logs)) 'capture requires an enabled runtime'
    }
    $repo = New-Repo
    $other = New-GitRepo 'unrelated'
    Invoke-Signal (Get-SessionRepo $repo.Root $other) 'codex' $start
    Invoke-Signal $repo 'codex' "{ invalid $marker"
    Invoke-Signal $repo 'codex' @{ event = 'start'; skill = "unknown-$marker" }
    Write-Text (Join-Path $repo.Root '.git\aisy\observability-worktree\off.codex') ''
    Invoke-Signal $repo 'codex' $start
    Assert-Equal 0 @(Get-LogFiles $repo).Count 'wrong clone, invalid input or excluded worktree'

    $blocked = New-Repo
    Write-Text $blocked.Logs 'occupied'
    Invoke-Signal $blocked 'codex' $start
    Assert-Equal 'occupied' ([IO.File]::ReadAllText($blocked.Logs)) 'capture failure leaves the blocking file untouched'
  }

  # --- Sanitization and levels ---

  Test-Case 'GitLab token labels stay out of basic and diagnostic logs' {
    $credential = 'glpat-' + ('a' * 20)
    foreach ($level in 'basic', 'diagnostic') {
      $repo = New-Repo @{ enabled = $true; level = $level }
      $start = @{ event = 'start'; skill = 'aisy-digest' }
      $id = Invoke-Signal $repo 'codex' ($start + @{ session_id = 's-safe' }) -ExpectId
      $tool = @{ event = 'activity'; invocation_id = $id; activity = 'tool' }
      Invoke-Signal $repo 'codex' ($tool + @{ tool_call_id = $credential })
      Invoke-Signal $repo 'codex' ($tool + @{ tool_call_id = 'call-1' })
      Invoke-Signal $repo 'codex' ($start + @{ session_id = $credential })
      Invoke-Observer $repo 'claude' @{ hook_event_name = 'PostToolUse'; session_id = $credential; tool_use_id = $credential }

      Assert-True (-not (Get-LogText $repo).Contains($credential)) "credential reached the $level log"
      $records = @(Get-LogRecords $repo)
      Assert-Equal 3 $records.Count "only a safe start, a safe activity and a sanitized hook at $level"
      $signals = @($records | Where-Object { $_.invocation_id -ceq $id })
      Assert-Equal 's-safe' $signals[0].session_id 'safe session ID'
      Assert-Equal 'call-1' $signals[1].tool_call_id 'safe tool ID'
      Assert-Equal $level $signals[1].level 'capture level'
    }
  }

  Test-Case 'embedded credentials stay out of hook labels and explicit IDs at both levels' {
    $credential = 'glpat-' + ('a' * 20)
    $npm = 'npm_' + ('a' * 36)
    $hf = 'hf_' + ('b' * 34)
    $router = 'sk-or-v1-' + ('c' * 64)
    foreach ($level in 'basic', 'diagnostic') {
      $repo = New-Repo @{ enabled = $true; level = $level }
      Invoke-Observer $repo 'codex' @{ hook_event_name = 'PostToolUse'; session_id = "s:$credential"
        turn_id = "turn.$credential"; tool_name = 'ask_user_question'; tool_use_id = "call_$credential"
        model = "model${credential}v2"; agent_type = 'type-AKIA' + ('A' * 16) + '-test'; agent_id = 'workersk-' + ('a' * 20) }
      Invoke-Observer $repo 'claude' @{ hook_event_name = 'PostToolUse'; tool_name = 'Skill'
        prompt_id = "p:ghp_$marker"; tool_input = @{ skill = "plugin:$credential" }
        session_id = "call:$npm"; tool_use_id = "call:$hf"; agent_id = "worker$router"
        model = "model$npm"; agent_type = "agent$hf" }

      $start = @{ event = 'start'; skill = 'aisy-implement-feature' }
      $id = Invoke-Signal $repo 'codex' ($start + @{ session_id = 's:task-1' }) -ExpectId
      $activity = @{ event = 'activity'; invocation_id = $id }
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'tool'; tool_call_id = "call_$credential" })
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'agent'; agent_id = "agent$credential" })
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'retry'; execution_id = "turn.sk-$marker" })
      foreach ($call in "call:$npm", "call:$hf", "worker$router") {
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'tool'; tool_call_id = $call })
      }
      foreach ($plan in "20261219-$credential", "20261219-pre$credential") {
        Invoke-Signal $repo 'codex' ($activity + @{ activity = 'selection'; plan = $plan })
      }
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'task'; plan = '20261219-task-queue-2'; task = 'T01' })
      Invoke-Signal $repo 'codex' ($start + @{ session_id = "s:$credential" })

      $raw = Get-LogText $repo
      foreach ($secret in $credential, $marker, $npm, $hf, $router) {
        Assert-True (-not $raw.Contains($secret)) "embedded credential in $level JSONL"
      }
      $records = @(Get-LogRecords $repo)
      Assert-Equal 4 $records.Count "two sanitized hooks, one safe start and one task at $level"
      $hooks = @($records | Where-Object { $_.schema_version -eq 1 })
      Assert-Equal 2 $hooks.Count 'native events retained'
      $codex = $hooks | Where-Object { $_.runtime -eq 'codex' }
      Assert-Fields $codex ($envelope + @('tool')) 'unsafe Codex labels omitted'
      Assert-Equal 'ask_user_question' $codex.tool 'safe tool name'
      Assert-Fields ($hooks | Where-Object { $_.runtime -eq 'claude' }) ($envelope + @('tool', 'outcome')) 'unsafe skill and prompt ID omitted'
      $signals = @($records | Where-Object { $_.invocation_id -ceq $id })
      Assert-Equal 's:task-1' $signals[0].session_id 'safe session ID'
      Assert-Equal '20261219-task-queue-2' $signals[1].plan 'safe plan ID'
    }
  }

  Test-Case 'opaque IDs correlate without raw values in hooks and signals at both levels' {
    $session = [guid]::NewGuid().ToString()
    $turn = 'turn.' + ('X7-aB12_' * 6)
    $call = 'call_' + ('x9Ys' * 6)
    $agent = 'worker-' + ('d' * 32)
    $plan = '20261219-internacionalizacion-de-la-ui'
    foreach ($level in 'basic', 'diagnostic') {
      $repo = New-Repo @{ enabled = $true; level = $level }
      Invoke-Observer $repo 'codex' @{ hook_event_name = 'PostToolUse'; session_id = $session; turn_id = $turn
        tool_name = 'mcp__docs__get_page'; tool_use_id = $call; agent_type = 'code-developer'; agent_id = $agent
        model = 'vendor_' + ('a' * 30) }
      $id = Invoke-Signal $repo 'codex' @{ event = 'start'; skill = 'aisy-implement-feature'
        session_id = $session; execution_id = $turn } -ExpectId
      $activity = @{ event = 'activity'; invocation_id = $id; plan = $plan }
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'tool'; tool_call_id = $call; commit = 'a' * 40 })
      Invoke-Signal $repo 'codex' ($activity + @{ activity = 'agent'; agent_id = $agent; commit = 'b' * 64 })

      $raw = Get-LogText $repo
      foreach ($opaque in $turn, $call, $agent, 'vendor_') {
        Assert-True (-not $raw.Contains($opaque)) "opaque value in $level JSONL"
      }
      $records = @(Get-LogRecords $repo)
      Assert-Equal 4 $records.Count "one hook, one start and two activities at $level"
      $hook = $records | Where-Object { $_.schema_version -eq 1 }
      $signals = @($records | Where-Object { $_.invocation_id -ceq $id })
      Assert-Equal $session $hook.session_id 'native UUID'
      Assert-Equal $session $signals[0].session_id 'same UUID on start'
      Assert-Equal 'mcp__docs__get_page' $hook.tool 'MCP tool name'
      Assert-Equal 'code-developer' $hook.agent_type 'catalog agent name'
      foreach ($key in 'execution_id', 'tool_call_id', 'agent_id') {
        Assert-True ($hook.$key -cmatch '^sha256:[a-f0-9]{64}\z') "opaque $key"
      }
      Assert-Equal $hook.execution_id $signals[0].execution_id 'same turn'
      Assert-Equal $hook.tool_call_id $signals[1].tool_call_id 'same tool call'
      Assert-Equal $hook.agent_id $signals[2].agent_id 'same agent'
      Assert-True ($hook.tool_call_id -cne $hook.agent_id) 'distinct identities'
      Assert-Equal $plan $signals[1].plan 'valid v1 plan with a long slug word'
      Assert-Equal ('a' * 40) $signals[1].commit 'SHA-1 commit'
      Assert-Equal ('b' * 64) $signals[2].commit 'SHA-256 commit'
    }
  }

  $failure = @{
    hook_event_name = 'PostToolUseFailure'; session_id = 's-fail'; prompt_id = 'p-1'; is_interrupt = $true
    tool_name = 'Bash'; tool_use_id = "sk-$marker-123456"; model = "model with $marker spaces"
    agent_id = "C:\Users\$marker\agent"; agent_type = "ghp_${marker}0123456789"
    error = "Command failed: curl -H 'Authorization: Bearer $marker'"; error_details = "$marker details"
    error_code = $marker; message = "$marker message"; prompt = "$marker prompt"
    last_assistant_message = "$marker answer"; cwd = "C:\Users\$marker\repo"
    transcript_path = "C:\Users\$marker\t.jsonl"; tool_input = @{ command = "export TOKEN=$marker" }
    tool_response = @{ stdout = "$marker output" }
  }
  $failureFields = $envelope + @('session_id', 'execution_id', 'tool', 'outcome')

  Test-Case 'basic level: no error object and no sensitive content or unsafe labels' {
    $repo = New-Repo @{ enabled = $true; level = 'basic' }
    $record = Get-SingleRecord $repo 'claude' $failure
    Assert-Fields $record $failureFields 'record fields'
    Assert-Equal 'failed' $record.outcome 'outcome'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'sensitive content reached the log'
  }

  Test-Case 'diagnostic level: adds only the fixed error classification, never the message' {
    $repo = New-Repo @{ enabled = $true; level = 'diagnostic' }
    $record = Get-SingleRecord $repo 'claude' $failure
    Assert-Fields $record ($failureFields + @('error')) 'record fields'
    Assert-Equal 'diagnostic' $record.level 'level'
    Assert-Fields $record.error @('type', 'interrupted') 'error fields'
    Assert-Equal 'tool_failure' $record.error.type 'error type'
    Assert-True ($record.error.interrupted -eq $true) 'interrupted'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'sensitive content reached the log'
  }

  Test-Case 'diagnostic level: StopFailure keeps only listed codes; Codex failure keeps only the type' {
    $repo = New-Repo @{ enabled = $true; level = 'diagnostic' }
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'StopFailure'; session_id = 's-stop'; error = 'rate_limit'
      error_details = "$marker details" }
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'StopFailure'; session_id = 's-stop'; error = "$marker" }
    $records = @(Read-Records @(Get-LogFiles $repo)[0].FullName)
    Assert-Equal 2 $records.Count 'record count'
    Assert-Fields $records[0].error @('type', 'code') 'listed code'
    Assert-Equal 'rate_limit' $records[0].error.code 'code'
    Assert-Fields $records[1].error @('type') 'an unlisted value is not a code'
    Assert-True (-not (Get-LogText $repo).Contains($marker)) 'sensitive content reached the log'

    $codex = New-Repo @{ enabled = $true; level = 'diagnostic' }
    $record = Get-SingleRecord $codex 'codex' @{ hook_event_name = 'PostModelRequest'; session_id = 's-model'
      status = 'failed'; error = "$marker model error" }
    Assert-Equal 'failed' $record.outcome 'outcome'
    Assert-Fields $record.error @('type') 'error fields'
    Assert-Equal 'model_request' $record.error.type 'error type'
    Assert-True (-not (Get-LogText $codex).Contains($marker)) 'sensitive content reached the log'
  }

  # --- Storage: truncation, rotation, retention, concurrency ---

  Test-Case 'a truncated previous line is not glued to the next record' {
    $repo = New-Repo
    $payload = @{ hook_event_name = 'UserPromptSubmit'; session_id = 's-cut'; prompt_id = 'p-1' }
    Invoke-Observer $repo 'claude' $payload
    $active = @(Get-LogFiles $repo)[0].FullName
    [IO.File]::AppendAllText($active, '{"schema_ver', $utf8)
    $payload.prompt_id = 'p-2'
    Invoke-Observer $repo 'claude' $payload
    $lines = [IO.File]::ReadAllLines($active, $utf8)
    Assert-Equal 3 $lines.Count 'line count'
    Assert-Equal '{"schema_ver' $lines[1] 'truncated line stays alone'
    Assert-Equal 'p-1' ($lines[0] | ConvertFrom-Json).execution_id 'earlier record'
    Assert-Equal 'p-2' ($lines[2] | ConvertFrom-Json).execution_id 'new record'
  }

  Test-Case 'rotation closes the active file intact and then removes expired closed files' {
    $repo = New-Repo @{ enabled = $true; rotationBytes = 1 }
    $payload = @{ hook_event_name = 'UserPromptSubmit'; session_id = 's-rot'; prompt_id = 'p-1' }
    Invoke-Observer $repo 'claude' $payload
    $files = @(Get-LogFiles $repo)
    Assert-Equal 1 $files.Count 'an empty file is never rotated, even if the line exceeds the threshold'
    $activeName = $files[0].Name
    $expired = New-AgedFile $repo ((New-WriterKey) + '.' + ('1' * 32) + '.jsonl') 8
    $payload.prompt_id = 'p-2'
    Invoke-Observer $repo 'claude' $payload

    Assert-True (-not (Test-Path -LiteralPath $expired)) 'rotation must trigger cleanup'
    $files = @(Get-LogFiles $repo)
    Assert-Equal 2 $files.Count 'one segment plus one active file'
    $key = $activeName.Substring(0, 64)
    $segment = @($files | Where-Object { $_.Name -cmatch "^$key\.[a-f0-9]{32}\.jsonl$" })
    Assert-Equal 1 $segment.Count 'closed segment of the same writer'
    Assert-Equal 'p-1' (@(Read-Records $segment[0].FullName)[0].execution_id) 'segment content'
    Assert-Equal 'p-2' (@(Read-Records (Join-Path $repo.Logs $activeName))[0].execution_id) 'active content'
  }

  Test-Case 'SessionStart removes expired closed files and keeps recent and foreign ones (default 7 days)' {
    $repo = New-Repo
    $oldSegment = New-AgedFile $repo ((New-WriterKey) + '.' + ('1' * 32) + '.jsonl') 8
    $abandoned = New-AgedFile $repo ((New-WriterKey) + '.current.jsonl') 8
    $recentSegment = New-AgedFile $repo ((New-WriterKey) + '.' + ('2' * 32) + '.jsonl') 6
    $recentActive = New-AgedFile $repo ((New-WriterKey) + '.current.jsonl') 0
    $foreign = New-AgedFile $repo 'notes.jsonl' 30
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-clean' }
    Assert-True (-not (Test-Path -LiteralPath $oldSegment)) 'expired segment must be removed'
    Assert-True (-not (Test-Path -LiteralPath $abandoned)) 'abandoned .current must be removed'
    Assert-True (Test-Path -LiteralPath $recentSegment) 'recent segment must be kept'
    Assert-True (Test-Path -LiteralPath $recentActive) 'active file must be kept'
    Assert-True (Test-Path -LiteralPath $foreign) 'a file the writer did not name must be kept'
  }

  Test-Case 'configured retentionDays replaces the default' {
    $repo = New-Repo @{ enabled = $true; retentionDays = 30 }
    $kept = New-AgedFile $repo ((New-WriterKey) + '.' + ('1' * 32) + '.jsonl') 8
    $removed = New-AgedFile $repo ((New-WriterKey) + '.' + ('2' * 32) + '.jsonl') 31
    Invoke-Observer $repo 'codex' @{ hook_event_name = 'SessionStart'; session_id = 's-retain' }
    Assert-True (Test-Path -LiteralPath $kept) '8-day file must be kept with 30-day retention'
    Assert-True (-not (Test-Path -LiteralPath $removed)) '31-day file must be removed'
  }

  Test-Case 'a writer holding its mutex keeps its expired active file, and no second writer enters' {
    $repo = New-Repo
    $payload = @{ hook_event_name = 'UserPromptSubmit'; session_id = 's-held'; prompt_id = 'p-1' }
    Invoke-Observer $repo 'claude' $payload
    $active = @(Get-LogFiles $repo)[0]
    $before = [IO.File]::ReadAllText($active.FullName, $utf8)
    [IO.File]::SetLastWriteTimeUtc($active.FullName, [DateTime]::UtcNow.AddDays(-8))
    # This runner process plays the other writer that owns the file.
    $mutex = [Threading.Mutex]::new($false, "AIsyObservability-$($active.Name.Substring(0, 64))")
    try {
      Assert-True ($mutex.WaitOne(0)) 'runner could not take the writer mutex'
      try {
        Invoke-Observer $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-other' }
        Assert-True (Test-Path -LiteralPath $active.FullName) 'a file in use must not be deleted'
        $payload.prompt_id = 'p-2'
        Invoke-Observer $repo 'claude' $payload
        Assert-Equal $before ([IO.File]::ReadAllText($active.FullName, $utf8)) 'write without the lock must be dropped'
      } finally { $mutex.ReleaseMutex() }
    } finally { $mutex.Dispose() }

    # Control: the same expired file is removed once nobody holds it, so the survival above was the mutex.
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-other' }
    Assert-True (-not (Test-Path -LiteralPath $active.FullName)) 'released expired file must be removed'
  }

  Test-Case 'overlapping writers of one session rotate without losing, duplicating or deleting records' {
    $repo = New-Repo @{ enabled = $true; rotationBytes = 1 }
    $expired = New-AgedFile $repo ((New-WriterKey) + '.' + ('1' * 32) + '.jsonl') 8
    $ids =@(1..6 | ForEach-Object { "call-$_" })
    $observers = @($ids | ForEach-Object { Start-Observer $repo 'claude' })
    # All processes are alive and waiting on stdin; release them together to force the overlap.
    Start-Sleep -Seconds 2
    for ($i = 0; $i -lt $ids.Count; $i++) {
      Send-Payload $observers[$i] @{ hook_event_name = 'PostToolUse'; session_id = 's-parallel'
        tool_name = 'Read'; tool_use_id = $ids[$i] }
    }
    foreach ($observer in $observers) { Wait-Observer $observer }

    Assert-True (-not (Test-Path -LiteralPath $expired)) 'expired segment must be removed'
    $files = @(Get-LogFiles $repo)
    Assert-Equal 1 @($files | Where-Object { $_.Name -clike '*.current.jsonl' }).Count 'one active file'
    Assert-Equal 6 $files.Count 'five closed segments plus the active file'
    $written = @($files | ForEach-Object { Read-Records $_.FullName } | ForEach-Object { $_.tool_call_id } | Sort-Object)
    Assert-Equal ($ids -join ',') ($written -join ',') 'every record exactly once'
  }

  Test-Case 'an unwritable log destination ends silently with exit code 0' {
    $repo = New-Repo
    [IO.File]::WriteAllText($repo.Logs, 'occupied', $utf8)
    Invoke-Observer $repo 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-blocked' }
    Assert-Equal 'occupied' ([IO.File]::ReadAllText($repo.Logs, $utf8)) 'the blocking file must be untouched'
  }

  # --- Activation: Set-Observability.ps1 ---

  Test-Case 'Enable installs under .git and appends hooks after the existing ones' {
    $repo = New-ActivationRepo 'enable'
    [void] (Invoke-Installer $repo.Root 'Enable' 'both')
    Assert-Equal (Get-Bytes $source) (Get-Bytes (Join-Path $repo.Installed 'Observe.ps1')) 'installed script'
    Assert-True ((Read-JsonFile (Join-Path $repo.Installed 'config.local.json'))['enabled'] -eq $true) 'config enabled'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $repo.Root '.aisy'))) 'nothing is installed in the working tree'
    Assert-Equal '' (@(Invoke-TestGit $repo.Root @('status', '--porcelain', '--untracked-files=all')) -join ';') 'git status'
    Assert-Equal 0 @(Get-ChildItem -LiteralPath (Join-Path $repo.Installed 'logs') -File).Count 'the activation check leaves no log'

    $claude = Read-JsonFile $repo.Claude
    $codex = Read-JsonFile $repo.Codex
    foreach ($name in $claudeEvents) { Assert-Equal 1 @(Get-ToolkitHandlers $claude $name).Count "claude $name handlers" }
    foreach ($name in $codexEvents) { Assert-Equal 1 @(Get-ToolkitHandlers $codex $name).Count "codex $name handlers" }
    Assert-Equal 'echo user-stop' $claude['hooks']['Stop'][0]['hooks'][0]['command'] 'user Stop hook stays first'
    Assert-Equal 'echo user-codex' $codex['hooks']['Stop'][0]['hooks'][0]['command'] 'user Codex hook stays first'
    Assert-Equal 'python guard.py & echo <done>' $claude['hooks']['PreToolUse'][0]['hooks'][0]['command'] 'user PreToolUse hook'
    Assert-Equal 'description,hooks' (@($codex.Keys | Sort-Object) -join ',') 'Codex accepts no other top-level keys'
    $text = Get-CompactJson ([IO.File]::ReadAllText($repo.Claude))
    foreach ($fragment in @('"permissions":{"allow":["Bash(ls:*)"],"deny":[]}', '"env":{"Name":"upper","name":"lower"}', '"number":1.50')) {
      Assert-True ($text.Contains($fragment)) "user content lost: $fragment"
    }
  }

  Test-Case 'Enable is idempotent and repairs a stale or duplicated handler in place' {
    $repo = New-ActivationRepo 'again'
    [void] (Invoke-Installer $repo.Root 'Enable' 'both')
    $files = @($repo.Claude, $repo.Codex, $repo.Exclude, (Join-Path $repo.Installed 'config.local.json'))
    $before = @($files | ForEach-Object { Get-Bytes $_ })
    [void] (Invoke-Installer $repo.Root 'Enable' 'both')
    for ($i = 0; $i -lt $files.Count; $i++) { Assert-Equal $before[$i] (Get-Bytes $files[$i]) "unchanged: $($files[$i])" }

    # A handler left by a moved repository, twice in one event.
    $stale = '{ "type": "command", "command": "powershell.exe -File \"C:\\old\\.git\\aisy\\observability\\Observe.ps1\" -Runtime codex" }'
    Write-Text $repo.Codex "{ `"hooks`": { `"Stop`": [ { `"hooks`": [ $stale ] }, { `"hooks`": [ $stale, { `"type`": `"command`", `"command`": `"echo mine`" } ] } ] } }"
    [void] (Invoke-Installer $repo.Root 'Enable' 'codex')
    $codex = Read-JsonFile $repo.Codex
    $ours = @(Get-ToolkitHandlers $codex 'Stop')
    Assert-Equal 1 $ours.Count 'one handler'
    Assert-True (-not $ours[0]['command'].Contains('C:\old')) 'stale path replaced'
    Assert-Equal 2 @($codex['hooks']['Stop']).Count 'groups'
    Assert-Equal 'echo mine' $codex['hooks']['Stop'][1]['hooks'][0]['command'] 'user handler in the shared group'
  }

  Test-Case 'Disable removes only the toolkit hooks and Remove also deletes script and config, keeping logs' {
    $repo = New-ActivationRepo 'cycle'
    [void] (Invoke-Installer $repo.Root 'Enable' 'both')
    $log = Join-Path $repo.Installed 'logs\kept.jsonl'
    Write-Text $log "{}`n"
    $codexEnabled = Get-Bytes $repo.Codex

    [void] (Invoke-Installer $repo.Root 'Disable' 'claude')
    Assert-Equal (Get-CompactJson $claudeUserHooks) (Get-CompactJson ([IO.File]::ReadAllText($repo.Claude))) 'claude file back to the user content'
    Assert-Equal $codexEnabled (Get-Bytes $repo.Codex) 'the other runtime is untouched'

    [void] (Invoke-Installer $repo.Root 'Disable' 'both')
    Assert-Equal (Get-CompactJson $codexUserHooks) (Get-CompactJson ([IO.File]::ReadAllText($repo.Codex))) 'codex file back to the user content'
    Assert-True (Test-Path -LiteralPath (Join-Path $repo.Installed 'Observe.ps1')) 'Disable keeps the script'
    Assert-True (Test-Path -LiteralPath (Join-Path $repo.Installed 'config.local.json')) 'Disable keeps the config'
    $before = @((Get-Bytes $repo.Claude), (Get-Bytes $repo.Codex))
    [void] (Invoke-Installer $repo.Root 'Disable' 'both')
    Assert-Equal $before[0] (Get-Bytes $repo.Claude) 'second Disable does not rewrite'
    Assert-Equal $before[1] (Get-Bytes $repo.Codex) 'second Disable does not rewrite'

    [void] (Invoke-Installer $repo.Root 'Enable' 'both')
    [void] (Invoke-Installer $repo.Root 'Remove' 'both')
    Assert-Equal (Get-CompactJson $claudeUserHooks) (Get-CompactJson ([IO.File]::ReadAllText($repo.Claude))) 'claude user content'
    Assert-Equal (Get-CompactJson $codexUserHooks) (Get-CompactJson ([IO.File]::ReadAllText($repo.Codex))) 'codex user content'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $repo.Installed 'Observe.ps1'))) 'Remove deletes the script'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $repo.Installed 'config.local.json'))) 'Remove deletes the config'
    Assert-True (Test-Path -LiteralPath $log) 'Remove keeps the logs'
    [void] (Invoke-Installer $repo.Root 'Remove' 'both')
  }

  Test-Case 'a hooks file tracked by Git is rejected and left untouched' {
    $repo = New-ActivationRepo 'tracked'
    [void] (Invoke-TestGit $repo.Root @('add', '-f', '--', '.claude/settings.local.json'))
    $claude = Get-Bytes $repo.Claude
    $codex = Get-Bytes $repo.Codex
    $exclude = Get-Bytes $repo.Exclude
    $output = Invoke-Installer $repo.Root 'Enable' 'claude' 1
    Assert-True ($output.Contains('tracked by Git')) "reason is reported: $output"
    Assert-Equal $claude (Get-Bytes $repo.Claude) 'tracked file'
    Assert-Equal $exclude (Get-Bytes $repo.Exclude) 'exclude file'
    Assert-True (-not (Test-Path -LiteralPath $repo.Installed)) 'nothing installed'

    [void] (Invoke-Installer $repo.Root 'Enable' 'both' 1)
    Assert-Equal $claude (Get-Bytes $repo.Claude) 'tracked file'
    Assert-True ($codex -cne (Get-Bytes $repo.Codex)) 'the untracked runtime is still enabled'
  }

  Test-Case 'a hooks file that cannot be parsed is left untouched' {
    $repo = New-ActivationRepo 'invalid'
    Write-Text $repo.Claude "{ // comment`n `"hooks`": {} }"
    $claude = Get-Bytes $repo.Claude
    [void] (Invoke-Installer $repo.Root 'Enable' 'claude' 1)
    Assert-Equal $claude (Get-Bytes $repo.Claude) 'invalid file'
    Assert-True (-not (Test-Path -LiteralPath $repo.Installed)) 'nothing installed'
  }

  Test-Case 'a failed Enable restores every file it changed' {
    $repo = New-ActivationRepo 'restore'
    # The Git hook is the last step, after the hooks are written. Block it for both routes: a locked config
    # (Git 2.54 or later) and a file where the hooks folder goes (older Git).
    Write-Text (Join-Path $repo.Root '.git\config.lock') ''
    $hooksFolder = Join-Path $repo.Root '.git\hooks'
    if (Test-Path -LiteralPath $hooksFolder) { Remove-Item -LiteralPath $hooksFolder -Recurse -Force }
    Write-Text $hooksFolder 'occupied'
    $files = @($repo.Claude, $repo.Codex, $repo.Exclude, (Join-Path $repo.Root '.git\config'), $hooksFolder)
    $before = @($files | ForEach-Object { Get-Bytes $_ })
    $output = Invoke-Installer $repo.Root 'Enable' 'both' 1
    Assert-True ((Join-Output $output).Contains('restored')) "restore is reported: $output"
    for ($i = 0; $i -lt $files.Count; $i++) { Assert-Equal $before[$i] (Get-Bytes $files[$i]) "restored: $($files[$i])" }
    foreach ($name in @('Observe.ps1', 'Set-Observability.ps1', 'post-checkout', 'config.local.json')) {
      Assert-True (-not (Test-Path -LiteralPath (Join-Path $repo.Installed $name))) "$name not installed"
    }
    Assert-True (-not (Test-Path -LiteralPath (Join-Path (Get-WorktreeState $repo.Root) 'checked'))) 'checked mark removed'
  }

  Test-Case 'a .gitignore that un-ignores a hooks file only skips that runtime' {
    $repo = New-ActivationRepo 'unignored'
    Write-Text (Join-Path $repo.Root '.gitignore') "!/.codex/hooks.json`n"
    $codex = Get-Bytes $repo.Codex
    $output = Invoke-Installer $repo.Root 'Enable' 'both' 1
    Assert-True ((Join-Output $output).Contains('codex: skipped')) "skip is reported: $output"
    Assert-Equal $codex (Get-Bytes $repo.Codex) 'the visible file is untouched'
    Assert-Equal $claudeEvents.Count (Get-HandlerCount $repo.Root 'claude') 'the other runtime is enabled'
    $config = Read-JsonFile (Join-Path $repo.Installed 'config.local.json')
    Assert-Equal 'claude' (@($config['runtimes']) -join ',') 'a skipped runtime is not recorded'
  }

  Test-Case 'the registered hook command lines record events from a path with spaces and non-ASCII characters' {
    $path = New-GitRepo ('real command ' + [char] 0x00F1)
    [void] (Invoke-Installer $path 'Enable' 'both')
    Write-Text (Join-Path $path '.claude\skills\local-skill\SKILL.md') 'synthetic'
    $subdirectory = Join-Path $path 'sub'
    [void] [IO.Directory]::CreateDirectory($subdirectory)
    $logs = Join-Path $path '.git\aisy\observability\logs'

    $claude = @(Get-ToolkitHandlers (Read-JsonFile (Join-Path $path '.claude\settings.local.json')) 'UserPromptExpansion')[0]
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $claude['command']
    # Claude Code expands the variable and passes each argument as is.
    $info.Arguments = @($claude['args'] | ForEach-Object { '"' + $_.Replace('${CLAUDE_PROJECT_DIR}', $path) + '"' }) -join ' '
    $info.WorkingDirectory = $subdirectory
    $info.CreateNoWindow = $true
    $hook = Start-Hook $info
    Send-Payload $hook @{ hook_event_name = 'UserPromptExpansion'; session_id = 's-real'
      expansion_type = 'slash_command'; command_name = 'local-skill' }
    Wait-Observer $hook

    $codex = @(Get-ToolkitHandlers (Read-JsonFile (Join-Path $path '.codex\hooks.json')) 'UserPromptSubmit')[0]
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $env:ComSpec
    $info.Arguments = "/C `"$($codex['command'])`""
    $info.WorkingDirectory = $subdirectory
    $info.CreateNoWindow = $true
    $hook = Start-Hook $info
    Send-Payload $hook @{ hook_event_name = 'UserPromptSubmit'; session_id = 's-real'; turn_id = 't-1' }
    Wait-Observer $hook

    $records = @(Get-ChildItem -LiteralPath $logs -File | ForEach-Object { Read-Records $_.FullName })
    Assert-Equal 'claude,codex' (@($records | ForEach-Object { $_.runtime } | Sort-Object) -join ',') 'one record per runtime'
    Assert-Equal 'local-skill' @($records | Where-Object { $_.runtime -eq 'claude' })[0].skill 'skill found through -Project'
  }

  Test-Case 'Enable and Remove cover every worktree; the shared script stays while a hooks file runs it' {
    $main = New-CommittedRepo 'main'
    $linked = New-LinkedWorktree $main 'linked'
    $output = Invoke-Installer $linked 'Enable' 'claude'
    Assert-True ((Join-Output $output).Contains('claude: enabled in 2 worktrees')) "both are reported: $output"
    foreach ($tree in @($main, $linked)) { Assert-Equal $claudeEvents.Count (Get-HandlerCount $tree 'claude') "hooks in $tree" }
    $script = Join-Path $main '.git\aisy\observability\Observe.ps1'
    Assert-True (Test-Path -LiteralPath $script) 'installed under the common Git directory'

    # A file that cannot be edited keeps running the script, so the script must stay and capture must be off.
    $settings = Join-Path $linked '.claude\settings.local.json'
    $enabledSettings = [IO.File]::ReadAllText($settings)
    Write-Text $settings "// user comment`n$enabledSettings"
    [void] (Invoke-Installer $main 'Remove' 'claude' 1)
    Assert-Equal 0 (Get-HandlerCount $main 'claude') 'hooks removed where possible'
    Assert-True (Test-Path -LiteralPath $script) 'still referenced by the linked worktree'
    Assert-True (-not (Test-Records (Get-SessionRepo $main $linked) 'claude')) 'the remaining hook records nothing'

    Write-Text $settings $enabledSettings
    [void] (Invoke-Installer $main 'Remove' 'claude')
    Assert-Equal 0 (Get-HandlerCount $linked 'claude') 'linked hooks removed from the main checkout'
    Assert-True (-not (Test-Path -LiteralPath $script)) 'deleted once unused'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path (Get-WorktreeState $linked) 'checked'))) 'worktree state removed'
    $later = New-LinkedWorktree $main 'after-remove'
    Assert-Equal 0 (Get-HandlerCount $later 'claude') 'a new worktree gets nothing after Remove'
  }

  Test-Case 'a worktree created with git worktree add inherits capture for both runtimes' {
    $main = New-CommittedRepo 'inherit'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $linked = New-LinkedWorktree $main 'inherit-linked'

    Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'claude hooks'
    Assert-Equal $codexEvents.Count (Get-HandlerCount $linked 'codex') 'codex hooks'
    Assert-True (Test-Path -LiteralPath (Join-Path (Get-WorktreeState $linked) 'checked')) 'marked as checked'
    Assert-Equal '' (@(Invoke-TestGit $linked @('status', '--porcelain', '--untracked-files=all')) -join ';') 'git status'
    $session = Get-SessionRepo $main $linked
    Assert-True (Test-Records $session 'claude') 'claude records from the new worktree'
    Assert-True (Test-Records $session 'codex') 'codex records from the new worktree'
  }

  Test-Case 'Disable -Worktree excludes one worktree, Status says so without writing, and Enable clears it' {
    $main = New-CommittedRepo 'exclude'
    $linked = New-LinkedWorktree $main 'exclude-linked'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $hookFiles = @(foreach ($tree in @($main, $linked)) {
        Join-Path $tree '.claude\settings.local.json'
        Join-Path $tree '.codex\hooks.json'
      })
    $before = @($hookFiles | ForEach-Object { Get-Bytes $_ })

    [void] (Invoke-Installer $linked 'Disable' 'claude' -Worktree)
    for ($i = 0; $i -lt $hookFiles.Count; $i++) { Assert-Equal $before[$i] (Get-Bytes $hookFiles[$i]) "unchanged: $($hookFiles[$i])" }
    $mark = Join-Path (Get-WorktreeState $linked) 'off.claude'
    Assert-True (Test-Path -LiteralPath $mark) 'exclusion mark'
    Assert-True (-not (Test-Records (Get-SessionRepo $main $linked) 'claude')) 'excluded runtime and worktree'
    Assert-True (Test-Records (Get-SessionRepo $main $linked) 'codex') 'the other runtime still records there'
    Assert-True (Test-Records (Get-SessionRepo $main $main) 'claude') 'the other worktree still records'

    $snapshot = Get-Snapshot @($main, $linked)
    $excluded = Join-Output (Invoke-Installer $linked 'Status')
    $other = Join-Output (Invoke-Installer $main 'Status')
    Assert-True ($snapshot -ceq (Get-Snapshot @($main, $linked))) 'Status writes nothing'
    Assert-True ($excluded.Contains('Clone: enabled, runtimes: claude, codex')) "clone state: $excluded"
    Assert-True ($excluded.Contains('claude: not capturing here -- excluded with Disable -Worktree')) "exclusion: $excluded"
    Assert-True ($excluded.Contains('codex: capturing in sessions started at ')) "other runtime: $excluded"
    Assert-True ($other.Contains('claude: capturing in sessions started at ')) "other worktree: $other"

    [void] (Invoke-Installer $main 'Enable' 'both')
    Assert-True (-not (Test-Path -LiteralPath $mark)) 'Enable from another worktree clears the mark'
    Assert-True (Test-Records (Get-SessionRepo $main $linked) 'claude') 'records again'
  }

  Test-Case 'a user post-checkout hook is never changed and keeps running' {
    $main = New-CommittedRepo 'foreign'
    $hook = Join-Path $main '.git\hooks\post-checkout'
    Write-Text $hook "#!/bin/sh`necho ran >> `"`$(git rev-parse --git-common-dir)/user-hook-ran`"`n"
    $original = Get-Bytes $hook

    $output = Invoke-Installer $main 'Enable' 'both'
    Assert-Equal $original (Get-Bytes $hook) 'unchanged by Enable'
    $linked = New-LinkedWorktree $main 'foreign-linked'
    Assert-True (Test-Path -LiteralPath (Join-Path $main '.git\user-hook-ran')) 'the user hook still runs'
    if ($gitHasConfigHooks) {
      Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'inherited next to the user hook'
    } else {
      Assert-True ((Join-Output $output).Contains('new worktrees will not inherit capture')) "warning: $output"
      Assert-Equal 0 (Get-HandlerCount $linked 'claude') 'no inheritance without a free hook'
    }
    [void] (Invoke-Installer $main 'Remove' 'both')
    Assert-Equal $original (Get-Bytes $hook) 'unchanged by Remove'
  }

  Test-Case 'a failed Remove restores the hooks files, the config and the Git hook' {
    $main = New-CommittedRepo 'rollback'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $installed = Join-Path $main '.git\aisy\observability'
    # The Git hook is in .git\config or in .git\hooks, depending on the Git version.
    $files = @(@('.git\config', '.git\hooks\post-checkout', '.claude\settings.local.json', '.codex\hooks.json') |
        ForEach-Object { Join-Path $main $_ })
    $files += @(@('Observe.ps1', 'Set-Observability.ps1', 'config.local.json') | ForEach-Object { Join-Path $installed $_ })
    $before = @($files | ForEach-Object { Get-Bytes $_ })

    # An open handle makes the deletion fail after the Git hook and some scripts are already gone.
    $lock = [IO.File]::Open((Join-Path $installed 'post-checkout'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    try { $output = Invoke-Installer $main 'Remove' 'both' 1 } finally { $lock.Dispose() }
    Assert-True ((Join-Output $output).Contains('restored')) "restore is reported: $output"
    for ($i = 0; $i -lt $files.Count; $i++) { Assert-Equal $before[$i] (Get-Bytes $files[$i]) "restored: $($files[$i])" }
    $linked = New-LinkedWorktree $main 'rollback-linked'
    Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'inheritance still works'
  }

  Test-Case 'Disable -Worktree replaces an older installed writer, which then stops recording there' {
    $main = New-CommittedRepo 'older'
    $linked = New-LinkedWorktree $main 'older-linked'
    [void] (Invoke-Installer $main 'Enable' 'claude')
    $installed = Join-Path $main '.git\aisy\observability'
    $script = Join-Path $installed 'Observe.ps1'
    # An older installation: a writer that knows neither marks nor "runtimes", and a config without them.
    Write-Text $script (@('$logs = Join-Path $PSScriptRoot ''logs''',
        '[IO.File]::AppendAllText((Join-Path $logs ''old.current.jsonl''), [Console]::In.ReadToEnd() + "`n")') -join "`n")
    Write-Text (Join-Path $installed 'config.local.json') '{"enabled": true}'
    $session = Get-SessionRepo $main $linked
    Assert-True (Test-Records $session 'claude') 'control: the older writer records'
    $status = Join-Output (Invoke-Installer $linked 'Status')
    Assert-True ($status.Contains('claude: the installed writer is outdated: run Enable')) "status: $status"

    [void] (Invoke-Installer $linked 'Disable' 'claude' -Worktree)
    Assert-Equal (Get-Bytes $source) (Get-Bytes $script) 'writer replaced'
    Assert-True (-not (Test-Records $session 'claude')) 'excluded worktree records nothing'
    Assert-True (Test-Records (Get-SessionRepo $main $main) 'claude') 'the rest of the clone still records'
  }

  Test-Case 'a user post-checkout.exe is not shadowed by a hook file' {
    $repo = New-ActivationRepo 'exe-hook'
    $exe = Join-Path $repo.Root '.git\hooks\post-checkout.exe'
    Write-Text $exe 'placeholder'
    $output = Invoke-Installer $repo.Root 'Enable' 'claude'
    # Git for Windows stops running the .exe as soon as a file without extension exists.
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $repo.Root '.git\hooks\post-checkout'))) 'no hook file written'
    Assert-Equal 'placeholder' ([IO.File]::ReadAllText($exe)) 'the user hook is untouched'
    if (-not $gitHasConfigHooks) {
      Assert-True ((Join-Output $output).Contains('new worktrees will not inherit capture')) "warning: $output"
      $status = Join-Output (Invoke-Installer $repo.Root 'Status')
      Assert-True ($status.Contains('Inheritance by new worktrees: not installed')) "status: $status"
    }
  }

  Test-Case 'an installation without "runtimes" keeps Codex when Claude Code is turned on or off' {
    $path = New-GitRepo 'old-config'
    [void] (Invoke-Installer $path 'Enable' 'codex')
    $configPath = Join-Path $path '.git\aisy\observability\config.local.json'
    $steps = @(
      @{ Old = $true; Action = 'Disable'; Expected = 'codex' }
      @{ Old = $true; Action = 'Enable'; Expected = 'codex,claude' }
      @{ Old = $false; Action = 'Disable'; Expected = 'codex' }
    )
    foreach ($step in $steps) {
      if ($step.Old) { Write-Text $configPath '{"enabled": true}' }
      [void] (Invoke-Installer $path $step.Action 'claude')
      $runtimes = @((Read-JsonFile $configPath)['runtimes']) -join ','
      Assert-Equal $step.Expected $runtimes "runtimes after $($step.Action) claude"
    }
  }

  Test-Case 'with capture paused, new worktrees are prepared and exclusions hold when it resumes' {
    $main = New-CommittedRepo 'paused'
    [void] (Invoke-Installer $main 'Enable' 'both')
    Set-CaptureEnabled $main $false
    $linked = New-LinkedWorktree $main 'paused-linked'
    $session = Get-SessionRepo $main $linked
    Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'claude hooks'
    Assert-Equal $codexEvents.Count (Get-HandlerCount $linked 'codex') 'codex hooks'
    Assert-True (Test-Path -LiteralPath (Join-Path (Get-WorktreeState $linked) 'checked')) 'marked as checked'
    Assert-True (-not (Test-Records $session 'claude')) 'nothing is recorded while paused'
    Set-CaptureEnabled $main $true
    Assert-True (Test-Records $session 'claude') 'records after resuming, without Repair'

    Set-CaptureEnabled $main $false
    [void] (Invoke-Installer $linked 'Disable' 'claude' -Worktree)
    Assert-True (Test-Path -LiteralPath (Join-Path (Get-WorktreeState $linked) 'off.claude')) 'mark created while paused'
    $status = Join-Output (Invoke-Installer $linked 'Status')
    Assert-True ($status.Contains('claude: paused in the clone; excluded with Disable -Worktree')) "excluded: $status"
    Assert-True ($status.Contains('codex: paused in the clone; will capture here when "enabled" is true')) "resume: $status"
    Set-CaptureEnabled $main $true
    Assert-True (-not (Test-Records $session 'claude')) 'still excluded after resuming'
    Assert-True (Test-Records (Get-SessionRepo $main $main) 'claude') 'another worktree records'
  }

  Test-Case 'a worktree added with --no-checkout is prepared by its first checkout' {
    $main = New-CommittedRepo 'no-checkout'
    [void] (Invoke-TestGit $main @('branch', 'feature'))
    [void] (Invoke-Installer $main 'Enable' 'both')
    $linked = Join-Path $tempRoot 'no-checkout-linked'
    [void] (Invoke-TestGit $main @('worktree', 'add', '-q', '--no-checkout', '--detach', $linked))
    Assert-Equal 0 (Get-HandlerCount $linked 'claude') 'control: Git runs no hook yet'
    [void] (Invoke-TestGit $linked @('checkout', '-q', 'feature'))
    Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'claude hooks'
    Assert-Equal $codexEvents.Count (Get-HandlerCount $linked 'codex') 'codex hooks'
    Assert-True (Test-Records (Get-SessionRepo $main $linked) 'claude') 'records'
  }

  Test-Case 'core.hooksPath and the hooks in it are left intact' {
    $main = New-CommittedRepo 'hooks-path'
    $folder = Join-Path $main '.git\user-hooks'
    Write-Text (Join-Path $folder 'post-checkout') "#!/bin/sh`necho ran >> `"`$(git rev-parse --git-common-dir)/user-hook-ran`"`n"
    $value = $folder.Replace('\', '/')
    [void] (Invoke-TestGit $main @('config', '--local', 'core.hooksPath', $value))
    $snapshot = Get-Snapshot @($folder)

    $output = Invoke-Installer $main 'Enable' 'both'
    $linked = New-LinkedWorktree $main 'hooks-path-linked'
    Assert-True (Test-Path -LiteralPath (Join-Path $main '.git\user-hook-ran')) 'the user hook still runs'
    if ($gitHasConfigHooks) {
      Assert-Equal $claudeEvents.Count (Get-HandlerCount $linked 'claude') 'inherited through the config hook'
    } else {
      Assert-True ((Join-Output $output).Contains('new worktrees will not inherit capture')) "warning: $output"
      Assert-Equal 0 (Get-HandlerCount $linked 'claude') 'no inheritance with core.hooksPath'
    }
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $main '.git\hooks\post-checkout'))) 'no hook file written'
    [void] (Invoke-Installer $main 'Remove' 'both')
    Assert-Equal $value (@(Invoke-TestGit $main @('config', '--local', '--get', 'core.hooksPath')) -join '') 'core.hooksPath'
    Assert-True ($snapshot -ceq (Get-Snapshot @($folder))) 'the hooks folder is unchanged'
  }

  # worktree.useRelativePaths exists from Git 2.48; an older Git ignores it and writes an absolute path.
  if ($gitVersion -ge [version] '2.48') {
    Test-Case 'the exclusion mark is honoured when .git holds a relative path' {
      $main = New-CommittedRepo 'relative'
      [void] (Invoke-TestGit $main @('config', '--local', 'worktree.useRelativePaths', 'true'))
      [void] (Invoke-Installer $main 'Enable' 'both')
      $linked = New-LinkedWorktree $main 'relative-linked'
      $dotGit = [IO.File]::ReadAllText((Join-Path $linked '.git'))
      Assert-True ($dotGit -cmatch '^gitdir: \.\./') "control: relative path expected, got $dotGit"

      [void] (Invoke-Installer $linked 'Disable' 'claude' -Worktree)
      Assert-True (-not (Test-Records (Get-SessionRepo $main $linked) 'claude')) 'excluded'
      Assert-True (Test-Records (Get-SessionRepo $main $linked) 'codex') 'the other runtime records'
    }
  } else {
    Write-Host "SKIP: the exclusion mark with a relative .git path (Git $gitVersion has no worktree.useRelativePaths)"
  }

  Test-Case 'git worktree remove keeps the logs' {
    $main = New-CommittedRepo 'removed'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $linked = New-LinkedWorktree $main 'removed-linked'
    $session = Get-SessionRepo $main $linked
    Assert-True (Test-Records $session 'claude') 'control: recorded from the linked worktree'
    $logs = Get-LogText $session

    # Without --force: the hooks files are excluded, so they do not make the worktree dirty.
    [void] (Invoke-TestGit $main @('worktree', 'remove', $linked))
    Assert-True (-not (Test-Path -LiteralPath $linked)) 'worktree removed'
    Assert-Equal $logs (Get-LogText $session) 'logs kept'
  }

  # --- Local reports and daily history ---

  Test-Case 'Report distinguishes verified, conversational and interrupted calls and filters by UTC and clone' {
    $main = New-CommittedRepo 'first report'
    $empty = New-GitRepo 'empty report'
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $main
    $plan = '20261219-sample'
    $file = Join-Path $main "specs\$plan\plan.md"
    Write-Text (Join-Path $main "specs\$plan\requirements.md") "# $marker"
    $planner = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-plan-feature'
      skill_file = Join-Path $root 'ai-toolkit/skills/plan-feature/SKILL.md' } -ExpectId
    $activity = @{ invocation_id = $planner; event = 'activity'; plan = $plan }
    $document = $activity + @{ artifact = 'plan'; artifact_file = $file }
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' })
    Invoke-Signal $session 'codex' ($document + @{ activity = 'baseline' })
    Write-TestPlan $file $plan
    Invoke-Signal $session 'codex' ($document + @{ activity = 'artifact' })
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'delivery' })
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $planner; outcome = 'completed'; evidence = 'verified' }
    $digest = Join-Path $root 'ai-toolkit/skills/digest/SKILL.md'
    $sha = (Get-FileHash -LiteralPath $digest -Algorithm SHA256).Hash.ToLowerInvariant()
    $start = @{ event = 'start'; skill = 'aisy-digest'; session_id = 's-report'; execution_id = 't-report' }
    $met = Invoke-Signal $session 'codex' ($start + @{ skill_file = $digest }) -ExpectId
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $met; outcome = 'completed'; evidence = 'goal_met' }
    $open = Invoke-Signal $session 'codex' ($start + @{ skill_sha256 = $sha; toolkit_version = 'v9.9.9' }) -ExpectId
    Invoke-Observer $session 'codex' @{ hook_event_name = 'PostModelRequest'; session_id = 's-report'; turn_id = 't-report'
      status = 'completed'; token_usage = @{ total_tokens = 817263548190 } }

    $report = Invoke-Installer $tempRoot 'Report' -Repository "$main|$empty"
    $sections = $report -csplit '(?m)^## Repositorio \d+\r?$'
    Assert-Equal 3 $sections.Count 'preamble and both clones'
    Assert-ReportRate $sections[1] 'Finalizaci\xF3n' '2/2' 1
    Assert-ReportRate $sections[2] 'Finalizaci\xF3n' 'no disponible' 0
    Assert-True ($sections[1].Contains("| $planner | completed | verified |")) 'delivery evidence'
    $versions = @(($sections[1] -csplit '(?m)^### ') -cmatch '^aisy-digest / codex / ')
    Assert-Equal 2 $versions.Count 'unknown copies stay out of fingerprint comparisons'
    $known = @($versions -cmatch "SHA-256 $sha")
    $unknown = @($versions -cnotmatch 'SHA-256')
    Assert-True ($known[0].Contains("| $met | completed | goal_met |")) 'explicit goal evidence under verified bytes'
    Assert-True ($unknown[0].Contains("| $open | unknown | sin datos | sin datos | sin datos |")) 'unproven outcome and duration'
    Assert-ReportRate $unknown[0] 'Finalizaci\xF3n' 'no disponible' 1
    Assert-True ($report.Contains('codex / PostModelRequest / completed / 1')) 'model completion remains separate'
    Assert-True ($report -cnotmatch '817263548190|v9\.9\.9' -and -not $report.Contains($tempRoot)) 'no model usage, claimed release or path'

    $end = Get-LogRecords $session | Where-Object { $_.invocation_id -ceq $met -and $_.event -ceq 'end' }
    $at = $end.observed_at
    $filtered = Invoke-Installer $main 'Report' -From $at -To $at
    Assert-ReportRate $filtered 'Finalizaci\xF3n' '1/1' 0
    Assert-True ($filtered.Contains("| $met | completed |") -and -not $filtered.Contains($open) -and
      -not $filtered.Contains($planner)) 'both boundaries include the exact closure and exclude other calls'
    [void] (Invoke-Installer $main 'Report' -From '2026-03-02' -To '2026-03-01' -ExitCode 1)
  }

  Test-Case 'Report requires each implementation selection and its verified Git delivery before completion' {
    $main = New-CommittedRepo 'deliveries'
    $plan = '20261219-sample'
    [void] (Invoke-TestGit $main @('checkout', '-q', '-b', $plan))
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $main
    $file = Join-Path $main "specs\$plan\plan.md"
    Write-Text (Join-Path $main "specs\$plan\requirements.md") "# $marker"
    Write-TestPlan $file $plan
    $pending = Save-TestRevision $main "chore: $plan plan"
    $start = @{ event = 'start'; skill = 'aisy-implement-feature' }
    $ids = @{ partial = Invoke-Signal $session 'codex' $start -ExpectId }
    $activity = @{ invocation_id = $ids.partial; event = 'activity'; plan = $plan }
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' })
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'task'; task = 'T01'; batch = 1 })
    Write-Text $file ([IO.File]::ReadAllText($file).Replace('[ ]', '[x]') + "`n  - Evidence: verified.")
    $done = Save-TestRevision $main "feature: $plan T01 Update specs"
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'artifact'; task = 'T01'; batch = 1
      artifact = 'plan'; artifact_file = $file; commit = $done })
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $ids.partial; outcome = 'partial'; evidence = 'verified' }

    foreach ($case in 'unselected', 'missing', 'pending', 'subset', 'delivered', 'complete') {
      $id = Invoke-Signal $session 'codex' $start -ExpectId
      $ids[$case] = $id
      $activity = @{ invocation_id = $id; event = 'activity'; plan = $plan }
      if ($case -ne 'unselected') { Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' }) }
      if ($case -in @('subset', 'delivered')) {
        Invoke-Signal $session 'codex' @{ invocation_id = $id; event = 'activity'; activity = 'selection'; plan = '20261219-other' }
      }
      $commit = if ($case -eq 'missing') { 'f' * 40 } elseif ($case -eq 'pending') { $pending } else { $done }
      Invoke-Signal $session 'codex' ($activity + @{ activity = 'delivery'; commit = $commit })
      $outcome = if ($case -eq 'delivered') { 'partial' } else { 'completed' }
      Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $id; outcome = $outcome; evidence = 'verified' }
    }

    $report = Invoke-Installer $main 'Report'
    foreach ($case in 'unselected', 'missing', 'pending', 'subset') {
      Assert-True ($report.Contains("| $($ids[$case]) | unknown | sin datos |")) "unproven delivery: $case"
    }
    Assert-True ($report.Contains('missing_proof / 4')) 'one missing proof per unverified closure'
    Assert-True ($report.Contains("| $($ids.partial) | partial | verified |")) 'verified task before final delivery'
    Assert-True ($report.Contains("| $($ids.delivered) | partial | verified |")) 'one of two selected plans delivered'
    Assert-True ($report.Contains("| $($ids.complete) | completed | verified |")) 'complete unmarked plan in Git'
    Assert-ReportRate $report 'Finalizaci\xF3n' '1/3' 4

    # Older archives could claim completion even though their recorded delivery link failed.
    $history = Join-Path $main '.git\aisy\observability\history.json'
    $archive = Read-JsonFile $history
    $old = $archive.groups.Invocations | Where-Object { $_.invocation_id -ceq $ids.missing }
    Assert-Equal 'unknown' $old.outcome 'unverified closure archived without credit'
    $old.outcome = 'completed'
    $old.evidence = 'verified'
    Write-Text $history ($archive | ConvertTo-Json -Compress -Depth 16)
    Assert-ReportRate (Invoke-Installer $main 'Report') 'Finalizaci\xF3n' '1/3' 4
  }

  Test-Case 'Report checks archived deliveries against each original plan and worktree' {
    $main = New-CommittedRepo 'multi-delivery'
    $tree = New-LinkedWorktree $main 'multi-worker'
    $first = '20261219-first'
    $second = '20261219-second'
    $commits = @{}
    foreach ($plan in $first, $second) {
      $path = if ($plan -eq $first) { $main } else { $tree }
      [void] (Invoke-TestGit $path @('checkout', '-q', '-b', $plan))
      $file = Join-Path $path "specs\$plan\plan.md"
      Write-Text (Join-Path $path "specs\$plan\requirements.md") "# $marker"
      Write-TestPlan $file $plan
      $pending = [IO.File]::ReadAllText($file)
      $done = $pending.Replace('[ ]', '[x]') + "`n  - Evidence: verified."
      Write-Text $file $done
      $commits[$plan] = Save-TestRevision $path "feature: $plan T01 Update specs"
    }
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $main
    $worker = Get-SessionRepo $main $tree
    $ids = @{}
    foreach ($case in 'both', 'first', 'second') {
      $id = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
      $ids[$case] = $id
      $activity = @{ invocation_id = $id; event = 'activity' }
      foreach ($plan in $first, $second) {
        Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection'; plan = $plan })
      }
      if ($case -ne 'second') {
        Invoke-Signal $session 'codex' ($activity + @{ activity = 'delivery'; plan = $first; commit = $commits[$first] })
      }
      if ($case -ne 'first') {
        Invoke-Signal $worker 'codex' ($activity + @{ activity = 'delivery'; plan = $second; commit = $commits[$second] })
      }
      $outcome = if ($case -eq 'both') { 'completed' } else { 'partial' }
      Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $id; outcome = $outcome; evidence = 'verified' }
    }

    $history = Join-Path $main '.git\aisy\observability\history.json'
    $snapshot = Get-Bytes $history
    foreach ($log in Get-LogFiles $session) { [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9)) }
    Invoke-Observer $session 'codex' @{ hook_event_name = 'SessionStart'; session_id = 'expire' }
    Assert-True (-not (Get-LogText $session).Contains('invocation_id')) 'multi-plan segments expired'
    Assert-ReportRate (Invoke-Installer $main 'Report') 'Finalizaci\xF3n' '1/3' 0
    Write-Text $file $pending
    $report = Invoke-Installer $main 'Report'
    Assert-ReportRate $report 'Finalizaci\xF3n' '0/1' 2
    Assert-True ($report.Contains("| $($ids.both) | unknown | sin datos |")) 'second delivery invalidates completion'
    Assert-True ($report.Contains("| $($ids.second) | unknown | sin datos |")) 'only delivered plan is pending'
    Assert-True ($report.Contains("| $($ids.first) | partial | verified |")) 'unrelated partial stays verified'
    Assert-True ($report.Contains('missing_proof / 2')) 'one proof gap per affected closure'

    Write-Text $file $done
    [void] (Invoke-TestGit $main @('worktree', 'remove', $tree))
    Assert-ReportRate (Invoke-Installer $main 'Report') 'Finalizaci\xF3n' '1/3' 0
    $other = New-LinkedWorktree $main 'other-worker'
    [void] (Invoke-TestGit $other @('checkout', '-q', $second))
    Write-Text (Join-Path $other "specs\$second\plan.md") $pending
    Assert-ReportRate (Invoke-Installer $main 'Report') 'Finalizaci\xF3n' '1/3' 0
    Assert-Equal $snapshot (Get-Bytes $history) 'replacing the worker leaves the archive intact'
  }

  Test-Case 'Report requires new verified work for partial implementation, including archived closures' {
    $main = New-CommittedRepo 'partials'
    $tree = New-LinkedWorktree $main 'partials-linked'
    $plan = '20261219-sample'
    [void] (Invoke-TestGit $tree @('checkout', '-q', '-b', $plan))
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $tree
    $file = Join-Path $tree "specs\$plan\plan.md"
    Write-Text (Join-Path $tree "specs\$plan\requirements.md") "# $marker"
    Write-TestPlan $file $plan
    $pending = [IO.File]::ReadAllText($file)
    [void] (Save-TestRevision $tree "chore: $plan plan")
    $done = $pending.Replace('[ ]', '[x]') + "`n  - Evidence: verified."
    Write-Text $file $done
    $savedDate = $env:GIT_COMMITTER_DATE
    try {
      $env:GIT_COMMITTER_DATE = [DateTime]::UtcNow.AddMinutes(-2).ToString('o')
      $prior = Save-TestRevision $tree "feature: $plan T01 Update specs"
    } finally { $env:GIT_COMMITTER_DATE = $savedDate }

    $ids = @{}
    $missing = 'empty', 'rejected', 'dispatch', 'replayed', 'blocked'
    foreach ($case in ($missing + 'verified')) {
      $id = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
      $ids[$case] = $id
      $activity = @{ invocation_id = $id; event = 'activity'; plan = $plan }
      if ($case -ne 'empty') {
        Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' })
        $task = $activity + @{ task = 'T01'; batch = 1 }
        if ($case -eq 'verified') {
          Write-TestExecution $tree $plan 1 @{ baseline = $blocked }
          $task.exec = 1
        }
        Invoke-Signal $session 'codex' ($task + @{ activity = 'task' })
      }
      if ($case -notin @('empty', 'dispatch')) {
        $commit = $prior
        if ($case -eq 'rejected') { $commit = 'f' * 40 }
        if ($case -eq 'blocked') {
          Write-Text $file ($pending.Replace('[ ]', '[blocked]') + "`n  - Reason: pending decision.")
          $blocked = $commit = Save-TestRevision $tree "fix: $plan T01 Update specs"
        }
        if ($case -eq 'verified') {
          Write-Text $file $done
          $commit = Save-TestRevision $tree "fix: $plan T01 Update specs"
          Write-TestExecution $tree $plan 1 @{ outcome = 'completed'; commit = $commit }
        }
        Invoke-Signal $session 'codex' ($task + @{ activity = 'artifact'; artifact = 'plan'
          artifact_file = $file; commit = $commit })
      }
      Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $id; outcome = 'partial'; evidence = 'verified' }
      if ($case -eq 'blocked') {
        Assert-ReportRate (Invoke-Installer $main 'Report') 'Finalizaci\xF3n' 'no disponible' $missing.Count
      }
    }

    $history = Join-Path $main '.git\aisy\observability\history.json'
    $archive = Read-JsonFile $history
    foreach ($case in $missing) {
      $old = $archive.groups.Invocations | Where-Object { $_.invocation_id -ceq $ids[$case] }
      Assert-Equal 'unknown' $old.outcome "unverified partial archived without credit: $case"
      if ($case -eq 'rejected') {
        $artifact = $old.activities | Where-Object { $_.activity -eq 'artifact' }
        Assert-Equal $false $artifact.linked 'rejected Git result'
      }
      # Recreate an older reader that trusted partial even without a verified result.
      $old.outcome = 'partial'
      $old.evidence = 'verified'
      [void] $old.Remove('missing_proof')
    }
    Write-Text $history ($archive | ConvertTo-Json -Compress -Depth 16)
    foreach ($stage in 'live', 'retired') {
      if ($stage -eq 'retired') {
        foreach ($segment in Get-LogFiles $session) { [IO.File]::Delete($segment.FullName) }
        [void] (Invoke-TestGit $main @('worktree', 'remove', $tree))
      }
      $report = Invoke-Installer $main 'Report'
      Assert-ReportRate $report 'Finalizaci\xF3n' '0/1' $missing.Count
      Assert-True ($report.Contains("missing_proof / $($missing.Count)")) "$stage one issue per closure"
      foreach ($case in $missing) {
        Assert-True ($report.Contains("| $($ids[$case]) | unknown | sin datos |")) "$stage unverified partial: $case"
      }
      Assert-True ($report.Contains("| $($ids.verified) | partial | verified |")) "$stage completed task with v1 execution"
    }
  }

  Test-Case 'Report keeps native token meanings, observed zeroes and missing counters separate across runtimes' {
    $main = New-CommittedRepo 'metrics'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $session = Get-SessionRepo $main $main
    $start = @{ event = 'start'; skill = 'aisy-digest'; session_id = 's-shared'; execution_id = 't-1'
      skill_file = Join-Path $root 'ai-toolkit/skills/digest/SKILL.md' }
    $claude = Invoke-Signal $session 'claude' $start -ExpectId
    Invoke-Signal $session 'claude' @{ event = 'activity'; invocation_id = $claude; activity = 'agent'; agent_id = 'a-1' }
    Invoke-Observer $session 'claude' @{ hook_event_name = 'PostToolUse'; session_id = 's-shared'; tool_name = 'Agent'
      duration_ms = 0; tool_response = @{ agentId = 'a-1'; usage = @{ input_tokens = 23; output_tokens = 0 } } }
    Invoke-Signal $session 'claude' @{ event = 'end'; invocation_id = $claude; outcome = 'completed'; evidence = 'goal_met' }
    $codex = Invoke-Signal $session 'codex' $start -ExpectId
    Invoke-Observer $session 'codex' @{ hook_event_name = 'PostModelRequest'; session_id = 's-shared'; turn_id = 't-1'
      status = 'completed'; token_usage = @{ input_tokens = 713257648190; output_tokens = 5 } }
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $codex; outcome = 'blocked'; evidence = 'intervention' }
    Invoke-Observer $session 'claude' @{ hook_event_name = 'PostToolUse'; session_id = 'old'; tool_name = 'Skill'
      tool_input = @{ skill = 'aisy-digest' }; tool_response = @{ success = $true } }
    $future = Get-LogRecords $session | Where-Object { $_.invocation_id -ceq $codex -and $_.event -ceq 'start' }
    $future.schema_version = 9999
    $future.invocation_id = [guid]::NewGuid().ToString('N')
    Write-Text (Join-Path $session.Logs "$(New-WriterKey).current.jsonl") ($future | ConvertTo-Json -Compress)
    $report = Invoke-Installer $main 'Report'
    Assert-ReportRate $report 'Finalizaci\xF3n' '1/2' 0
    $groups = $report -csplit '(?m)^### '
    $agent = @($groups -cmatch '^aisy-digest / claude / SHA-256 ')
    $model = @($groups -cmatch '^aisy-digest / codex / SHA-256 ')
    Assert-ReportRate $agent[0] 'Finalizaci\xF3n' '1/1' 0
    Assert-ReportRate $model[0] 'Finalizaci\xF3n' '0/1' 0
    Assert-True ($agent[0].Contains("| $claude | Agent | 0 | 23 | 0 | sin datos | sin datos |")) 'zero duration, native counts and absent caches'
    Assert-True ($model[0].Contains("| $codex | blocked | intervention |")) 'successful request before a functional block'
    Assert-True ($report -cnotmatch '713257648190' -and -not $model[0].Contains('input_tokens')) 'no cross-runtime usage'
    Assert-True ($report.Contains('claude / PostToolUse / completed / aisy-digest / 1')) 'v1 skill hook is evidence only of its own call'
    Assert-True ($report.Contains('invalid_event / 1') -and -not $report.Contains($future.invocation_id)) 'unsupported schema excluded'
  }

  Test-Case 'Report resolves hook owners across archived calls, partial segment loss and UTC filters' {
    $main = New-CommittedRepo 'hook owners'
    [void] (Invoke-Installer $main 'Enable' 'both')
    $session = Get-SessionRepo $main $main
    $history = Join-Path (Split-Path -Parent $session.Script) 'history.json'
    $start = @{ event = 'start'; skill = 'aisy-digest'; session_id = 's-shared' }
    $end = @{ event = 'end'; outcome = 'completed'; evidence = 'goal_met' }
    $agent = @{ hook_event_name = 'PostToolUse'; tool_name = 'Agent'; session_id = 's-shared' }
    $claims = @(@{ activity = 'agent'; agent_id = 'a-shared' }, @{ activity = 'tool'; tool_call_id = 't-shared' })
    $first = Invoke-Signal $session 'claude' $start -ExpectId
    $activity = @{ event = 'activity'; invocation_id = $first }
    foreach ($claim in $claims) { Invoke-Signal $session 'claude' ($activity + $claim) }
    Invoke-Signal $session 'claude' ($activity + @{ activity = 'tool'; tool_call_id = 't-cross' })
    Invoke-Signal $session 'claude' ($activity + @{ activity = 'agent'; agent_id = 'a-unique' })
    Invoke-Observer $session 'claude' ($agent + @{ duration_ms = 9; tool_response = @{ agentId = 'a-shared'
      usage = @{ input_tokens = 23; output_tokens = 19 } } })
    Invoke-Observer $session 'claude' @{ hook_event_name = 'PostToolUseFailure'; tool_name = 'Read'
      session_id = 's-shared'; tool_use_id = 't-shared'; duration_ms = 11 }
    # The same result can point to incompatible calls through two different ID fields.
    Invoke-Observer $session 'claude' ($agent + @{ duration_ms = 13; tool_use_id = 't-cross'; agent_id = 'a-cross' })
    foreach ($n in 0, 17) {
      Invoke-Observer $session 'claude' ($agent + @{ duration_ms = $n; tool_response = @{ agentId = 'a-unique'
        usage = @{ input_tokens = 41; output_tokens = $n; cache_read_input_tokens = 0 } } })
    }
    Invoke-Signal $session 'claude' ($end + @{ invocation_id = $first })
    $second = Invoke-Signal $session 'claude' $start -ExpectId
    $activity = @{ event = 'activity'; invocation_id = $second }
    foreach ($claim in $claims) { Invoke-Signal $session 'claude' ($activity + $claim) }
    Invoke-Signal $session 'claude' ($activity + @{ activity = 'agent'; agent_id = 'a-cross' })
    Invoke-Signal $session 'claude' ($activity + @{ activity = 'tool'; session_id = 's-other'; tool_call_id = 't-shared' })
    Invoke-Observer $session 'claude' @{ hook_event_name = 'PostToolUse'; session_id = 's-other'
      tool_name = 'Read'; tool_use_id = 't-shared'; duration_ms = 31 }
    Invoke-Signal $session 'claude' ($end + @{ invocation_id = $second })
    $other = Invoke-Signal $session 'codex' $start -ExpectId
    Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $other; activity = 'agent'; agent_id = 'a-unique' }
    Invoke-Signal $session 'codex' ($end + @{ invocation_id = $other })

    $events = Get-LogRecords $session
    $firstClose = ($events | Where-Object { $_.invocation_id -ceq $first -and $_.event -eq 'end' }).observed_at
    $secondClose = ($events | Where-Object { $_.invocation_id -ceq $second -and $_.event -eq 'end' }).observed_at
    $at = ($events | Where-Object { $_.duration_ms -eq 9 }).observed_at
    $original = Get-Bytes $history
    foreach ($stage in 'all', 'one lost', 'all lost', 'repeat', 'legacy') {
      if ($stage -eq 'legacy') {
        # Old v1 snapshots could contain the same hook under both owners. With no
        # surviving source the reader must still recognize one unassigned event.
        $stored = Read-JsonFile $history
        Assert-Equal 3 $stored.ambiguous_hooks.Count 'only disputed events outside invocation groups'
        foreach ($group in $stored.groups) {
          foreach ($call in $group.Invocations) {
            if ($call.invocation_id -in @($first,$second)) { $call.hooks += $stored.ambiguous_hooks }
          }
        }
        [void] $stored.Remove('ambiguous_hooks')
        Write-Text $history ($stored | ConvertTo-Json -Compress -Depth 16)
        $original = Get-Bytes $history
      }
      if ($stage -in @('one lost','all lost')) {
        foreach ($log in Get-LogFiles $session) {
          if ($stage -eq 'all lost' -or [IO.File]::ReadAllText($log.FullName).Contains($first)) {
            [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
          }
        }
        Invoke-Observer $session 'claude' @{ hook_event_name = 'SessionStart'; session_id = 's-purge' }
        $text = Get-LogText $session
        Assert-True (-not $text.Contains($first)) 'first invocation segment expired'
        Assert-Equal ($stage -eq 'one lost') $text.Contains($second) 'second segment'
        Assert-Equal ($stage -eq 'one lost') $text.Contains('PostToolUse') 'native segment'
      }
      $report = Invoke-Installer $main 'Report'
      Assert-Equal '3' ([regex]::Match($report, 'ambiguous_call / (\d+)').Groups[1].Value) "$stage conflicts"
      Assert-True ($report.Contains('claude / PostToolUse / completed / 2') -and
        $report.Contains('claude / PostToolUseFailure / failed / 1')) "$stage one entry per unassigned event"
      Assert-True ($report -cnotmatch '\| (Agent|PostToolUseFailure) \| (9|11|13) \|') "$stage no ambiguous metrics"
      foreach ($n in 0, 17) {
        $row = "| $first | Agent | $n | 41 | $n | sin datos | 0 |"
        Assert-Equal 1 ([regex]::Matches($report, [regex]::Escape($row)).Count) "$stage distinct results of one agent"
      }
      Assert-True ($report.Contains("| $second | PostToolUse | 31 |")) "$stage a separate session can reuse a tool ID"
      Assert-Equal $original (Get-Bytes $history) "$stage immutable archive"
      if ($stage -ne 'one lost') { continue }
      foreach ($close in $firstClose, $secondClose) {
        $filtered = Invoke-Installer $main 'Report' -From $close -To $close
        Assert-ReportRate $filtered 'Finalizaci\xF3n' '1/1' 0
        Assert-True ($filtered.Contains('ambiguous_call / 3') -and $filtered.Contains('Hooks sin atribuir en el periodo (0)') -and
          $filtered -cnotmatch '\| (Agent|PostToolUseFailure) \| (9|11|13) \|') 'a single visible claimant does not resolve a conflict'
      }
      $filtered = Invoke-Installer $main 'Report' -From $at -To $at
      Assert-True ($filtered.Contains('Hooks sin atribuir en el periodo (1)') -and
        $filtered.Contains('claude / PostToolUse / completed / 1')) 'the hook counts once at its own UTC instant'
    }
    # A lingering hook must not attach to a reused ID across ClearHistory.
    Invoke-Observer $session 'claude' ($agent + @{ duration_ms = 9; agent_id = 'a-shared' })
    [void] (Invoke-Installer $main 'ClearHistory')
    $fresh = Invoke-Signal $session 'claude' $start -ExpectId
    Invoke-Signal $session 'claude' @{ event = 'activity'; invocation_id = $fresh; activity = 'agent'; agent_id = 'a-shared' }
    Invoke-Signal $session 'claude' ($end + @{ invocation_id = $fresh })
    $cleared = Invoke-Installer $main 'Report'
    Assert-True ($cleared.Contains("| $fresh | completed |") -and $cleared -cnotmatch 'ambiguous_call|PostToolUse|Agent|input_tokens') 'cleared hooks stay out'
  }

  Test-Case 'Report preserves conflicting task and verdict owners after partial segment expiry and consolidation' {
    $sample = New-ReviewedReport 'work owners'
    $session = $sample.Session
    $original = (Read-JsonFile $sample.History).groups
    $attempt = @($original.Executions | Where-Object { $_ })[0]
    $batch = @($original.Batches | Where-Object { $_ })[0]
    Assert-Equal $sample.Id $attempt.invocation_id 'first task claimant'
    Assert-Equal $sample.Id $batch.invocation_id 'first verdict claimant'
    $second = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature'
      skill_file = Join-Path $root 'ai-toolkit/skills/implement-feature/SKILL.md' } -ExpectId
    $activity = @{ invocation_id = $second; event = 'activity'; plan = $sample.Plan }
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'task'; task = 'T01'; exec = 1; commit = $attempt.commit })
    Invoke-Signal $session 'codex' ($activity + @{ activity = 'review'; batch = 1; cycle = 1; round = 1
      commit = $batch.rounds[0].commit })

    foreach ($stage in 'both claimants', 'one segment lost', 'reconsolidated', 'reread', 'retired') {
      if ($stage -eq 'one segment lost') {
        foreach ($log in Get-LogFiles $session) {
          if ((Read-Records $log.FullName)[0].invocation_id -ceq $sample.Id) {
            [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
          }
        }
        Invoke-Observer $session 'codex' @{ hook_event_name = 'SessionStart'; session_id = 's-work-owners' }
        $live = @(Get-LogRecords $session)
        Assert-True ($sample.Id -cnotin $live.invocation_id) 'first claimant segment expired'
        Assert-Equal 2 @($live | Where-Object { $_.invocation_id -ceq $second -and $_.activity -in @('task','review') }).Count 'second claims survive'
      } elseif ($stage -eq 'reconsolidated') {
        Invoke-Signal $session 'codex' ($activity + @{ activity = 'selection' })
      } elseif ($stage -eq 'retired') {
        [void] (Invoke-TestGit $sample.Main @('worktree', 'remove', $session.Root))
      }

      $archive = Get-Bytes $sample.History
      $report = Invoke-Installer $sample.Main 'Report'
      $stored = (Read-JsonFile $sample.History).groups
      $savedAttempts = @($stored.Executions | Where-Object { $_ })
      $savedBatches = @($stored.Batches | Where-Object { $_ })
      Assert-Equal 1 $savedAttempts.Count "$stage one archived execution"
      Assert-Equal 1 $savedBatches.Count "$stage one archived batch"
      Assert-True ($savedAttempts[0].conflict -and -not $savedAttempts[0].invocation_id -and -not $savedAttempts[0].skill) "$stage execution conflict"
      Assert-True ($savedBatches[0].rounds[0].conflict -and -not $savedBatches[0].rounds[0].invocation_id -and
        -not $savedBatches[0].invocation_id -and -not $savedBatches[0].skill) "$stage verdict conflict"
      Assert-Equal $attempt.closed_at $savedAttempts[0].closed_at "$stage original execution expiry"
      Assert-Equal $batch.closed_at $savedBatches[0].closed_at "$stage original verdict expiry"
      Assert-Equal '2' ([regex]::Match($report, '(?m)^- conflict / (\d+)').Groups[1].Value) "$stage conflict coverage"
      Assert-True ($report.Contains('acreditada 0 de 1. Ejecuciones de tarea vinculadas 0 de 1.')) "$stage coverage excludes the disputed links"
      $unassigned = @(($report -csplit '(?m)^### ') -cmatch '^Sin atribuir a una skill')
      Assert-Equal 1 $unassigned.Count "$stage one unattributed group"
      Assert-True ($unassigned[0].Contains("| $($sample.Plan) T01 |") -and
        $unassigned[0].Contains("| $($sample.Plan) L1 | 1 | 1 | PASS | 0 | sin datos | sin datos |")) "$stage work remains unattributed"
      Assert-Equal $archive (Get-Bytes $sample.History) "$stage report preserves archive"
    }
  }

  Test-Case 'Report expires work from its original closure even with fresh files and retained sources' {
    $main = New-CommittedRepo 'retention'
    $plan = '20261219-sample'
    [void] (Invoke-TestGit $main @('checkout', '-q', '-b', $plan))
    Write-TestPlan (Join-Path $main "specs\$plan\plan.md") $plan
    Write-Text (Join-Path $main "specs\$plan\requirements.md") '# Sample'
    $base = Save-TestRevision $main "chore: $plan plan"
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $main
    $directory = Split-Path -Parent $session.Script
    $config = Join-Path $directory 'config.local.json'
    $history = Join-Path $directory 'history.json'
    Write-Text $config '{"enabled":true}'
    # v1 takes its timestamps from the files. Both stops are well away from the default seven-day cutoff.
    $now = [DateTime]::UtcNow
    foreach ($n in 1, 2) {
      Write-TestExecution $main $plan $n @{ baseline = $base }
      Write-TestExecution $main $plan $n @{ outcome = 'stopped'; cause = 'permission_denied' }
      $at = if ($n -eq 1) { $now.AddDays(-8) } else { $now.AddDays(-6) }
      $prefix = Join-Path $main ".aisy\execution\$plan\000$n"
      [IO.File]::SetLastWriteTimeUtc("$prefix-start.json", $at.AddMinutes(-1))
      [IO.File]::SetLastWriteTimeUtc("$prefix-end.json", $at)
    }
    $id = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
    Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $id; activity = 'selection'; plan = $plan }
    Invoke-Signal $session 'codex' @{ event = 'end'; invocation_id = $id; outcome = 'blocked'; evidence = 'intervention' }
    $groups = ([IO.File]::ReadAllText($history) | ConvertFrom-Json).groups
    Assert-Equal '2' ($groups.Executions.exec -join ',') 'only the six-day-old stop retained'
    $day = $at.ToString('yyyy-MM-dd')
    $filtered = Invoke-Installer $main 'Report' -From $day -To $day
    Assert-True ($filtered.Contains(' / 2 | D1 | stopped | permission_denied |')) 'UTC closure day includes attempt 2'
    Assert-True (-not $filtered.Contains($id)) 'the later invocation is outside that day'

    # Make the original invocation log eligible for segment cleanup, independently of its closure.
    foreach ($log in Get-LogFiles $session) { [IO.File]::SetLastWriteTimeUtc($log.FullName, $now.AddDays(-9)) }
    Write-Text $config '{"enabled":true,"retentionDays":1}'
    $report = Invoke-Installer $main 'Report'
    Assert-True (-not $report.Contains("| $plan T01 |")) 'shorter retention excludes old stops before purge'
    Invoke-Observer $session 'codex' @{ hook_event_name = 'SessionStart'; session_id = 's-purge' }
    Assert-True (-not (Get-LogText $session).Contains($id)) 'source invocation segment expired'
    $retained = ([IO.File]::ReadAllText($history) | ConvertFrom-Json).groups
    Assert-Equal 0 @($retained | ForEach-Object { $_.Executions }).Count 'expired bases physically removed'
    $after = Invoke-Installer $main 'Report'
    Assert-True ($after.Contains("| $id | blocked | intervention |")) 'recent invocation survives loss of its source'
    Assert-True (-not $after.Contains("| $plan T01 |") -and [IO.File]::Exists("$prefix-end.json")) 'expired task source cannot replay'
  }

  Test-Case 'Report preserves both series, the three review rounds and the same rates after worktree removal' {
    $sample = New-ReviewedReport 'reviewed' -WithCorrections
    $plan = $sample.Plan
    $id = $sample.Id
    $main = $sample.Main
    $tree = $sample.Session.Root
    # Inspect before the first read. A report that recomputes missing history would otherwise hide a failed close.
    $history = Get-Bytes $sample.History
    $groups = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    $owned = @($groups | Where-Object { $_.skill -ceq 'aisy-implement-feature' -and $_.runtime -ceq 'codex' })
    # The task and the last verdict may close on opposite sides of UTC midnight.
    foreach ($group in $groups) {
      foreach ($row in ($group.Invocations + $group.Batches + $group.Executions)) {
        Assert-Equal $row.closed_at.Substring(0, 10) $group.day 'UTC day of closure'
      }
    }
    Assert-Equal $id ($owned.Invocations.invocation_id -join ',') 'one archived invocation'
    Assert-Equal 'completed' $owned.Invocations.outcome 'both lots approved at the delivered commit'
    Assert-Equal 2 @($owned.Batches).Count 'archived batches belong to the closer'
    Assert-Equal 2 @($groups.Executions.series_id | Sort-Object -Unique).Count 'independent execution series'
    foreach ($field in 'first_pass', 'first_evaluable', 'final_pass', 'final_evaluable') {
      $expected = if ($field -eq 'first_pass') { 1 } else { 2 }
      Assert-Equal $expected ($owned | Measure-Object -Property $field -Sum).Sum "daily $field"
    }
    Assert-Equal 1 ($owned.reasons | Measure-Object -Property verification -Sum).Sum 'verified reason'
    $unattributed = @($groups | Where-Object { -not $_.skill })
    Assert-Equal 1 ($unattributed.reasons | Measure-Object -Property unknown -Sum).Sum 'finding without a source'
    Assert-True (-not $owned.reasons.unknown) 'affected task does not imply authorship'

    $before = Invoke-Installer $main 'Report' -Repository "$main|$tree"
    Assert-Equal 1 ([regex]::Matches($before, '(?m)^## Repositorio ')).Count 'one clone despite two checkouts'
    Assert-ReportRate $before 'Finalizaci\xF3n' '1/1' 0
    Assert-ReportRate $before 'Aprobaci\xF3n inicial' '1/2' 0
    Assert-ReportRate $before 'Aprobaci\xF3n final' '2/2' 0
    foreach ($row in @(
      "$plan L1 | 1 | 1 | PASS | 0 | $id", "$plan L2 | 1 | 1 | CHANGES_REQUESTED | 2 | $id",
      "$plan L2 | 1 | 2 | PASS | 0 | $id", "$plan L2 C1 R1 H1 | T02 | verification | $id | $($sample.Corrections[0])",
      "$plan L2 C1 R1 H2 | T02 | unknown | sin atribuir | $($sample.Corrections[1])",
      'D1 | stopped | review_required | sin datos', "D1 | completed | sin datos | $id"
    )) { Assert-True ($before.Contains("| $row |")) "missing review or execution: $row" }
    Assert-True ($before.Contains("intervention D1 $plan T01 > decision D1 $plan T01 > resume D1 $plan T01 > task $plan T01")) 'wait, decision, resumption and result'
    Assert-True (-not $before.Contains($marker)) 'private finding text'
    $active = "(?m)^- $plan L\d T\d\d / "
    Assert-Equal 2 ([regex]::Matches($before, $active)).Count 'live tasks'
    $dataRows = "^\| ($plan |$id |Finalizaci|Aprobaci)"
    $rows = (($before -split '\r?\n') -cmatch $dataRows) -join "`n"
    [void] (Invoke-TestGit $main @('worktree', 'remove', $tree))
    foreach ($read in 1, 2) {
      $after = Invoke-Installer $main 'Report'
      Assert-True ($after -cnotmatch $active) 'retired plan has no current tasks'
      Assert-Equal $rows ((($after -split '\r?\n') -cmatch $dataRows) -join "`n") "retained data, read $read"
      Assert-Equal $history (Get-Bytes $sample.History) 'reports cannot renew or change the archive'
    }
  }

  Test-Case 'Report shows pending review evidence and dates each verdict once across closure' {
    # Give the verdicts distinct UTC days without waiting for Git's clock to tick.
    $today = [DateTime]::UtcNow
    $first = $today.AddDays(-2).ToString('yyyy-MM-dd') + 'T12:00:00Z'
    $last = $today.AddDays(-1).ToString('yyyy-MM-dd') + 'T12:00:00Z'
    $savedDate = $env:GIT_COMMITTER_DATE
    try {
      $env:GIT_COMMITTER_DATE = $first
      $sample = New-ReviewedReport 'pending' -WithCorrections -PlannerOrigin -BeforeCorrections {
        param($Main, $Plan, $Id, $Planner, $History)
        $pending = Invoke-Installer $Main 'Report' -From $first -To $first
        Assert-True ($pending.Contains("- $Plan L2 / ciclo 1 / pending")) 'live batch remains open'
        Assert-True ($pending.Contains("| $Plan L2 | 1 | 1 | CHANGES_REQUESTED | 2 | $Id |")) 'pending verdict'
        Assert-True ($pending.Contains("| $Plan L2 C1 R1 H1 | T02 | verification | $Planner | sin datos |")) 'known cause'
        Assert-True ($pending.Contains("| $Plan L2 C1 R1 H2 | T02 | unknown | sin atribuir | sin datos |")) 'unknown cause'
        Assert-ReportRate $pending 'Aprobaci\xF3n inicial' '1/2' 0
        Assert-ReportRate $pending 'Aprobaci\xF3n final' '1/1' 1
        Assert-True ($pending.Contains('acreditada 1 de 1.')) 'only the first batch is closed'
        Assert-Equal '1' ((Read-JsonFile $History).groups.Batches.batch -join ',') 'pending work stays out of history'
        $env:GIT_COMMITTER_DATE = $last
      }
    } finally { $env:GIT_COMMITTER_DATE = $savedDate }

    $groups = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    $closed = @($groups | Where-Object { $_.day -eq $last.Substring(0, 10) })
    Assert-Equal '2' ($closed.Batches.batch -join ',') 'second batch archived once on the final day'
    Assert-Equal 1 ($closed.reasons | Measure-Object -Property verification -Sum).Sum 'daily reason uses batch closure'
    $early = Invoke-Installer $sample.Main 'Report' -From $first -To $first
    Assert-ReportRate $early 'Aprobaci\xF3n inicial' '1/2' 0
    Assert-ReportRate $early 'Aprobaci\xF3n final' '1/1' 1
    Assert-True ($early.Contains('H1 | T02 | verification |') -and -not $early.Contains('L2 | 1 | 2 | PASS')) 'first verdict only'
    $late = Invoke-Installer $sample.Main 'Report' -From $last -To $last
    Assert-ReportRate $late 'Aprobaci\xF3n inicial' 'no disponible' 0
    Assert-ReportRate $late 'Aprobaci\xF3n final' '1/1' 0
    Assert-True ($late.Contains('L2 | 1 | 2 | PASS') -and -not $late.Contains('H1 | T02')) 'last verdict only'
    $both = Invoke-Installer $sample.Main 'Report' -From $first -To $last
    Assert-ReportRate $both 'Aprobaci\xF3n inicial' '1/2' 0
    Assert-ReportRate $both 'Aprobaci\xF3n final' '2/2' 0
    Assert-True ($both.Contains('Lotes cerrados 2, rondas 3, hallazgos 2,')) 'no duplicate batch or findings'
  }

  Test-Case 'Report preserves causal dimensions after the planner log and worktree expire' {
    $sample = New-ReviewedReport 'causes' -WithCorrections -PlannerOrigin
    $main = $sample.Main
    $session = $sample.Session
    $planner = $sample.Planner
    $hash = $sample.PlannerHash
    $groups = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    $batch = $groups.Batches | Where-Object { $_.batch -eq 2 }
    $first = $batch.rounds[0].closed_at
    $close = $batch.closed_at
    $day = $close.Substring(0, 10)
    foreach ($stage in 'initial', 'reconsolidated') {
      if ($stage -eq 'reconsolidated') {
        # Expire only the planner's log, then re-read the same verdict with the closing call still present.
        foreach ($log in Get-LogFiles $session) {
          if ((Read-Records $log.FullName)[0].invocation_id -ceq $planner) {
            [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
          }
        }
        $id = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-clean-feature' } -ExpectId
        Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $id; activity = 'selection'; plan = $sample.Plan }
        Assert-True (-not @(Get-LogRecords $session | Where-Object { $_.invocation_id -ceq $planner }).Count) 'planner log expired'
      }
      $archive = [IO.File]::ReadAllText($sample.History)
      Assert-True (-not $archive.Contains($marker)) 'private finding text excluded'
      $groups = ($archive | ConvertFrom-Json).groups
      $origin = @($groups | Where-Object { $_.skill -ceq 'aisy-plan-feature' -and $_.day -ceq $day })
      Assert-Equal 1 $origin.Count "$stage planner group at batch closure"
      Assert-Equal 'claude' $origin[0].runtime "$stage planner runtime"
      Assert-Equal $hash $origin[0].skill_sha256 "$stage effective planner bytes"
      Assert-Equal 'v1.2.3' $origin[0].toolkit_version "$stage verified planner release"
      Assert-Equal 0 $origin[0].Batches.Count "$stage planner owns no verdicts"
      Assert-Equal 1 $origin[0].reasons.verification "$stage verified reason"
      $unknown = @($groups | Where-Object { -not $_.skill -and $_.day -ceq $day })
      Assert-Equal 1 $unknown.reasons.unknown "$stage unattributed reason"
      $closer = @($groups | Where-Object { $_.skill -ceq 'aisy-implement-feature' })
      Assert-Equal 2 @($closer.Batches).Count "$stage both verdicts belong to implementer"
      Assert-True (-not $closer.reasons.verification -and -not $closer.reasons.unknown) "$stage separate causes"
    }
    [void] (Invoke-TestGit $main @('worktree', 'remove', $session.Root))
    foreach ($read in 1, 2) {
      # The report dates findings by their verdict, while the daily archive uses the batch closure.
      $report = Invoke-Installer $main 'Report' -From $first -To $close
      $sections = $report -csplit '(?m)^### '
      $origin = @($sections -cmatch "^aisy-plan-feature / claude / SHA-256 $hash")
      Assert-Equal 1 $origin.Count "retained causal group, read $read"
      Assert-True ($origin[0].Contains("H1 | T02 | verification | $planner |")) 'planner finding'
      $unknown = @($sections -cmatch '^Sin atribuir a una skill')
      Assert-True ($unknown[0].Contains('H2 | T02 | unknown | sin atribuir |')) 'unattributed finding'
      Assert-Equal $archive ([IO.File]::ReadAllText($sample.History)) 'no renewal'
    }
    [void] (Invoke-Installer $main 'ClearHistory')
    $empty = Invoke-Installer $main 'Report'
    Assert-True (-not $empty.Contains('H1 | T02') -and -not $empty.Contains('H2 | T02')) 'cleared findings stay absent'
  }

  Test-Case 'Report keeps finding origins across a reopened batch, consolidation and retirement' {
    $savedDate = $env:GIT_COMMITTER_DATE
    try {
      $env:GIT_COMMITTER_DATE = [DateTime]::UtcNow.AddDays(-2).ToString('yyyy-MM-dd') + 'T12:00:00Z'
      $sample = New-ReviewedReport 'reopen' -PlannerOrigin -InterruptAfterReview -BlockFirstCycle
    } finally { $env:GIT_COMMITTER_DATE = $savedDate }
    $main = $sample.Main
    $session = $sample.Session
    $tree = $session.Root
    $plan = $sample.Plan
    $planner = $sample.Planner
    $hash = $sample.PlannerHash
    $blocked = (Read-JsonFile $sample.History).groups.Batches | Where-Object { $_.batch -eq 1 }
    Assert-Equal 'blocked' $blocked.state 'cycle 1 closed'
    Assert-Equal "$planner,$planner" ($blocked.rounds[0].findings.source_invocation_id -join ',') 'original causes'
    $header = ([IO.File]::ReadAllText($sample.Progress) -csplit 'Ciclo: 1')[0] + "Ciclo: 2`nEstado: pending"
    Write-Text $sample.Progress $header
    $tip = Save-TestRevision $tree "chore: $plan batch 1 reopen"
    foreach ($log in Get-LogFiles $session) {
      if ((Read-Records $log.FullName)[0].invocation_id -ceq $planner) {
        [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
      }
    }
    $next = Invoke-Signal $session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
    Assert-True (-not @(Get-LogRecords $session | Where-Object { $_.invocation_id -ceq $planner }).Count) 'planner log expired'
    foreach ($stage in 'reopened', 'consolidated') {
      if ($stage -eq 'consolidated') {
        # A conflicting intervention during the open cycle must survive loss of that log too.
        Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $sample.Id; activity = 'finding'
          plan = $plan; batch = 1; cycle = 1; round = 1; finding = 2; task = 'T01'; commit = $blocked.rounds[0].commit
          source_invocation_id = $sample.Id; reason = 'implementation' }
        foreach ($log in Get-LogFiles $session) {
          if ((Read-Records $log.FullName)[0].invocation_id -ceq $sample.Id) {
            [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
          }
        }
        Invoke-Observer $session 'codex' @{ hook_event_name = 'SessionStart'; session_id = 's-reopen' }
        Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $next; activity = 'selection'; plan = $plan }
        Assert-True (-not (Read-JsonFile $sample.History).groups.Batches.batch) 'previous close withdrawn'
      }
      $bytes = Get-Bytes $sample.History
      $pending = Invoke-Installer $main 'Report'
      Assert-True ($pending.Contains("- $plan L1 / ciclo 2 / pending")) "$stage current cycle"
      Assert-ReportRate $pending 'Aprobaci\xF3n inicial' '0/1' 0
      Assert-ReportRate $pending 'Aprobaci\xF3n final' 'no disponible' 1
      $origin = @(($pending -csplit '(?m)^### ') -cmatch "^aisy-plan-feature / claude / SHA-256 $hash")
      Assert-Equal 1 $origin.Count "$stage planner group"
      Assert-True ($origin[0].Contains("L1 C1 R1 H1 | T01 | verification | $planner |")) "$stage earlier cause"
      Assert-Equal $bytes (Get-Bytes $sample.History) "$stage report is read-only"
    }
    Assert-True ($pending.Contains('L1 C1 R1 H2 | T01 | unknown | sin atribuir |')) 'conflict remains unresolved'
    $config = Join-Path (Split-Path -Parent $session.Script) 'config.local.json'
    $previous = [IO.File]::ReadAllText($config)
    Write-Text $config '{"enabled":true,"retentionDays":1}'
    $expired = Invoke-Installer $main 'Report'
    Assert-True (-not $expired.Contains('L1 C1 R1 H1') -and -not $expired.Contains($planner)) 'original closure expires while pending'
    Assert-Equal $bytes (Get-Bytes $sample.History) 'retention check is read-only'
    Write-Text $config $previous
    $memory = $header + "`n`n#### Ronda 1`n`nPunta: $tip`nRequisitos: $($blocked.rounds[0].requirements)`nResultado: in_progress"
    Write-Text $sample.Progress $memory
    [void] (Save-TestRevision $tree "chore: $plan batch 1 cycle 2 start")
    Write-Text $sample.Progress $memory.Replace('in_progress', 'PASS').Replace('pending', 'approved')
    $verdict = Save-TestRevision $tree "chore: $plan batch 1 cycle 2 approved"
    Invoke-Signal $session 'codex' @{ event = 'activity'; invocation_id = $next; activity = 'review'
      plan = $plan; batch = 1; cycle = 2; round = 1; commit = $verdict }
    $archive = [IO.File]::ReadAllText($sample.History)
    $groups = ($archive | ConvertFrom-Json).groups
    Assert-Equal $next ($groups.Batches.invocation_id -join ',') 'one new closer'
    Assert-Equal 'approved' ($groups.Batches.state -join ',') 'one closed batch'
    $origin = @($groups | Where-Object { $_.skill -ceq 'aisy-plan-feature' })
    Assert-Equal 1 $origin.Count 'one causal group'
    Assert-Equal $groups.Batches.closed_at.Substring(0, 10) $origin[0].day 'new UTC closure day'
    Assert-Equal 'v1.2.3' $origin[0].toolkit_version 'retained verified planner version'
    Assert-Equal 1 $origin[0].reasons.verification 'one retained reason'
    Assert-True ($groups.Batches.rounds[0].findings[1].source_conflict -and
      $groups.Batches.rounds[0].findings[1].reason_conflict) 'conflict flags preserved'
    foreach ($stage in 'closed', 'retired', 'reread') {
      if ($stage -eq 'retired') { [void] (Invoke-TestGit $main @('worktree', 'remove', $tree)) }
      $report = Invoke-Installer $main 'Report'
      Assert-ReportRate $report 'Aprobaci\xF3n inicial' '0/1' 0
      Assert-ReportRate $report 'Aprobaci\xF3n final' '1/1' 0
      Assert-True ($report.Contains('Lotes cerrados 1, rondas 3, hallazgos 2,')) "$stage one batch"
      $origin = @(($report -csplit '(?m)^### ') -cmatch "^aisy-plan-feature / claude / SHA-256 $hash")
      Assert-Equal 1 $origin.Count "$stage planner group"
      Assert-True ($origin[0].Contains("L1 C1 R1 H1 | T01 | verification | $planner |")) "$stage planner cause"
      Assert-True ($report.Contains('L1 C1 R1 H2 | T01 | unknown | sin atribuir |')) "$stage conflicting cause"
      Assert-Equal $archive ([IO.File]::ReadAllText($sample.History)) "$stage archive unchanged"
    }

    # Replay the same Git history with a clear at the exact first closure, before cycle 2.
    [void] (Invoke-TestGit $main @('checkout', '-q', $plan))
    Write-Text $sample.History (@{ schema_version = 1; cleared_at = $blocked.closed_at; groups = @() } | ConvertTo-Json -Compress)
    $replay = Get-SessionRepo $main $main
    $fresh = Invoke-Signal $replay 'codex' @{ event = 'start'; skill = 'aisy-clean-feature' } -ExpectId
    Invoke-Signal $replay 'codex' @{ event = 'activity'; invocation_id = $fresh; activity = 'selection'; plan = $plan }
    $groups = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    Assert-Equal 'approved' ($groups.Batches.state -join ',') 'only the later close survives the cutoff'
    Assert-True (-not $groups.Batches.rounds.findings -and -not $groups.reasons.verification) 'no replay of cleared findings'
  }

  Test-Case 'Report retains a verified task and verdict after retirement without an invocation end' {
    $sample = New-ReviewedReport 'interrupted' -InterruptAfterReview
    $tree = $sample.Session.Root
    $id = $sample.Id
    $history = Get-Bytes $sample.History
    $groups = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    Assert-Equal 0 @($groups | ForEach-Object { $_.Invocations }).Count 'open invocation stays out of closed bases'
    Assert-Equal $id ($groups.Batches.invocation_id -join ',') 'one verdict before first read'
    Assert-Equal $id ($groups.Executions.invocation_id -join ',') 'one task before first read'
    $end = Join-Path $tree ".aisy\execution\$($sample.Plan)\0001-end.json"
    Assert-Equal ([IO.File]::GetLastWriteTimeUtc($end).ToString('o')) $groups.Executions.closed_at 'original task time'
    $seconds = Invoke-TestGit $tree @('log', '-1', '--format=%ct')
    Assert-Equal ([DateTimeOffset]::FromUnixTimeSeconds($seconds).UtcDateTime.ToString('o')) $groups.Batches.closed_at 'verdict time'
    $before = Invoke-Installer $sample.Main 'Report'
    Assert-True ($before.Contains("| $id | unknown | sin datos |")) 'missing invocation outcome'
    Assert-True ($before.Contains("D1 | completed | sin datos | $id |")) 'closed execution'
    Assert-True ($before.Contains("L1 | 1 | 1 | PASS | 0 | $id |")) 'closed review'
    $rows = "^\| ($($sample.Plan) |$id |Finalizaci|Aprobaci)"
    $expected = (($before -split '\r?\n') -cmatch $rows) -join "`n"
    [void] (Invoke-TestGit $sample.Main @('worktree', 'remove', $tree))
    foreach ($read in 1, 2) {
      $after = Invoke-Installer $sample.Main 'Report'
      Assert-ReportRate $after 'Finalizaci\xF3n' 'no disponible' 1
      Assert-ReportRate $after 'Aprobaci\xF3n final' '1/1' 0
      Assert-Equal $expected ((($after -split '\r?\n') -cmatch $rows) -join "`n") "interrupted history, read $read"
      Assert-True (-not $after.Contains("- $($sample.Plan) L1 T01 / ")) 'no current task after retirement'
      Assert-Equal $history (Get-Bytes $sample.History) 'archive unchanged by reports'
    }
  }

  Test-Case 'Cleanup selection saves older v1 work only with capture enabled and respects ClearHistory' {
    $main = New-CommittedRepo 'cleanup'
    $tree = New-LinkedWorktree $main 'cleanup-linked'
    $plan = '20261219-sample'
    [void] (Invoke-TestGit $tree @('checkout', '-q', '-b', $plan))
    Write-TestPlan (Join-Path $tree "specs\$plan\plan.md") $plan
    Write-Text (Join-Path $tree "specs\$plan\requirements.md") '# Sample'
    $base = Save-TestRevision $tree "chore: $plan plan"
    Write-TestExecution $tree $plan 1 @{ baseline = $base }
    Write-TestExecution $tree $plan 1 @{ outcome = 'stopped'; cause = 'review_required' }
    $end = Join-Path $tree ".aisy\execution\$plan\0001-end.json"
    $closed = [IO.File]::GetLastWriteTimeUtc($end).ToString('o')
    [void] (Invoke-Installer $main 'Enable' 'codex')
    $session = Get-SessionRepo $main $tree
    $history = Join-Path $main '.git\aisy\observability\history.json'
    $id = Invoke-Signal (Get-SessionRepo $main $main) 'codex' @{ event = 'start'; skill = 'aisy-clean-feature' } -ExpectId
    $signal = @{ event = 'activity'; invocation_id = $id; activity = 'selection'; plan = $plan }
    Set-CaptureEnabled $main $false
    Invoke-Signal $session 'codex' $signal
    Set-CaptureEnabled $main $true
    [void] (Invoke-Installer $tree 'Disable' 'codex' -Worktree)
    Invoke-Signal $session 'codex' $signal
    Invoke-Signal (Get-SessionRepo $main $main) 'codex' $signal
    Assert-True (-not [IO.File]::Exists($history)) 'paused and excluded sources stay out of history'
    [void] (Invoke-Installer $tree 'Enable' 'codex')
    Invoke-Signal $session 'codex' $signal
    $groups = ([IO.File]::ReadAllText($history) | ConvertFrom-Json).groups
    Assert-Equal $closed ($groups.Executions.closed_at -join ',') 'preserve the v1 timestamp on cleanup'
    Assert-True (-not $groups.Executions.invocation_id) 'cleanup cannot claim the execution'
    [void] (Invoke-Installer $main 'ClearHistory')
    Invoke-Signal $session 'codex' $signal
    Assert-Equal 0 (Read-JsonFile $history).groups.Count 'cleanup cannot restore cleared work'
    Assert-True ([IO.File]::Exists($end)) 'v1 source stays independent'
  }

  Test-Case 'Report respects live review edits and ClearHistory prevents replay without deleting sources' {
    $sample = New-ReviewedReport 'cleared'
    $tree = $sample.Session.Root
    $progress = [IO.File]::ReadAllText($sample.Progress)
    Write-Text $sample.Progress $progress.Replace('Resultado: PASS', 'Resultado: in_progress')
    $history = Get-Bytes $sample.History
    $segments = @{}
    foreach ($stage in 'live', 'expired') {
      if ($stage -eq 'expired') {
        foreach ($log in Get-LogFiles $sample.Session) {
          $segments[$log.FullName] = [IO.File]::ReadAllBytes($log.FullName)
          [IO.File]::SetLastWriteTimeUtc($log.FullName, [DateTime]::UtcNow.AddDays(-9))
        }
        Invoke-Observer $sample.Session 'codex' @{ hook_event_name = 'SessionStart'; session_id = 'expire' }
        Assert-True (-not (Get-LogText $sample.Session).Contains($sample.Id)) 'invocation segment expired'
      }
      $unverified = Invoke-Installer $tree 'Report'
      Assert-ReportRate $unverified 'Aprobaci\xF3n final' 'no disponible' 0
      Assert-ReportRate $unverified 'Finalizaci\xF3n' 'no disponible' 1
      Assert-True ($unverified.Contains("| $($sample.Id) | unknown | sin datos |")) "$stage review contradicts archived delivery"
      Assert-True ($unverified.Contains('invalid_review / 1')) "$stage uncommitted verdict"
      Assert-Equal $history (Get-Bytes $sample.History) "$stage review changes only the report"
    }
    $planFile = Join-Path $tree "specs\$($sample.Plan)\plan.md"
    $plan = [IO.File]::ReadAllText($planFile)
    # The origin still exists when its task block or plan header becomes invalid.
    foreach ($invalid in $plan.Replace('- [x] T01', '- [blocked] T01'), $plan.Replace('aisy_plan: 1', 'aisy_plan: 2')) {
      Write-Text $planFile $invalid
      $unverified = Invoke-Installer $tree 'Report'
      Assert-ReportRate $unverified 'Aprobaci\xF3n final' 'no disponible' 0
      Assert-ReportRate $unverified 'Finalizaci\xF3n' 'no disponible' 1
      Assert-True ($unverified.Contains("| $($sample.Id) | unknown | sin datos |")) 'invalid plan contradicts archived delivery'
      Assert-True ($unverified.Contains('invalid_plan / 1')) 'invalid plan is reported'
      Assert-Equal $history (Get-Bytes $sample.History) 'invalid plan changes only the report'
    }
    Write-Text $planFile $plan
    Write-Text $sample.Progress $progress
    $approvedHead = Invoke-TestGit $tree @('rev-parse', 'HEAD')

    # Two successive committed bad headers must not obscure this worktree's archived provenance.
    Write-Text $planFile $plan.Replace('aisy_plan: 1', 'aisy_plan: 2')
    [void] (Save-TestRevision $tree 'first invalid header')
    $badPath = $plan.Replace("specs/$($sample.Plan)/requirements.md", "specs/$($sample.Plan)/other.md")
    Write-Text $planFile $badPath
    [void] (Save-TestRevision $tree 'second invalid header')
    $unverified = Invoke-Installer $tree 'Report'
    Assert-ReportRate $unverified 'Aprobaci\xF3n final' 'no disponible' 0
    Assert-ReportRate $unverified 'Finalizaci\xF3n' 'no disponible' 1
    Assert-True ($unverified.Contains("| $($sample.Id) | unknown | sin datos |")) 'committed invalid plan contradicts archived delivery'
    Assert-True ($unverified.Contains('invalid_plan / 1')) 'committed invalid plan is reported'
    Assert-Equal $history (Get-Bytes $sample.History) 'committed invalid plan changes only the report'

    # This file was removed and added for another plan. It cannot inherit the earlier identity.
    [IO.File]::Delete($planFile)
    [void] (Save-TestRevision $tree 'retire original plan')
    Write-Text $planFile $badPath.Replace("id: $($sample.Plan)", 'id: 20261219-replacement')
    [void] (Save-TestRevision $tree 'add a different invalid plan at the same path')
    $replacement = Invoke-Installer $tree 'Report'
    Assert-ReportRate $replacement 'Aprobaci\xF3n final' '1/1' 0
    Assert-ReportRate $replacement 'Finalizaci\xF3n' '1/1' 0

    # Return the disposable branch to its exact reviewed tip.
    [void] (Invoke-TestGit $tree @('reset', '--keep', $approvedHead))
    $restored = Invoke-Installer $tree 'Report'
    Assert-ReportRate $restored 'Aprobaci\xF3n final' '1/1' 0
    Assert-ReportRate $restored 'Finalizaci\xF3n' '1/1' 0
    # Keep the original invocation available to exercise replay protection after ClearHistory.
    foreach ($path in $segments.Keys) { [IO.File]::WriteAllBytes($path, $segments[$path]) }
    $sources = @((Join-Path $tree 'specs'), (Join-Path $tree '.aisy\execution'), $sample.Session.Logs)
    $snapshot = Get-Snapshot $sources
    $archive = [IO.File]::ReadAllText($sample.History) | ConvertFrom-Json
    foreach ($name in 'Invocations', 'Batches', 'Executions') {
      Assert-Equal 1 @($archive.groups | ForEach-Object { $_.$name }).Count "precondition: one archived $name"
    }
    [void] (Invoke-Installer $tree 'ClearHistory')
    $cleared = Read-JsonFile $sample.History
    Assert-Equal 0 $cleared.groups.Count 'physical clear'
    Assert-True ($cleared.cleared_at -cgt $archive.groups.Invocations.closed_at) 'new cutoff after closure'
    Assert-Equal $snapshot (Get-Snapshot $sources) 'plans, reviews, executions and logs survive byte for byte'
    $empty = Invoke-Installer $sample.Main 'Report'
    Assert-ReportRate $empty 'Finalizaci\xF3n' 'no disponible' 0
    Assert-ReportRate $empty 'Aprobaci\xF3n final' 'no disponible' 0
    Assert-True ($empty.Contains("- $($sample.Plan) L1 T01 / ")) 'current plan survives clear'

    # Close again against the very same plan, so all cleared sources are reread at consolidation too.
    $fresh = Invoke-Signal $sample.Session 'codex' @{ event = 'start'; skill = 'aisy-implement-feature' } -ExpectId
    Invoke-Signal $sample.Session 'codex' @{ event = 'activity'; invocation_id = $fresh; activity = 'selection'; plan = $sample.Plan }
    Invoke-Signal $sample.Session 'codex' @{ event = 'end'; invocation_id = $fresh; outcome = 'blocked'; evidence = 'stop' }
    $after = Invoke-Installer $tree 'Report'
    Assert-ReportRate $after 'Finalizaci\xF3n' '0/1' 0
    Assert-True ($after.Contains("| $fresh | blocked | stop |")) 'new closure survives cutoff'
    foreach ($report in $empty, $after) {
      Assert-True (-not $report.Contains($sample.Id) -and -not $report.Contains("| $($sample.Plan) ")) 'cleared work stays absent'
    }
    $retained = ([IO.File]::ReadAllText($sample.History) | ConvertFrom-Json).groups
    Assert-Equal $fresh ($retained.Invocations.invocation_id -join ',') 'only the newer closure'
    Assert-Equal 0 @($retained | ForEach-Object { $_.Batches }).Count 'no replay of previous reviews'
    Assert-Equal 0 @($retained | ForEach-Object { $_.Executions }).Count 'no replay of previous executions'
  }

  Test-Case 'setup-observability.md publishes the SHA-256 of both scripts' {
    $document = [IO.File]::ReadAllText((Join-Path $root 'ai-toolkit/observability/setup-observability.md'))
    foreach ($file in @($installer, $source)) {
      # The published bytes are the LF ones, whatever line endings this checkout uses.
      $bytes = $utf8.GetBytes([IO.File]::ReadAllText($file).Replace("`r`n", "`n"))
      $sha = [Security.Cryptography.SHA256]::Create()
      try { $hash = ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
      finally { $sha.Dispose() }
      $name = Split-Path -Leaf $file
      Assert-True ($document.Contains("| ``$name`` | ``$hash`` |")) "update the hash of $name to $hash"
    }
  }
}
finally {
  $env:GIT_CONFIG_GLOBAL = $gitConfigGlobal
  $env:GIT_CONFIG_NOSYSTEM = $gitConfigNoSystem
  foreach ($process in $processes) {
    if (-not $process.HasExited) { $process.Kill(); [void] $process.WaitForExit(5000) }
    $process.Dispose()
  }
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}

if ($failures.Count -gt 0) {
  Write-Host "`n$($failures.Count) of $cases observability check(s) failed."
  exit 1
}

Write-Host "OK: $cases observability checks passed against ai-toolkit/observability/."
