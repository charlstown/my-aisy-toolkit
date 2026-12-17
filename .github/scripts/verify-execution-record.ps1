# Tests published v1 examples and the Git facts used to interpret execution records.
# Session emission is verified separately. Fixture records here stand in for the writer.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$tempParent = (Resolve-Path ([IO.Path]::GetTempPath())).Path
$tempRoot = Join-Path $tempParent ('aisy-execution-' + [guid]::NewGuid().ToString('N'))
$utf8 = [Text.UTF8Encoding]::new($false)
$lf = [string][char]10
$planPath = 'specs/demo/plan.md'
$planA = '20261216-demo-a'
$planB = '20261216-demo-b'
$status = @('status', '--porcelain=v1', '--untracked-files=all')
$outsideRegistry = $status + @('--ignored', '--', ':(top,literal,exclude).aisy/execution')

function Assert-True([bool] $Condition, [string] $Message) {
  if (-not $Condition) { throw $Message }
}

function Invoke-TestGit([string] $Directory, [string[]] $Arguments, [int[]] $Expected = @(0)) {
  $ErrorActionPreference = 'Continue'
  $output = & git -C $Directory @Arguments 2>&1
  $code = $LASTEXITCODE
  if ($code -notin $Expected) {
    throw "git $($Arguments -join ' ') exited $code in $Directory. $($output -join ' ')"
  }
  return $output
}

