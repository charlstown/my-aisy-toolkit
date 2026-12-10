# Turns local hook observability on or off for the Git working tree in the current directory.
# powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File Set-Observability.ps1 -Action Enable -Runtime claude
#
# Enable   installs Observe.ps1 (the copy next to this file) under the Git common directory and adds hooks.
# Disable  removes the toolkit hooks from this working tree. Script, config and logs stay.
# Remove   same, and also deletes the installed script and config once no working tree uses them. Logs stay.
#
# Exit code 0: done for every requested runtime. 1: a runtime was skipped, or the run failed and was undone.
param(
    [Parameter(Mandatory = $true)] [ValidateSet('Enable', 'Disable', 'Remove')] [string] $Action,
    [Parameter(Mandatory = $true)] [ValidateSet('claude', 'codex', 'both')] [string] $Runtime
)

$ErrorActionPreference = 'Stop'
$encoding = [Text.UTF8Encoding]::new($false)
$Runtime = $Runtime.ToLowerInvariant()
$runtimes = if ($Runtime -eq 'both') { @('claude', 'codex') } else { @($Runtime) }

$hooksFiles = @{ claude = '.claude/settings.local.json'; codex = '.codex/hooks.json' }
$events = @{
    claude = @('SessionStart', 'UserPromptSubmit', 'UserPromptExpansion', 'PostToolUse', 'PostToolUseFailure',
        'SubagentStart', 'SubagentStop', 'Stop', 'StopFailure')
    codex = @('SessionStart', 'UserPromptSubmit', 'PostToolUse', 'PostModelRequest', 'SubagentStart',
        'SubagentStop', 'Stop')
}
$scriptPattern = '/\.?aisy/observability/Observe\.ps1'
$defaultConfig = '{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7}'
# Original content of every file this run touches, to undo a failed run. $null means it did not exist.
$backups = [ordered]@{}

# --- JSON -------------------------------------------------------------------------------------------
# Not ConvertFrom-Json/ConvertTo-Json: in Windows PowerShell 5.1 they reject keys that differ only in case
# and can change values. This keeps every key, number and string of the user's file exactly as written.

$jsonToken = [regex] '\G[ \t\r\n]*(?<token>[{}\[\]:,]|"(?>[^"\\\x00-\x1F]+|\\(?:["\\/bfnrt]|u[0-9a-fA-F]{4}))*"|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?|true|false|null)'

function ConvertFrom-JsonString([string] $Raw) {
    Add-Type -AssemblyName System.Web.Extensions
    return [Web.Script.Serialization.JavaScriptSerializer]::new().DeserializeObject($Raw)
}

