# PoC Codex CLI - builds the disposable repository and self-tests the hook commands.
#   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools\New-PocCodex.ps1 [-Force]
# Creates, next to tools\:
#   main\     main checkout. .codex\hooks.json (label "main"), excluded through .git\info\exclude
#   wt-own\   linked worktree created now, with its own .codex\hooks.json (label "wt-own")
#   evidence\ selftest.jsonl from the self-test below; the sessions write events.jsonl and sessions.jsonl
# The self-test runs each hooks.json command exactly as Codex does (cmd.exe /C "<command>", JSON on stdin,
# cwd = working tree) and then deletes what it wrote under .git\aisy\.
# -Force rebuilds from scratch: removes every worktree of the PoC repository, main\ and evidence\.
# Writes nothing outside this folder (Git config is passed with -c, never saved). ASCII only (PS 5.1).
param([switch] $Force)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$root = Split-Path -Parent $PSScriptRoot
$main = Join-Path $root 'main'
$wtOwn = Join-Path $root 'wt-own'
$evidence = Join-Path $root 'evidence'
$probe = Join-Path $PSScriptRoot 'Probe.ps1'

function Invoke-Git([string[]] $GitArgs) {
    $ErrorActionPreference = 'Continue'
    $out = & git @GitArgs 2>&1
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs -join ' ') failed: $($out -join ' ')" }
    return @($out | ForEach-Object { "$_" })
}

