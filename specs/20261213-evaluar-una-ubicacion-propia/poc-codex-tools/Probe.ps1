# PoC Codex CLI - probe run by the test hooks (one call per hook event).
# Appends one JSON line to ..\evidence\events.jsonl with: which hooks.json fired (-Label), the cwd Codex
# sent and the process cwd, Git paths, identity/sandbox signals and whether a write under
# <git-common-dir>\aisy\poc-codex\ succeeded.
# It never prints to stdout: Codex turns SessionStart/UserPromptSubmit stdout into model context.
# ASCII only on purpose: Windows PowerShell 5.1 reads BOM-less scripts with the ANSI code page.
param(
    [string] $Label = 'unknown'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$WarningPreference = 'SilentlyContinue'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$pocRoot = Split-Path -Parent $PSScriptRoot
$evidenceDir = Join-Path $pocRoot 'evidence'
$mode = 'session'
if ($env:AISY_POC_SELFTEST -eq '1') { $mode = 'selftest' }
$evidenceName = 'events.jsonl'
$writeName = 'hook-writes.jsonl'
if ($mode -eq 'selftest') { $evidenceName = 'selftest.jsonl'; $writeName = 'selftest-writes.jsonl' }
$evidenceFile = Join-Path $evidenceDir $evidenceName

$record = [ordered]@{
    ts = [DateTime]::UtcNow.ToString('o')
    mode = $mode
    label = $Label
    probe_pid = $PID
}

function Get-GitLine([string[]] $GitArgs) {
    $ErrorActionPreference = 'Continue'
    $out = & git @GitArgs 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $out) { return $null }
    return [string] @($out)[0]
}

try {
    # --- Payload sent by Codex on stdin (UTF-8). Only selected string fields are kept, never the prompt.
    try {
        $buffer = New-Object System.IO.MemoryStream
        [Console]::OpenStandardInput().CopyTo($buffer)
        $raw = $utf8.GetString($buffer.ToArray()).TrimStart([char] 0xFEFF)
        Add-Type -AssemblyName System.Web.Extensions
        $serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $serializer.MaxJsonLength = [int]::MaxValue
        $payload = $serializer.DeserializeObject($raw)
        if ($payload -is [System.Collections.IDictionary]) {
            $record.payload_keys = @($payload.Keys | Sort-Object)
            foreach ($key in @('hook_event_name', 'session_id', 'turn_id', 'cwd', 'transcript_path', 'model',
                    'permission_mode', 'source')) {
                if ($payload.ContainsKey($key) -and $payload[$key] -is [string]) { $record["payload_$key"] = $payload[$key] }
            }
        } else { $record.payload_error = 'stdin is not a JSON object' }
    } catch { $record.payload_error = $_.Exception.Message }

    # --- Working directory as the hook process sees it, and what Git resolves from there.
    $record.process_cwd = [Environment]::CurrentDirectory
    $record.git_found = [bool] (Get-Command git -ErrorAction SilentlyContinue)
    $record.git_toplevel = Get-GitLine @('rev-parse', '--show-toplevel')
    $common = Get-GitLine @('rev-parse', '--path-format=absolute', '--git-common-dir')
    $record.git_common_dir = $common
    $record.git_dir = Get-GitLine @('rev-parse', '--absolute-git-dir')

    # --- Identity and sandbox signals. The Windows sandbox of Codex runs commands with a restricted token.
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $record.user = $identity.Name
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        $record.elevated = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not ('AisyPocToken' -as [type])) {
            Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class AisyPocToken { [DllImport("advapi32.dll", SetLastError = true)] public static extern bool IsTokenRestricted(IntPtr token); }'
        }
        $record.token_restricted = [AisyPocToken]::IsTokenRestricted($identity.Token)
    } catch { $record.identity_error = $_.Exception.Message }
    try {
        # Full path: Git for Windows puts its own whoami.exe earlier in PATH.
        $groups = (& (Join-Path $env:SystemRoot 'System32\whoami.exe') /groups 2>$null) -join "`n"
        if ($groups -match 'S-1-16-(\d+)') {
            $levels = @{ '0' = 'untrusted'; '4096' = 'low'; '8192' = 'medium'; '8448' = 'medium-plus'; '12288' = 'high'; '16384' = 'system' }
            $record.integrity = if ($levels.ContainsKey($Matches[1])) { $levels[$Matches[1]] } else { "S-1-16-$($Matches[1])" }
        }
    } catch {}
    try {
        $chain = @()
        $current = $PID
        for ($i = 0; $i -lt 4; $i++) {
            $process = Get-CimInstance Win32_Process -Filter "ProcessId=$current" -ErrorAction Stop
            if (-not $process -or -not $process.ParentProcessId) { break }
            $parent = Get-CimInstance Win32_Process -Filter "ProcessId=$($process.ParentProcessId)" -ErrorAction SilentlyContinue
            if (-not $parent) { break }
            $chain += $parent.Name
            $current = $parent.ProcessId
        }
        $record.parent_chain = $chain
    } catch { $record.parent_chain_error = $_.Exception.Message }
    $record.env_codex_names = @(Get-ChildItem Env: | Where-Object { $_.Name -like 'CODEX*' } | ForEach-Object { $_.Name } | Sort-Object)
    $values = [ordered]@{}
    foreach ($name in @('CODEX_SANDBOX', 'CODEX_SANDBOX_NETWORK_DISABLED', 'CODEX_THREAD_ID', 'CODEX_CI')) {
        $value = [Environment]::GetEnvironmentVariable($name)
        if ($value) { $values[$name] = $value }
    }
    $record.env_codex_values = $values

    # --- Write test under <git-common-dir>\aisy\poc-codex\ (the real writer lives in aisy\observability\).
    if ($common) {
        $target = Join-Path $common 'aisy\poc-codex'
        $record.write_target = $target
        try {
            [void] [IO.Directory]::CreateDirectory($target)
            $file = Join-Path $target $writeName
            $marker = [guid]::NewGuid().ToString('N')
            $bytes = $utf8.GetBytes("{`"ts`":`"$($record.ts)`",`"label`":`"$Label`",`"marker`":`"$marker`"}`n")
            $stream = [IO.File]::Open($file, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
            try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
            $record.write_ok = ([IO.File]::ReadAllText($file)).Contains($marker)
        } catch {
            $record.write_ok = $false
            $record.write_error = $_.Exception.GetType().Name + ': ' + $_.Exception.Message
        }
        if ($record.git_toplevel) {
            $top = [IO.Path]::GetFullPath(($record.git_toplevel -replace '/', '\')).TrimEnd('\') + '\'
            $record.write_target_inside_toplevel = ([IO.Path]::GetFullPath($target) + '\').StartsWith($top, [StringComparison]::OrdinalIgnoreCase)
        }
    } else {
        $record.write_ok = $false
        $record.write_error = 'git common dir not found from the hook process cwd'
    }
} catch {
    $record.probe_error = $_.Exception.Message
}

try {
    [void] [IO.Directory]::CreateDirectory($evidenceDir)
    $line = ($record | ConvertTo-Json -Compress -Depth 4) + "`n"
    $mutex = New-Object System.Threading.Mutex($false, 'AisyPocCodexEvidence')
    try {
        try { [void] $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] {}
        [IO.File]::AppendAllText($evidenceFile, $line, $utf8)
    } finally {
        try { $mutex.ReleaseMutex() } catch {}
        $mutex.Dispose()
    }
} catch {}
exit 0