function ConvertTo-JsonString([string] $Value) {
    return '"' + $Value.Replace('\', '\\').Replace('"', '\"') + '"'
}

function Read-JsonValue($Tokens, [int] $Depth) {
    if ($Depth -gt 100) { throw 'JSON is nested too deeply' }
    $token = $Tokens.Dequeue()
    if ($token -ceq '{') {
        $members = [Collections.Generic.List[object]]::new()
        if ($Tokens.Peek() -ceq '}') { [void] $Tokens.Dequeue() }
        else {
            do {
                $key = $Tokens.Dequeue()
                if (-not $key.StartsWith('"') -or $Tokens.Dequeue() -cne ':') { throw 'not valid JSON' }
                $members.Add(@{ name = (ConvertFrom-JsonString $key); raw = $key; value = (Read-JsonValue $Tokens ($Depth + 1)) })
                $separator = $Tokens.Dequeue()
                if ($separator -cne ',' -and $separator -cne '}') { throw 'not valid JSON' }
            } while ($separator -ceq ',')
        }
        return @{ kind = 'object'; members = $members }
    }
    if ($token -ceq '[') {
        $items = [Collections.Generic.List[object]]::new()
        if ($Tokens.Peek() -ceq ']') { [void] $Tokens.Dequeue() }
        else {
            do {
                $items.Add((Read-JsonValue $Tokens ($Depth + 1)))
                $separator = $Tokens.Dequeue()
                if ($separator -cne ',' -and $separator -cne ']') { throw 'not valid JSON' }
            } while ($separator -ceq ',')
        }
        return @{ kind = 'array'; items = $items }
    }
    if ($token -cin @('}', ']', ':', ',')) { throw 'not valid JSON' }
    return @{ kind = 'value'; raw = $token }
}

function Read-Json([string] $Text) {
    $tokens = [Collections.Generic.Queue[string]]::new()
    $position = 0
    while (($match = $jsonToken.Match($Text, $position)).Success) {
        $tokens.Enqueue($match.Groups['token'].Value)
        $position = $match.Index + $match.Length
    }
    if ($Text.Substring($position).Trim([char[]] " `t`r`n")) { throw 'not valid JSON' }
    $node = Read-JsonValue $tokens 0
    if ($tokens.Count) { throw 'not valid JSON' }
    return $node
}

function Format-Json($Node, [string] $Indent = '') {
    if ($Node.kind -eq 'value') { return $Node.raw }
    $inner = "$Indent  "
    if ($Node.kind -eq 'object') {
        $parts = @($Node.members | ForEach-Object { "$inner$($_.raw): $(Format-Json $_.value $inner)" })
        $open = '{'; $close = '}'
    } else {
        $parts = @($Node.items | ForEach-Object { "$inner$(Format-Json $_ $inner)" })
        $open = '['; $close = ']'
    }
    if (-not $parts.Count) { return "$open$close" }
    return "$open`n$($parts -join ",`n")`n$Indent$close"
}

function Find-Member($Node, [string] $Name) {
    foreach ($member in $Node.members) { if ($member.name -ceq $Name) { return $member } }
}

function Add-JsonMember($Node, [string] $Name, $Value) {
    $member = @{ name = $Name; raw = (ConvertTo-JsonString $Name); value = $Value }
    $Node.members.Add($member)
    return $member
}

# --- Git and files ----------------------------------------------------------------------------------

function Invoke-Git([string[]] $Arguments) {
    # Windows PowerShell turns redirected stderr into terminating errors under 'Stop'.
    $ErrorActionPreference = 'Continue'
    $output = & git @Arguments 2>$null
    return @{ Code = $LASTEXITCODE; Lines = @($output) }
}

function Test-PlainPath([string] $Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    return -not ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)
}

function Backup-File([string] $Path) {
    if (-not $script:backups.Contains($Path)) {
        $script:backups[$Path] = if ([IO.File]::Exists($Path)) { , [IO.File]::ReadAllBytes($Path) } else { $null }
    }
}

function Save-File([string] $Path, [byte[]] $Bytes) {
    Backup-File $Path
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $Path))
    [IO.File]::WriteAllBytes($Path, $Bytes)
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($Path)) -cne [Convert]::ToBase64String($Bytes)) {
        throw "$Path does not contain what was written"
    }
}

function Restore-Files {
    foreach ($path in $script:backups.Keys) {
        try {
            if ($null -eq $script:backups[$path]) { [IO.File]::Delete($path) }
            else { [IO.File]::WriteAllBytes($path, $script:backups[$path]) }
        } catch { Write-Output "WARNING: could not restore $path -- $($_.Exception.Message)" }
    }
}

function Test-ReferencesScript([string] $Path) {
    if (-not [IO.File]::Exists($Path)) { return $false }
    return ([IO.File]::ReadAllText($Path) -replace '\\+', '/') -match $scriptPattern
}

# --- Hooks ------------------------------------------------------------------------------------------