function ConvertTo-JsonText([string] $Value) { return '"' + $Value.Replace('\', '\\').Replace('"', '\"') + '"' }

function Get-HookCommand([string] $Label) {
    return "powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File `"$probe`" -Label $Label"
}

function Write-HooksFile([string] $WorkTree, [string] $Label) {
    $handler = '{ "type": "command", "command": ' + (ConvertTo-JsonText (Get-HookCommand $Label)) + ', "timeout": 30 }'
    $text = "{`n  `"hooks`": {`n" +
        "    `"SessionStart`": [ { `"hooks`": [ $handler ] } ],`n" +
        "    `"UserPromptSubmit`": [ { `"hooks`": [ $handler ] } ]`n" +
        "  }`n}`n"
    $dir = Join-Path $WorkTree '.codex'
    [void] [IO.Directory]::CreateDirectory($dir)
    [IO.File]::WriteAllText((Join-Path $dir 'hooks.json'), $text, $utf8)
}

if ($env:OS -ne 'Windows_NT') { throw 'This PoC needs Windows.' }
if ($root -match '[\s"%]') { throw "The PoC path must not contain spaces, quotes or %: $root" }
if (-not (Test-Path -LiteralPath $probe)) { throw "Missing $probe" }

if (Test-Path -LiteralPath $main) {
    if (-not $Force) { throw "$main already exists. Use -Force to rebuild the PoC from scratch." }
    foreach ($line in (Invoke-Git @('-C', $main, 'worktree', 'list', '--porcelain'))) {
        if ($line -match '^worktree (.+)$') {
            $path = [IO.Path]::GetFullPath(($Matches[1] -replace '/', '\'))
            if ($path.TrimEnd('\') -ne $main.TrimEnd('\')) {
                Write-Output "Removing worktree $path"
                [void] (Invoke-Git @('-C', $main, 'worktree', 'remove', '--force', $path))
            }
        }
    }
    foreach ($path in @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -in @('main', 'evidence') -or $_.Name -like 'wt-*' })) {
        Remove-Item -LiteralPath $path.FullName -Recurse -Force
    }
}

[void] [IO.Directory]::CreateDirectory($evidence)
[void] (Invoke-Git @('init', '-q', '-b', 'main', $main))
[IO.File]::WriteAllText((Join-Path $main 'README.md'), "# PoC Codex CLI`n`nDisposable repository. Safe to delete.`n", $utf8)
[void] [IO.Directory]::CreateDirectory((Join-Path $main 'src'))
[IO.File]::WriteAllText((Join-Path $main 'src\app.txt'), "placeholder`n", $utf8)
[void] (Invoke-Git @('-C', $main, 'add', '-A'))
[void] (Invoke-Git @('-C', $main, '-c', 'user.name=aisy-poc', '-c', 'user.email=aisy-poc@example.invalid',
        '-c', 'commit.gpgsign=false', 'commit', '-q', '-m', 'PoC initial commit'))

# Same exclusion the toolkit writes: the hooks file is local and untracked, so a new worktree does not get it.
$exclude = Join-Path $main '.git\info\exclude'
[IO.File]::AppendAllText($exclude, "/.codex/hooks.json`n", $utf8)
Write-HooksFile $main 'main'

[void] (Invoke-Git @('-C', $main, 'worktree', 'add', '-q', '-b', 'poc-wt-own', $wtOwn))
Write-HooksFile $wtOwn 'wt-own'

foreach ($tree in @($main, $wtOwn)) {
    $status = Invoke-Git @('-C', $tree, 'status', '--porcelain')
    if ($status.Count) { throw "git status is not clean in ${tree}: $($status -join '; ')" }
}

# --- Self-test: run each hooks.json command the way Codex 0.175.0 does on Windows.
$results = @()
foreach ($case in @(@{ Tree = $main; Label = 'main' }, @{ Tree = $wtOwn; Label = 'wt-own' })) {
    $session = 'selftest-' + [guid]::NewGuid().ToString('N')
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $env:ComSpec
    $start.Arguments = '/C "' + (Get-HookCommand $case.Label) + '"'
    $start.WorkingDirectory = $case.Tree
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.EnvironmentVariables['AISY_POC_SELFTEST'] = '1'
    $process = [System.Diagnostics.Process]::Start($start)
    $stdout = $process.StandardOutput.ReadToEndAsync()
    $stderr = $process.StandardError.ReadToEndAsync()
    $payload = '{"session_id":"' + $session + '","transcript_path":null,"cwd":' + (ConvertTo-JsonText $case.Tree) +
        ',"hook_event_name":"SessionStart","model":"selftest","permission_mode":"default","source":"startup"}'
    $bytes = $utf8.GetBytes($payload)
    $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $process.StandardInput.Close()
    if (-not $process.WaitForExit(60000)) { $process.Kill(); throw "The $($case.Label) hook command did not finish in 60 s" }
    $record = $null
    $selftestFile = Join-Path $evidence 'selftest.jsonl'
    if (Test-Path -LiteralPath $selftestFile) {
        $record = Get-Content -LiteralPath $selftestFile -Encoding UTF8 | ForEach-Object { $_ | ConvertFrom-Json } |
            Where-Object { $_.payload_session_id -eq $session } | Select-Object -Last 1
    }
    $ok = $process.ExitCode -eq 0 -and -not $stdout.Result -and $record -and $record.label -eq $case.Label -and $record.write_ok
    $results += [pscustomobject]@{
        hooks_file = (Join-Path $case.Tree '.codex\hooks.json')
        exit = $process.ExitCode
        stdout_empty = -not $stdout.Result
        label = if ($record) { $record.label } else { '-' }
        process_cwd = if ($record) { $record.process_cwd } else { '-' }
        write_ok = if ($record) { $record.write_ok } else { $false }
        inside_toplevel = if ($record) { $record.write_target_inside_toplevel } else { '-' }
        token_restricted = if ($record) { $record.token_restricted } else { '-' }
        result = if ($ok) { 'OK' } else { 'FAIL ' + $stderr.Result }
    }
    $process.Dispose()
}
# The self-test writes under .git\aisy\ only to prove the command works; start the sessions clean.
$aisy = Join-Path $main '.git\aisy'
if (Test-Path -LiteralPath $aisy) { Remove-Item -LiteralPath $aisy -Recurse -Force }

$results | Format-List | Out-String -Width 200 | Write-Output
if (@($results | Where-Object { $_.result -ne 'OK' }).Count) { Write-Output 'SELF-TEST: FAIL'; exit 1 }
Write-Output 'SELF-TEST: OK. The PoC is ready. Next: tools\Start-PocSession.ps1 -Session S1'
exit 0