function Assert-FixturePath([string] $Path) {
  $resolved = (Resolve-Path -LiteralPath $Path).Path
  $separator = [IO.Path]::DirectorySeparatorChar
  $prefix = $tempParent.TrimEnd('\', '/') + $separator
  Assert-True ($tempRoot.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) 'Invalid temporary root'
  Assert-True (($resolved -eq $tempRoot -or $resolved.StartsWith(($tempRoot + $separator), [StringComparison]::OrdinalIgnoreCase)) -and
    -not ((Get-Item -LiteralPath $resolved -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) "Unsafe fixture path $resolved"
}

function Test-Record($Record, [string] $Plan, [string] $Name) {
  # PowerShell property lookup is case-insensitive, while JSON keys are case-sensitive.
  $fields = @($Record.PSObject.Properties.Name)
  foreach ($required in @('aisy_execution', 'kind', 'event', 'plan', 'exec', 'task')) {
    if ($required -cnotin $fields) { return $false }
  }

  if (($Record.aisy_execution -isnot [int] -and $Record.aisy_execution -isnot [long]) -or $Record.aisy_execution -ne 1 -or
      $Record.kind -isnot [string] -or $Record.kind -cne 'task' -or
      $Record.event -isnot [string] -or $Record.event -cnotin @('start', 'end') -or
      $Record.plan -isnot [string] -or $Record.plan -cnotmatch '^\d{8}-[a-z0-9]+(?:-[a-z0-9]+)*$' -or
      $Record.plan.Length -gt 40 -or $Record.plan -cne $Plan -or
      ($Record.exec -isnot [int] -and $Record.exec -isnot [long]) -or $Record.exec -lt 1 -or $Record.exec -gt 9999 -or
      $Record.task -isnot [string] -or $Record.task -cnotmatch '^T\d{2}$' -or
      $Name -cne ('{0:0000}-{1}.json' -f $Record.exec, $Record.event)) {
    return $false
  }

  $oid = '^(?:[0-9a-f]{40}|[0-9a-f]{64})$'
  if ($Record.event -ceq 'start') {
    if ('writer' -cin $fields) {
      $writer = $Record.writer
      if ($writer -isnot [pscustomobject]) { return $false }
      $writerFields = @($writer.PSObject.Properties.Name)
      foreach ($field in @('pane_id', 'terminal_id')) {
        if ($field -cnotin $writerFields -or $writer.$field -isnot [string] -or
          [string]::IsNullOrWhiteSpace($writer.$field)) { return $false }
      }
    }
    return ('baseline' -cin $fields -and $Record.baseline -is [string] -and $Record.baseline -cmatch $oid -and
      ('agent' -cnotin $fields -or ($Record.agent -is [string] -and $Record.agent -cmatch '^[a-z0-9][a-z0-9-]*$')) -and
      ('mode' -cnotin $fields -or ($Record.mode -is [string] -and $Record.mode -cin @('sequential', 'parallel', 'unattended'))) -and
      'outcome' -cnotin $fields -and 'commit' -cnotin $fields -and 'cause' -cnotin $fields)
  }
  if ('baseline' -cin $fields -or 'agent' -cin $fields -or 'mode' -cin $fields -or 'writer' -cin $fields -or 'outcome' -cnotin $fields -or
    $Record.outcome -isnot [string]) { return $false }
  if ($Record.outcome -ceq 'stopped') {
    return ('commit' -cnotin $fields -and ('cause' -cnotin $fields -or
      ($Record.cause -is [string] -and $Record.cause -cin
        @('review_required', 'dispatch_unavailable', 'result_unverified', 'permission_denied', 'other'))))
  }
  return ($Record.outcome -cin @('completed', 'blocked') -and 'commit' -cin $fields -and $Record.commit -is [string] -and
    $Record.commit -cmatch $oid -and 'cause' -cnotin $fields)
}

function Read-Record([string] $Path, [string] $Plan, [string] $Name) {
  $lines = [IO.File]::ReadAllLines($Path, $utf8)
  if ($lines.Count -ne 1) { return }
  try {
    $record = ConvertFrom-Json -InputObject $lines[0] -ErrorAction Stop
  } catch {
    return
  }
  if (Test-Record $record $Plan $Name) { return $record }
}

function Assert-PublishedExamples {
  $readme = [IO.File]::ReadAllText((Join-Path $root 'ai-toolkit/README.md'), $utf8)
  $examples = @([regex]::Matches($readme, '(?ms)^\x60{3}json[ \t]*\r?\n(?<body>.*?)^\x60{3}[ \t]*\r?$') |
    Where-Object { $_.Groups['body'].Value -match '"aisy_execution"\s*:' })
  Assert-True ($examples.Count -eq 2) 'Expected two published execution examples'
  $records = @()
  foreach ($example in $examples) {
    $sample = $example.Groups['body'].Value.TrimEnd([char[]]@(13, 10))
    Assert-True ($sample -notmatch '[\r\n]') 'Published records must be single-line JSON'
    $record = ConvertFrom-Json -InputObject $sample
    $name = '{0:0000}-{1}.json' -f $record.exec, $record.event
    Assert-True (Test-Record $record $record.plan $name) "Invalid published fixture $name"
    $records += $record
  }
  $start = @($records | Where-Object event -CEQ 'start')
  $end = @($records | Where-Object event -CEQ 'end')
  Assert-True ($start.Count -eq 1 -and $end.Count -eq 1 -and $start[0].plan -ceq $end[0].plan -and
    $start[0].exec -eq $end[0].exec -and $start[0].task -ceq $end[0].task) 'Published examples must show one execution'
  Assert-True ('writer' -cin @($start[0].PSObject.Properties.Name)) 'Published start must show the writer identity'
}

function New-Start([string] $Plan, [int] $Exec, [string] $Task, [string] $Baseline) {
  [pscustomobject]@{
    aisy_execution = 1; kind = 'task'; event = 'start'; plan = $Plan; exec = $Exec
    task = $Task; baseline = $Baseline; agent = 'tester'; mode = 'sequential'
  }
}

function New-End([string] $Plan, [int] $Exec, [string] $Task, [string] $Commit) {
  [pscustomobject]@{
    aisy_execution = 1; kind = 'task'; event = 'end'; plan = $Plan; exec = $Exec
    task = $Task; outcome = 'completed'; commit = $Commit
  }
}

function Assert-InvalidFields($Sample, [string] $Name, [hashtable] $Invalid) {
  foreach ($field in $Invalid.Keys) {
    $record = $Sample.PSObject.Copy()
    $record.$field = $Invalid[$field]
    Assert-True (-not (Test-Record $record $Sample.plan $Name)) "Accepted invalid $field in $Name"
  }
}

function Write-FixtureRecord([string] $Worktree, $Record) {
  # Only simulates a writer so the test can exercise the documented Git layout.
  $common = Invoke-TestGit $Worktree @('rev-parse', '--path-format=absolute', '--git-common-dir')
  Assert-FixturePath $common
  if (-not [IO.Directory]::Exists((Join-Path $common 'aisy/execution'))) { return }
  if (@(Invoke-TestGit $Worktree @('ls-files', '--', '.aisy')).Count -ne 0) { return }

  $registry = Join-Path $Worktree '.aisy/execution'
  [void] [IO.Directory]::CreateDirectory($registry)
  $ignore = Join-Path $registry '.gitignore'
  if (-not [IO.File]::Exists($ignore)) { [IO.File]::WriteAllText($ignore, "*$lf", $utf8) }
  $directory = Join-Path $registry $Record.plan
  [void] [IO.Directory]::CreateDirectory($directory)
  $path = Join-Path $directory ('{0:0000}-{1}.json' -f $Record.exec, $Record.event)
  Assert-True (-not [IO.File]::Exists($path)) "Fixture would overwrite $path"
  [IO.File]::WriteAllText($path, (($Record | ConvertTo-Json -Compress) + $lf), $utf8)
  return $path
}

$gitEnvironment = @{}
foreach ($item in (Get-ChildItem Env: | Where-Object { $_.Name -like 'GIT_*' })) {
  $gitEnvironment[$item.Name] = $item.Value
}

try {
  foreach ($name in $gitEnvironment.Keys) { [Environment]::SetEnvironmentVariable($name, $null, 'Process') }
  [void] [IO.Directory]::CreateDirectory($tempRoot)
  $env:GIT_CONFIG_GLOBAL = Join-Path $tempRoot 'empty.gitconfig'
  $env:GIT_CONFIG_NOSYSTEM = '1'
  [IO.File]::WriteAllText($env:GIT_CONFIG_GLOBAL, '', $utf8)
  Assert-PublishedExamples

  $repo = Join-Path $tempRoot 'repo'
  $worktreeA = Join-Path $tempRoot 'a'
  $worktreeB = Join-Path $tempRoot 'b'
  $template = Join-Path $tempRoot 'empty-template'
  [void] [IO.Directory]::CreateDirectory($repo)
  [void] [IO.Directory]::CreateDirectory($template)
  $null = Invoke-TestGit $repo @('init', '-q', '--template', $template)
  $null = Invoke-TestGit $repo @('config', 'user.name', 'Execution Record Test')
  $null = Invoke-TestGit $repo @('config', 'user.email', 'execution-test@example.invalid')
  $null = Invoke-TestGit $repo @('config', 'core.autocrlf', 'false')
  $null = Invoke-TestGit $repo @('commit', '-qm', 'init', '--allow-empty')
  $null = Invoke-TestGit $repo @('worktree', 'add', '-q', '-b', $planA, $worktreeA)
  $null = Invoke-TestGit $repo @('worktree', 'add', '-q', '-b', $planB, $worktreeB)
  $path = Join-Path $worktreeA $planPath
  [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $path))
  $dot = [string][char]0xB7
  $pending = @(
    '---', 'aisy_plan: 1', "id: $planA", 'title: Demo', 'requirements: specs/demo/requirements.md',
    'issue: null', 'roadmap: null', "branch: $planA", 'depends_on: []', '---',
    '', '# Plan', '', "## Lote 1 $dot Demo", '',
    "- [ ] T01 $dot Test: Demo.", "- [ ] T02 $dot Test: Demo.", "- [ ] T03 $dot Test: Demo.", ''
  ) -join $lf
  [IO.File]::WriteAllText((Join-Path $worktreeA 'specs/demo/requirements.md'), "# Demo$lf", $utf8)
  [IO.File]::WriteAllText($path, $pending, $utf8)
  $null = Invoke-TestGit $worktreeA @('add', '--', 'specs/demo')
  $null = Invoke-TestGit $worktreeA @('commit', '-qm', 'plan')
  $baseline = Invoke-TestGit $worktreeA @('rev-parse', 'HEAD')
  $baselineB = Invoke-TestGit $worktreeB @('rev-parse', 'HEAD')
  $start = New-Start $planA 1 'T01' $baseline
  $end = New-End $planA 1 'T01' $baseline

  Assert-InvalidFields $start '0001-start.json' @{
    aisy_execution = '1'; kind = 'session'; event = 'finish'; plan = 'invalid'; exec = 10000
    task = '001'; baseline = 'abcdef'; agent = '@tester'; mode = 'background'
  }
  Assert-InvalidFields $end '0001-end.json' @{ outcome = 'running'; commit = 'abcdef' }
  $wrongCase = $start.PSObject.Copy()
  $wrongCase.PSObject.Properties.Remove('aisy_execution')
  $wrongCase | Add-Member -NotePropertyName Aisy_Execution -NotePropertyValue 1
  Assert-True (-not (Test-Record $wrongCase $planA '0001-start.json')) 'A differently cased key satisfied a required field'
  $unknownMode = $start.PSObject.Copy()
  $unknownMode.PSObject.Properties.Remove('mode')
  $unknownMode | Add-Member -NotePropertyName Mode -NotePropertyValue 'future mode'
  Assert-True (Test-Record $unknownMode $planA '0001-start.json') 'A differently cased optional key was interpreted as known'
  $startWithWriter = $start.PSObject.Copy()
  $startWithWriter | Add-Member -NotePropertyName writer -NotePropertyValue ([pscustomobject]@{
    pane_id = 'fixture pane'; terminal_id = 'fixture terminal'; future_field = $true
  })
  Assert-True (Test-Record $startWithWriter $planA '0001-start.json') 'Valid writer identity with an unknown field rejected'
  Assert-InvalidFields $startWithWriter '0001-start.json' @{ writer = $null }
  foreach ($json in @(
    '[]', '[{"pane_id":"pane","terminal_id":"terminal"}]',
    '{"pane_id":"pane"}', '{"terminal_id":"terminal"}', '{"Pane_ID":"pane","terminal_id":"terminal"}',
    '{"pane_id":17,"terminal_id":"terminal"}', '{"pane_id":"pane","terminal_id":""}',
    '{"pane_id":" \t","terminal_id":"terminal"}'
  )) {
    $startWithWriter.writer = (ConvertFrom-Json -InputObject ('{"writer":' + $json + '}')).writer
    Assert-True (-not (Test-Record $startWithWriter $planA '0001-start.json')) "Accepted invalid writer identity $json"
  }
  $stopped = $end.PSObject.Copy()
  $stopped.PSObject.Properties.Remove('commit')
  $stopped.outcome = 'stopped'
  $stopped | Add-Member -NotePropertyName cause -NotePropertyValue 'review_required'
  $stopped | Add-Member -NotePropertyName future_field -NotePropertyValue 'new'
  Assert-True (Test-Record $stopped $planA '0001-end.json') 'Valid stopped record rejected'
  $endWithWriter = $end.PSObject.Copy()
  $endWithWriter | Add-Member -NotePropertyName writer -NotePropertyValue $null
  Assert-True (-not (Test-Record $endWithWriter $planA '0001-end.json')) 'End record accepted a writer field'
  Assert-InvalidFields $stopped '0001-end.json' @{ cause = 'arbitrary text' }
  $stoppedWithCommit = $stopped.PSObject.Copy()
  $stoppedWithCommit | Add-Member -NotePropertyName commit -NotePropertyValue $baseline
  Assert-True (-not (Test-Record $stoppedWithCommit $planA '0001-end.json')) 'Stopped record accepted a result commit'
  $withoutCommit = $end.PSObject.Copy()
  $withoutCommit.PSObject.Properties.Remove('commit')
  Assert-True (-not (Test-Record $withoutCommit $planA '0001-end.json')) 'Completed record accepted without a commit'
  Assert-True (-not (Test-Record $start $planA '0002-start.json')) 'Accepted filename mismatch'
  Assert-True (-not (Test-Record $end $planB '0001-end.json')) 'Accepted wrong plan directory'

  Assert-True ($null -eq (Write-FixtureRecord $worktreeA $start) -and
    -not [IO.Directory]::Exists((Join-Path $worktreeA '.aisy'))) 'Fixture with no subscription wrote a record'
  $common = Invoke-TestGit $worktreeA @('rev-parse', '--path-format=absolute', '--git-common-dir')
  Assert-FixturePath $common
  [void] [IO.Directory]::CreateDirectory((Join-Path $common 'aisy/execution'))
  $startPath = Write-FixtureRecord $worktreeA $start
  $endPath = Write-FixtureRecord $worktreeA $stopped
  $startPathB = Write-FixtureRecord $worktreeB (New-Start $planB 1 'T01' $baselineB)
  $listed = @(Invoke-TestGit $repo @('worktree', 'list', '--porcelain'))
  Assert-True ("branch refs/heads/$planA" -in $listed -and "branch refs/heads/$planB" -in $listed -and
    (Read-Record $startPath $planA '0001-start.json').plan -ceq $planA -and
    (Read-Record $startPathB $planB '0001-start.json').plan -ceq $planB) 'Concurrent plans did not keep separate records'
  Assert-True (@(Invoke-TestGit $worktreeA $status).Count -eq 0 -and
    @(Invoke-TestGit $worktreeB $status).Count -eq 0) 'Registry visible in normal git status'
  $ignored = @(Invoke-TestGit $worktreeA @('check-ignore', '--', '.aisy/execution/.gitignore', ".aisy/execution/$planA/0001-start.json"))
  Assert-True ($ignored.Count -eq 2) 'Marker and record must self-ignore'
  Assert-True (@(Invoke-TestGit $worktreeA $outsideRegistry).Count -eq 0) 'Removal check did not exclude registry'
  [IO.File]::WriteAllText((Join-Path $worktreeA 'other.cache'), 'cache', $utf8)
  $info = Join-Path $common 'info'
  [void] [IO.Directory]::CreateDirectory($info)
  [IO.File]::AppendAllText((Join-Path $info 'exclude'), "/other.cache$lf", $utf8)
  Assert-True ('!! other.cache' -cin @(Invoke-TestGit $worktreeA $outsideRegistry)) 'Removal check missed other ignored file'

  $extra = New-Start $planA 9 'T02' $baseline
  $extra | Add-Member -NotePropertyName future_field -NotePropertyValue 'new'
  $extraPath = Write-FixtureRecord $worktreeA $extra
  Assert-True ((Read-Record $extraPath $planA '0009-start.json').task -ceq 'T02') 'Unknown field broke record parsing'
  $series = Split-Path -Parent $startPath
  $partial = Join-Path $series '0010-start.json'
  [IO.File]::WriteAllText($partial, '{"aisy_execution":1,', $utf8)
  Assert-True ($null -eq (Read-Record $partial $planA '0010-start.json')) 'Incomplete file was visible'

  $close = Read-Record $endPath $planA '0001-end.json'
  $open = Read-Record $startPath $planA '0001-start.json'
  Assert-True ($series -ceq (Split-Path -Parent $endPath) -and
    $close.plan -ceq $open.plan -and $close.exec -eq $open.exec -and $close.task -ceq $open.task -and
    $close.outcome -ceq 'stopped') 'D1 explicit close does not match the origin and execution'

  $openBeforeResult = New-Start $planA 2 'T01' $baseline
  $null = Write-FixtureRecord $worktreeA $openBeforeResult
  $completed = $pending.Replace("- [ ] T01 $dot Test: Demo.$lf", "- [x] T01 $dot Test: Demo.$lf  - Evidence: Fixture check.$lf")
  [IO.File]::WriteAllText($path, $completed, $utf8)
  $null = Invoke-TestGit $worktreeA @('add', '--', $planPath)
  $null = Invoke-TestGit $worktreeA @('commit', '-qm', "feature: $planA T01 Test")
  $resolved = Invoke-TestGit $worktreeA @('rev-parse', 'HEAD')
  $null = Invoke-TestGit $worktreeA @('merge-base', '--is-ancestor', $openBeforeResult.baseline, $planA)
  $history = Invoke-TestGit $worktreeA @('log', '--full-history', '--ancestry-path', '--reverse', '--format=%s', "$baseline..$planA", '--', $planPath)
  $committedPlan = @(Invoke-TestGit $worktreeA @('show', ('{0}:{1}' -f $resolved, $planPath)))
  Assert-True ($history -ceq "feature: $planA T01 Test" -and "- [x] T01 $dot Test: Demo." -in $committedPlan -and
    -not [IO.File]::Exists((Join-Path $series '0002-end.json'))) 'D2 missing close not reconcilable from a task commit'

  Assert-True ($extra.baseline -cne $resolved -and -not [IO.File]::Exists((Join-Path $series '0009-end.json'))) 'D5 earlier base still current'
  $earlier = Read-Record $extraPath $planA '0009-start.json'
  $later = New-Start $planA 11 'T03' $resolved
  $laterPath = Write-FixtureRecord $worktreeA $later
  Assert-True ($earlier.plan -ceq $later.plan -and $earlier.exec -lt $later.exec -and
    $earlier.baseline -cne $resolved -and $later.baseline -ceq $resolved) 'D3 lacked a verifiably later start after loss of currency'

  $dropped = $completed.Replace("- [ ] T03 $dot Test: Demo.$lf", "- [-] T03 $dot Test: Demo.$lf  - Reason: Fixture exclusion.$lf")
  [IO.File]::WriteAllText($path, $dropped, $utf8)
  Assert-True ((Invoke-TestGit $worktreeA @('rev-parse', 'HEAD')) -ceq $later.baseline -and
    (Get-Content -LiteralPath $path -Encoding UTF8) -ccontains "- [-] T03 $dot Test: Demo.") 'D6 task resolved but start still at current base'
  [IO.File]::WriteAllText($path, $completed, $utf8)

  $now = [datetime]::UtcNow
  $threshold = [timespan]::FromMinutes(2)
  [IO.File]::SetLastWriteTimeUtc($laterPath, $now.AddMinutes(-3))
  Assert-True (($now - [IO.File]::GetLastWriteTimeUtc($laterPath)) -gt $threshold -and
    $later.baseline -ceq $resolved -and (Get-Content -LiteralPath $path -Encoding UTF8) -ccontains "- [ ] T03 $dot Test: Demo.") 'D7 aged current start cannot be confirmed'

  $conflicting = New-Start $planA 12 'T02' $resolved
  $conflictPath = Write-FixtureRecord $worktreeA $conflicting
  $openNow = @((Read-Record $laterPath $planA '0011-start.json'), (Read-Record $conflictPath $planA '0012-start.json'))
  $effective = Get-Content -LiteralPath $path -Encoding UTF8
  Assert-True ($openNow.Count -eq 2 -and $openNow[0].baseline -ceq $resolved -and $openNow[1].baseline -ceq $resolved -and
    $effective -ccontains "- [ ] T02 $dot Test: Demo." -and $effective -ccontains "- [ ] T03 $dot Test: Demo." -and
    -not [IO.File]::Exists((Join-Path $series '0011-end.json')) -and
    -not [IO.File]::Exists((Join-Path $series '0012-end.json'))) 'D8 did not leave two open starts at the same live base'

  [IO.File]::WriteAllText((Join-Path $worktreeB '.aisy/tracked.txt'), 'tracked', $utf8)
  $null = Invoke-TestGit $worktreeB @('add', '--', '.aisy/tracked.txt')
  Assert-True (@(Invoke-TestGit $worktreeB @('ls-files', '--', '.aisy')).Count -eq 1 -and
    $null -eq (Write-FixtureRecord $worktreeB (New-Start $planB 2 'T02' $baselineB))) 'Tracked .aisy did not trigger the guard'

  Assert-FixturePath $worktreeA
  [IO.File]::Delete((Join-Path $worktreeA 'other.cache'))
  Assert-True (@(Invoke-TestGit $worktreeA $status).Count -eq 0 -and
    @(Invoke-TestGit $worktreeA $outsideRegistry).Count -eq 0) 'Fixture was not eligible for normal removal'
  $null = Invoke-TestGit $repo @('worktree', 'remove', $worktreeA)
  Assert-True (-not [IO.Directory]::Exists($worktreeA) -and -not [IO.File]::Exists($laterPath) -and
    "branch refs/heads/$planA" -notin @(Invoke-TestGit $repo @('worktree', 'list', '--porcelain'))) 'D4 removed worktree or its registry remains discoverable'

  $mentions = @(Invoke-TestGit $root @('grep', '-n', '-i', '-E', 'herdr|aisy-tasker', '--', 'ai-toolkit/', 'catalog.yaml') @(0, 1))
  Assert-True ($mentions.Count -eq 0) "Distributed artifacts name a consumer: $($mentions -join ', ')"
  Write-Host 'PASS: execution record v1 examples, schema, derivation D1-D8, worktree lifecycle and consumer neutrality'
} finally {
  if ([IO.Directory]::Exists($tempRoot)) {
    Assert-FixturePath $tempRoot
    Remove-Item -LiteralPath $tempRoot -Recurse -Force
  }
  Remove-Item Env:GIT_CONFIG_GLOBAL, Env:GIT_CONFIG_NOSYSTEM -ErrorAction SilentlyContinue
  foreach ($name in $gitEnvironment.Keys) { [Environment]::SetEnvironmentVariable($name, $gitEnvironment[$name], 'Process') }
}