function New-Handler([string] $Name) {
    if ($Name -eq 'claude') {
        $arguments = @('-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'RemoteSigned', '-File',
            $installedScript.Replace('\', '/'), '-Runtime', 'claude', '-Project', '${CLAUDE_PROJECT_DIR}')
        $list = @($arguments | ForEach-Object { ConvertTo-JsonString $_ }) -join ','
        return Read-Json "{`"type`":`"command`",`"command`":`"powershell.exe`",`"args`":[$list],`"async`":true}"
    }
    # Codex has no argument list and gives project hooks no root variable: one command string.
    $command = "powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File `"$installedScript`" -Runtime codex"
    return Read-Json "{`"type`":`"command`",`"command`":$(ConvertTo-JsonString $command),`"async`":true,`"timeout`":30}"
}

# A handler is ours when its command plus args names the installed script and this runtime.
function Test-OurHandler($Handler, [string] $Name) {
    if ($Handler.kind -ne 'object') { return $false }
    $values = @()
    $command = Find-Member $Handler 'command'
    if ($command) { $values += $command.value }
    $arguments = Find-Member $Handler 'args'
    if ($arguments -and $arguments.value.kind -eq 'array') { $values += $arguments.value.items }
    $text = @($values | Where-Object { $_.kind -eq 'value' -and $_.raw.StartsWith('"') } |
        ForEach-Object { ConvertFrom-JsonString $_.raw }) -join ' '
    $text = $text.Replace('\', '/').Replace('"', '')
    return $text -match $scriptPattern -and $text -match "-Runtime $Name(\s|$)"
}

function Get-Handlers($Group) {
    if ($Group.kind -ne 'object') { return }
    $member = Find-Member $Group 'hooks'
    if ($member -and $member.value.kind -eq 'array') { return $member }
}

# Reads a hooks file and rejects shapes that cannot be merged without guessing.
function Read-HooksDocument([string] $Path) {
    if (-not [IO.File]::Exists($Path)) { return @{ kind = 'object'; members = [Collections.Generic.List[object]]::new() } }
    $document = Read-Json ([IO.File]::ReadAllText($Path))
    if ($document.kind -ne 'object') { throw 'the root is not an object' }
    $hooks = @($document.members | Where-Object { $_.name -ceq 'hooks' })
    if ($hooks.Count -gt 1) { throw '"hooks" is repeated' }
    if ($hooks.Count) {
        if ($hooks[0].value.kind -ne 'object') { throw '"hooks" is not an object' }
        $names = [Collections.Generic.HashSet[string]]::new()
        foreach ($entry in $hooks[0].value.members) {
            if ($entry.value.kind -ne 'array') { throw "`"hooks.$($entry.name)`" is not a list" }
            if (-not $names.Add($entry.name)) { throw "`"hooks.$($entry.name)`" is repeated" }
        }
    }
    return $document
}

# Adds our handler at the end of each event, or updates it in place. Returns $true if anything changed.
function Add-OurHooks($Document, [string] $Name) {
    $changed = $false
    $template = New-Handler $Name
    $expected = Format-Json $template
    $hooks = Find-Member $Document 'hooks'
    if (-not $hooks) { $hooks = Add-JsonMember $Document 'hooks' (Read-Json '{}') }
    foreach ($eventName in $events[$Name]) {
        $entry = Find-Member $hooks.value $eventName
        if (-not $entry) { $entry = Add-JsonMember $hooks.value $eventName (Read-Json '[]') }
        $found = $false
        foreach ($group in @($entry.value.items)) {
            $handlers = Get-Handlers $group
            if (-not $handlers) { continue }
            $items = $handlers.value.items
            $removed = $false
            for ($i = 0; $i -lt $items.Count; $i++) {
                if (-not (Test-OurHandler $items[$i] $Name)) { continue }
                if ($found) {
                    $items.RemoveAt($i--)
                    $removed = $changed = $true
                } else {
                    $found = $true
                    if ((Format-Json $items[$i]) -cne $expected) { $items[$i] = $template; $changed = $true }
                }
            }
            if ($removed -and -not $items.Count) { [void] $entry.value.items.Remove($group) }
        }
        if (-not $found) {
            $group = Read-Json '{"hooks":[]}'
            (Get-Handlers $group).value.items.Add($template)
            $entry.value.items.Add($group)
            $changed = $true
        }
    }
    return $changed
}

# Removes only our handlers, and only the containers that this leaves empty.
function Remove-OurHooks($Document, [string] $Name) {
    $result = @{ Changed = $false; Shifted = $false }
    $hooks = Find-Member $Document 'hooks'
    if (-not $hooks) { return $result }
    $removedEvent = $false
    foreach ($entry in @($hooks.value.members)) {
        $removedGroup = $false
        foreach ($group in @($entry.value.items)) {
            $handlers = Get-Handlers $group
            $ours = @(if ($handlers) { $handlers.value.items | Where-Object { Test-OurHandler $_ $Name } })
            if (-not $ours.Count) {
                if ($removedGroup) { $result.Shifted = $true }
                continue
            }
            foreach ($handler in $ours) { [void] $handlers.value.items.Remove($handler) }
            $result.Changed = $true
            if (-not $handlers.value.items.Count) {
                [void] $entry.value.items.Remove($group)
                $removedGroup = $true
            }
        }
        if ($removedGroup -and -not $entry.value.items.Count) {
            [void] $hooks.value.members.Remove($entry)
            $removedEvent = $true
        }
    }
    if ($removedEvent -and -not $hooks.value.members.Count) { [void] $Document.members.Remove($hooks) }
    return $result
}

function Save-Json([string] $Path, $Document) {
    Save-File $Path $encoding.GetBytes((Format-Json $Document) + "`n")
    [void] (Read-Json ([IO.File]::ReadAllText($Path)))
}

# Returns why a runtime's hooks file must not be written, if there is a reason.
function Get-BlockReason([string] $Name) {
    $relative = $hooksFiles[$Name]
    $path = Join-Path $root $relative
    if ((Invoke-Git @('-C', $root, 'ls-files', '--', ":(icase)$relative")).Lines.Count) {
        return "$relative is tracked by Git: changing it would share the change with the team"
    }
    if (-not (Test-PlainPath (Split-Path -Parent $path)) -or -not (Test-PlainPath $path)) {
        return "$relative goes through a symbolic link or junction"
    }
}

# --- Enable -----------------------------------------------------------------------------------------

function ConvertTo-Argument([string] $Value) {
    if ($Value -notmatch '[\s"]') { return $Value }
    return '"' + ($Value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

# Runs the hook command as the runtime would, with a synthetic event, and deletes the record it writes.
function Test-HookCommand([string] $Name) {
    $handler = ConvertFrom-JsonString (Format-Json (New-Handler $Name))
    $start = [Diagnostics.ProcessStartInfo]::new()
    if ($Name -eq 'claude') {
        $start.FileName = $handler['command']
        $start.Arguments = @($handler['args'] | ForEach-Object { ConvertTo-Argument ($_.Replace('${CLAUDE_PROJECT_DIR}', $root)) }) -join ' '
    } else {
        # Codex runs the command string through cmd.exe.
        $start.FileName = $env:ComSpec
        $start.Arguments = "/C `"$($handler['command'])`""
    }
    $start.WorkingDirectory = $root
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $session = 'aisy-activation-check-' + [guid]::NewGuid().ToString('N')
    $process = [Diagnostics.Process]::Start($start)
    try {
        $output = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        $payload = $encoding.GetBytes("{`"hook_event_name`":`"SessionStart`",`"session_id`":`"$session`"}")
        try {
            $process.StandardInput.BaseStream.Write($payload, 0, $payload.Length)
            $process.StandardInput.Close()
        } catch [IO.IOException] {
            # The command failed before reading its input; the checks below report it.
        }
        if (-not $process.WaitForExit(60000)) { $process.Kill(); throw "the $Name hook command did not finish in 60 s" }
        $written = @(Get-ChildItem -LiteralPath (Join-Path $installDirectory 'logs') -Filter '*.current.jsonl' -ErrorAction SilentlyContinue |
            Where-Object { Select-String -LiteralPath $_.FullName -SimpleMatch $session -Quiet })
        $written | Remove-Item -Force
        if ($process.ExitCode -ne 0 -or $output.Result -or $written.Count -ne 1) {
            throw "the $Name hook command failed its check (exit=$($process.ExitCode), records=$($written.Count)). $($errors.Result)"
        }
    } finally { $process.Dispose() }
}

function Enable-Observability {
    if ($env:OS -ne 'Windows_NT' -or -not (Get-Command powershell.exe -ErrorAction SilentlyContinue)) {
        throw 'capture needs Windows with powershell.exe (Windows PowerShell 5.1). Nothing was written.'
    }
    foreach ($scope in @('MachinePolicy', 'UserPolicy')) {
        $policy = [string] (Get-ExecutionPolicy -Scope $scope)
        if ($policy -in @('Restricted', 'AllSigned')) {
            throw "the group policy $scope is $policy and overrides the hook's own setting. Nothing was written."
        }
    }
    $source = Join-Path $PSScriptRoot 'Observe.ps1'
    if (-not [IO.File]::Exists($source)) { throw "Observe.ps1 must be next to this script. Nothing was written." }
    $configPath = Join-Path $installDirectory 'config.local.json'
    $config = $null
    if ([IO.File]::Exists($configPath)) {
        try { $config = Read-Json ([IO.File]::ReadAllText($configPath)) } catch {}
        if (-not $config -or $config.kind -ne 'object') { throw "$configPath is not a JSON object. Nothing was written." }
    }

    $targets = @()
    foreach ($name in $runtimes) {
        $reason = Get-BlockReason $name
        if (-not $reason -and $name -eq 'codex' -and $installedScript -match '["%]') {
            $reason = "the repository path contains a character that cmd.exe would expand: $installedScript"
        }
        $document = $null
        if (-not $reason) {
            try { $document = Read-HooksDocument (Join-Path $root $hooksFiles[$name]) }
            catch { $reason = "$($hooksFiles[$name]) cannot be merged: $($_.Exception.Message)" }
        }
        if ($reason) {
            $script:skipped = $true
            Write-Output "$name`: skipped -- $reason"
        } else { $targets += @{ Name = $name; Document = $document } }
    }
    if (-not $targets.Count) { Write-Output 'Nothing was written.'; return }

    # Keep the hooks files out of Git, in this clone only.
    $excludePath = Join-Path $commonDirectory 'info\exclude'
    $original = if ([IO.File]::Exists($excludePath)) { [IO.File]::ReadAllText($excludePath) } else { '' }
    $lines = @($original -split "`r?`n")
    $missing = @($targets | ForEach-Object { "/$($hooksFiles[$_.Name])" } | Where-Object { $lines -cnotcontains $_ })
    if ($missing.Count) {
        $addition = ($missing -join "`n") + "`n"
        if ($original -and -not $original.EndsWith("`n")) { $addition = "`n$addition" }
        [byte[]] $bytes = @(if ([IO.File]::Exists($excludePath)) { [IO.File]::ReadAllBytes($excludePath) }) + $encoding.GetBytes($addition)
        Save-File $excludePath $bytes
    }
    foreach ($target in $targets) {
        $relative = $hooksFiles[$target.Name]
        if ((Invoke-Git @('-C', $root, 'check-ignore', '-q', '--', $relative)).Code -ne 0) {
            $rule = (Invoke-Git @('-C', $root, 'check-ignore', '-v', '--no-index', '--', $relative)).Lines -join ' '
            throw "Git does not ignore $relative. Rule that applies: $rule"
        }
    }

    $bytes = [IO.File]::ReadAllBytes($source)
    if (-not [IO.File]::Exists($installedScript) -or
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($installedScript)) -cne [Convert]::ToBase64String($bytes)) {
        Save-File $installedScript $bytes
    }
    if (-not $config) { Save-File $configPath $encoding.GetBytes("$defaultConfig`n") }
    else {
        $enabled = Find-Member $config 'enabled'
        if (-not $enabled) {
            [void] (Add-JsonMember $config 'enabled' (Read-Json 'true'))
            Save-Json $configPath $config
        } elseif ($enabled.value.raw -cne 'true') {
            $enabled.value = Read-Json 'true'
            Save-Json $configPath $config
        }
    }

    # Check every command before registering any of them.
    foreach ($target in $targets) { Test-HookCommand $target.Name }

    foreach ($target in $targets) {
        $relative = $hooksFiles[$target.Name]
        if (Add-OurHooks $target.Document $target.Name) {
            Save-Json (Join-Path $root $relative) $target.Document
            Write-Output "$($target.Name): enabled ($relative updated, hook command checked)"
        } else {
            Write-Output "$($target.Name): already enabled ($relative unchanged, hook command checked)"
        }
    }
    Write-Output "Script, config and logs: $installDirectory"
}

# --- Disable and Remove -----------------------------------------------------------------------------

function Get-WorktreesUsingScript {
    foreach ($line in (Invoke-Git @('-C', $root, 'worktree', 'list', '--porcelain')).Lines) {
        if ($line -notmatch '^worktree (.+)$') { continue }
        $worktree = $Matches[1]
        foreach ($relative in $hooksFiles.Values) {
            if (Test-ReferencesScript (Join-Path $worktree $relative)) { $worktree; break }
        }
    }
}

function Disable-Observability {
    foreach ($name in $runtimes) {
        $relative = $hooksFiles[$name]
        $path = Join-Path $root $relative
        if (-not (Test-ReferencesScript $path)) {
            Write-Output "$name`: no toolkit hooks in $relative"
            continue
        }
        $reason = Get-BlockReason $name
        if (-not $reason) {
            try { $document = Read-HooksDocument $path }
            catch { $reason = "$relative cannot be edited safely: $($_.Exception.Message)" }
        }
        if ($reason) {
            $script:skipped = $true
            Write-Output "$name`: skipped -- $reason"
            continue
        }
        $result = Remove-OurHooks $document $name
        if (-not $result.Changed) {
            Write-Output "$name`: no toolkit hooks in $relative"
            continue
        }
        Save-Json $path $document
        Write-Output "$name`: hooks removed from $relative"
        if ($name -eq 'codex' -and $result.Shifted) {
            Write-Output 'codex: some of your hooks moved up in their list, so Codex will ask you to trust them again'
        }
    }

    $inUse = @(Get-WorktreesUsingScript)
    if ($inUse.Count) { Write-Output "Hooks that run the toolkit script remain in: $($inUse -join ', ')" }
    if ($Action -eq 'Disable' -or $inUse.Count) {
        Write-Output "Kept script, config and logs: $installDirectory"
        return
    }
    foreach ($file in @($installedScript, (Join-Path $installDirectory 'config.local.json'))) {
        if ([IO.File]::Exists($file)) {
            Backup-File $file
            [IO.File]::Delete($file)
            Write-Output "Deleted $file"
        }
    }
    Write-Output "Logs, if any, were kept in: $(Join-Path $installDirectory 'logs')"
}

# --- Main -------------------------------------------------------------------------------------------

$skipped = $false
$consoleEncoding = $null
try {
    # Git prints paths as UTF-8.
    try { $consoleEncoding = [Console]::OutputEncoding; [Console]::OutputEncoding = $encoding } catch {}
    $topLevel = Invoke-Git @('rev-parse', '--show-toplevel')
    if ($topLevel.Code -ne 0 -or -not $topLevel.Lines.Count) {
        throw 'run this inside a Git working tree. Nothing was written.'
    }
    $root = [IO.Path]::GetFullPath($topLevel.Lines[0])
    # Under the Git directory, so that no checkout can replace the script that the hooks run.
    # It is shared by every worktree of the clone.
    $commonDirectory = (Invoke-Git @('-C', $root, 'rev-parse', '--git-common-dir')).Lines[0]
    if (-not [IO.Path]::IsPathRooted($commonDirectory)) { $commonDirectory = Join-Path $root $commonDirectory }
    $commonDirectory = [IO.Path]::GetFullPath($commonDirectory)
    $installDirectory = Join-Path $commonDirectory 'aisy\observability'
    $installedScript = Join-Path $installDirectory 'Observe.ps1'
    foreach ($path in @((Split-Path -Parent $installDirectory), $installDirectory, $installedScript,
            (Join-Path $installDirectory 'config.local.json'))) {
        if (-not (Test-PlainPath $path)) { throw "$path is a symbolic link or junction. Nothing was written." }
    }

    if ($Action -eq 'Enable') { Enable-Observability } else { Disable-Observability }
} catch {
    Write-Output "ERROR: $($_.Exception.Message)"
    if ($backups.Count) {
        Restore-Files
        Write-Output 'The files changed by this run were restored.'
    }
    $skipped = $true
} finally {
    if ($consoleEncoding) { try { [Console]::OutputEncoding = $consoleEncoding } catch {} }
}
if ($skipped) { exit 1 }
exit 0
