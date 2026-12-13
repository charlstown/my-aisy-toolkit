# Turns local hook observability on or off for the Git clone of the current directory.
# powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File Set-Observability.ps1 -Action Enable -Runtime claude
#
# Enable   installs Observe.ps1 (the copy next to this file) and this script under the Git common directory,
#          adds hooks to every worktree, clears the worktree exclusions and installs a Git post-checkout hook
#          so that new worktrees inherit capture.
# Disable  removes the toolkit hooks from every worktree. Script, config and logs stay.
#          With -Worktree, only stops capture in the current worktree; no hooks file changes.
# Remove   like Disable, and also deletes the installed scripts and config once nothing uses them. Logs stay.
#          Disable and Remove also replace an outdated installed writer when they keep it.
# Status   writes nothing: shows where the config and logs are and whether each runtime (default: both)
#          captures in the current worktree.
# Repair   run by the Git hook (or by hand): adds the hooks of the recorded runtimes to the current worktree
#          only. Ignores -Runtime and always exits 0.
#
# Exit code 0: done for every requested runtime in every worktree. 1: a runtime or a worktree was skipped
# (the others are done), or the run failed and was undone.
param(
    [Parameter(Mandatory = $true)] [ValidateSet('Enable', 'Disable', 'Remove', 'Status', 'Repair')] [string] $Action,
    [ValidateSet('claude', 'codex', 'both')] [string] $Runtime,
    [switch] $Worktree
)

$ErrorActionPreference = 'Stop'
$encoding = [Text.UTF8Encoding]::new($false)
# An empty value cannot be assigned back to a parameter with a validation set.
if ($Runtime) { $Runtime = $Runtime.ToLowerInvariant() }
$runtimes = if ($Runtime -eq 'both' -or ($Action -eq 'Status' -and -not $Runtime)) { @('claude', 'codex') } else { @($Runtime) }

$hooksFiles = @{ claude = '.claude/settings.local.json'; codex = '.codex/hooks.json' }
$events = @{
    claude = @('SessionStart', 'UserPromptSubmit', 'UserPromptExpansion', 'PostToolUse', 'PostToolUseFailure',
        'SubagentStart', 'SubagentStop', 'Stop', 'StopFailure')
    codex = @('SessionStart', 'UserPromptSubmit', 'PostToolUse', 'PostModelRequest', 'SubagentStart',
        'SubagentStop', 'Stop')
}
$scriptPattern = '/\.?aisy/observability/Observe\.ps1'
$defaultConfig = '{"enabled": true, "level": "basic", "rotationBytes": 10485760, "retentionDays": 7}'
# The script Git runs after a checkout, written by Enable. ASCII with LF line ends and no absolute paths.
$checkoutScript = (@'
#!/bin/sh
# aisy-observability post-checkout v1
# Sets up capture in a new worktree. Always exits 0: Git returns this code from "git worktree add".
[ "$3" = 1 ] || exit 0
# Shell builtins only up to the "checked" mark: this runs on every branch checkout.
if [ -d .git ]; then
    gitdir=.git
elif [ -f .git ]; then
    IFS= read -r line < .git
    gitdir=${line#gitdir: }
else
    exit 0
fi
[ -f "$gitdir/aisy/observability-worktree/checked" ] && exit 0
common=$(git rev-parse --path-format=absolute --git-common-dir) || exit 0
script="$common/aisy/observability/Set-Observability.ps1"
[ -f "$script" ] || exit 0
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "$script" -Action Repair </dev/null
exit 0
'@ -replace "`r`n", "`n") + "`n"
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
            if ($null -eq $script:backups[$path]) { if ([IO.File]::Exists($path)) { [IO.File]::Delete($path) } }
            else {
                [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $path))
                [IO.File]::WriteAllBytes($path, $script:backups[$path])
            }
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

# The command plus args of a handler as one line, with forward slashes and no quotes.
function Get-HandlerText($Handler) {
    if ($Handler.kind -ne 'object') { return '' }
    $values = @()
    $command = Find-Member $Handler 'command'
    if ($command) { $values += $command.value }
    $arguments = Find-Member $Handler 'args'
    if ($arguments -and $arguments.value.kind -eq 'array') { $values += $arguments.value.items }
    $text = @($values | Where-Object { $_.kind -eq 'value' -and $_.raw.StartsWith('"') } |
        ForEach-Object { ConvertFrom-JsonString $_.raw }) -join ' '
    return $text.Replace('\', '/').Replace('"', '')
}

# A handler is ours when its command plus args names the installed script and this runtime.
function Test-OurHandler($Handler, [string] $Name) {
    $text = Get-HandlerText $Handler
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

# Returns why a runtime's hooks file in a worktree must not be written, if there is a reason.
function Get-BlockReason([string] $Name, $Tree) {
    if ($Tree.Problem) { return $Tree.Problem }
    $relative = $hooksFiles[$Name]
    $path = Join-Path $Tree.Path $relative
    if ((Invoke-Git @('-C', $Tree.Path, 'ls-files', '--', ":(icase)$relative")).Lines.Count) {
        return "$relative is tracked by Git: changing it would share the change with the team"
    }
    if (-not (Test-PlainPath (Split-Path -Parent $path)) -or -not (Test-PlainPath $path)) {
        return "$relative goes through a symbolic link or junction"
    }
}

# --- Worktrees --------------------------------------------------------------------------------------

# Where a worktree keeps its own files (off.claude, off.codex, checked). Nothing if Git cannot read it.
function Get-StateDirectory([string] $Path) {
    $result = Invoke-Git @('-C', $Path, 'rev-parse', '--path-format=absolute', '--git-path', 'aisy/observability-worktree')
    if ($result.Code -eq 0 -and $result.Lines.Count) { return [IO.Path]::GetFullPath($result.Lines[0]) }
}

# The state folders of the main checkout and of every linked worktree Git knows, also prunable ones.
function Get-StateDirectories {
    Join-Path $commonDirectory 'aisy\observability-worktree'
    $linked = Join-Path $commonDirectory 'worktrees'
    if (Test-Path -LiteralPath $linked -PathType Container) {
        foreach ($directory in (Get-ChildItem -LiteralPath $linked -Directory -Force)) {
            Join-Path $directory.FullName 'aisy\observability-worktree'
        }
    }
}

# The worktrees to work on, main one first: not a bare entry, not prunable ones and not missing folders.
# Problem says why a listed worktree cannot be used.
function Get-Worktrees {
    # Not written here: the output of this function is the list of worktrees.
    $script:missingLocked = @()
    $entries = [Collections.Generic.List[object]]::new()
    foreach ($line in (Invoke-Git @('-C', $root, 'worktree', 'list', '--porcelain')).Lines) {
        if ($line -match '^worktree (.+)$') {
            $entries.Add(@{ Path = [IO.Path]::GetFullPath($Matches[1]); IsMain = -not $entries.Count; Skip = $false; Locked = $false; Problem = $null; State = $null })
        } elseif ($line -cmatch '^(bare$|prunable)') {
            $entries[$entries.Count - 1].Skip = $true
        } elseif ($line -cmatch '^locked') {
            $entries[$entries.Count - 1].Locked = $true
        }
    }
    $gitDirectory = (Invoke-Git @('-C', $root, 'rev-parse', '--path-format=absolute', '--git-dir')).Lines[0]
    foreach ($entry in $entries) {
        if ($entry.Skip) { continue }
        # In submodules and --separate-git-dir clones, Git lists the Git directory as the main worktree.
        if ($entry.IsMain) {
            if ([IO.Path]::GetFullPath($gitDirectory) -eq $commonDirectory) { $entry.Path = $root }
            else {
                $result = Invoke-Git @('-C', $entry.Path, 'rev-parse', '--show-toplevel')
                if ($result.Code -eq 0 -and $result.Lines.Count) { $entry.Path = [IO.Path]::GetFullPath($result.Lines[0]) }
                else { $entry.Problem = 'the main checkout cannot be located from here: run this from it' }
            }
        }
        if (-not (Test-Path -LiteralPath $entry.Path -PathType Container)) {
            if ($entry.Locked) { $script:missingLocked += $entry.Path }
            continue
        }
        if (-not $entry.Problem) {
            $entry.State = Get-StateDirectory $entry.Path
            if (-not $entry.State) { $entry.Problem = 'Git cannot read this worktree' }
        }
        $entry
    }
}

function Write-MissingLocked {
    foreach ($path in $script:missingLocked) { Write-Output "Skipped locked worktree, its folder is missing: $path" }
}

# Whether nothing from a state folder to one of its files goes through a link.
function Test-PlainState([string] $State, [string] $Leaf) {
    foreach ($path in @((Split-Path -Parent $State), $State, (Join-Path $State $Leaf))) {
        if (-not (Test-PlainPath $path)) { return $false }
    }
    return $true
}

# --- Runtimes in the config -------------------------------------------------------------------------

# The runtimes the config lists. Anything that is not a list captures nothing.
function Get-Runtimes($Config) {
    $member = Find-Member $Config 'runtimes'
    if (-not $member -or $member.value.kind -ne 'array') { return }
    foreach ($item in $member.value.items) {
        if ($item.kind -eq 'value' -and $item.raw.StartsWith('"')) { ConvertFrom-JsonString $item.raw }
    }
}

function Set-Runtimes($Config, [string[]] $Names) {
    $value = Read-Json "[$(@($Names | ForEach-Object { ConvertTo-JsonString $_ }) -join ',')]"
    $member = Find-Member $Config 'runtimes'
    if ($member) { $member.value = $value } else { [void] (Add-JsonMember $Config 'runtimes' $value) }
}

function Test-HasOurHooks([string] $Path, [string] $Name) {
    if (-not [IO.File]::Exists($Path)) { return $false }
    # Each runtime has its own file, so naming the script is enough when it cannot be parsed
    # (Claude Code keeps the arguments, -Runtime included, in a JSON list).
    try { $document = Read-HooksDocument $Path } catch { return Test-ReferencesScript $Path }
    $hooks = Find-Member $document 'hooks'
    if (-not $hooks) { return $false }
    foreach ($entry in $hooks.value.members) {
        foreach ($group in $entry.value.items) {
            $handlers = Get-Handlers $group
            if ($handlers -and @($handlers.value.items | Where-Object { Test-OurHandler $_ $Name }).Count) { return $true }
        }
    }
    return $false
}

# Installations made before "runtimes" existed: list the runtimes that have toolkit hooks in some worktree.
function Initialize-Runtimes($Config, $Worktrees) {
    if (Find-Member $Config 'runtimes') { return }
    $found = @(foreach ($name in @('claude', 'codex')) {
        foreach ($tree in $Worktrees) {
            if (Test-HasOurHooks (Join-Path $tree.Path $hooksFiles[$name]) $name) { $name; break }
        }
    })
    Set-Runtimes $Config $found
}

# The config as a JSON object, or nothing if there is no file. Throws if it is something else.
function Read-Config {
    if (-not [IO.File]::Exists($configPath)) { return }
    $config = $null
    try { $config = Read-Json ([IO.File]::ReadAllText($configPath)) } catch {}
    if (-not $config -or $config.kind -ne 'object') { throw "$configPath is not a JSON object" }
    return $config
}

function Test-CaptureEnabled($Config) {
    $enabled = Find-Member $Config 'enabled'
    return [bool] ($enabled -and $enabled.value.raw -ceq 'true')
}

# --- Inheritance by new worktrees -------------------------------------------------------------------
# A Git post-checkout hook that runs Repair: in the clone's config from Git 2.54, which runs it next to any
# other hook, and as a file in .git/hooks with an older Git and only if that place is free.

function Test-GitHasConfigHooks {
    $version = if ((Invoke-Git @('version')).Lines -join ' ' -match '(\d+\.\d+)') { [version] $Matches[1] }
    return $version -ge [version] '2.54'
}

function Get-LocalConfig([string] $Key) {
    return (Invoke-Git @('-C', $root, 'config', '--local', '--get-all', $Key)).Lines -join "`n"
}

# Whether a configured hook command runs the toolkit script, also the one of a path the repository had before.
function Test-OurHookCommand([string] $Command) {
    return $Command.Replace('\', '/') -match '/aisy/observability/post-checkout'
}

# Whether a hook file is exactly what the toolkit wrote.
function Test-OurHookFile([string] $Path) {
    if (-not [IO.File]::Exists($Path) -or -not (Test-PlainPath $Path)) { return $false }
    return [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path)) -ceq
        [Convert]::ToBase64String($encoding.GetBytes($checkoutScript))
}

function Get-CheckoutHookCommand {
    $path = $installedCheckout.Replace('\', '/')
    return "test ! -f `"$path`" || sh `"$path`""
}

# Returns why new worktrees will not inherit capture and what to do about it. Nothing if the hook is in place.
function Install-InheritanceHook {
    $hook = Join-Path $commonDirectory 'hooks\post-checkout'
    if (Test-GitHasConfigHooks) {
        $path = $installedCheckout.Replace('\', '/')
        if ($path -match '["$`]') {
            return "the repository path contains a character that the shell would expand: $path. Move the repository and run Enable"
        }
        $current = Get-LocalConfig 'hook.aisy-observability.command'
        if ($current -and -not (Test-OurHookCommand $current)) {
            return 'hook.aisy-observability.command in the Git config is not the toolkit''s. Remove that section and run Enable'
        }
        $command = Get-CheckoutHookCommand
        if ($current -cne $command -or (Get-LocalConfig 'hook.aisy-observability.event') -cne 'post-checkout') {
            Backup-File (Join-Path $commonDirectory 'config')
            # Windows PowerShell passes embedded quotes to programs only when they are escaped.
            foreach ($pair in @(@('command', $command.Replace('"', '\"')), @('event', 'post-checkout'))) {
                $result = Invoke-Git @('-C', $root, 'config', '--local', '--replace-all', "hook.aisy-observability.$($pair[0])", $pair[1])
                if ($result.Code -ne 0) { throw "git config could not write hook.aisy-observability.$($pair[0])" }
            }
            if ((Get-LocalConfig 'hook.aisy-observability.command') -cne $command) {
                throw 'the Git config does not contain the hook command that was written'
            }
        }
        # An older Git installed the file: it would run the script a second time.
        if (Test-OurHookFile $hook) {
            Backup-File $hook
            [IO.File]::Delete($hook)
        }
        return
    }
    if ((Invoke-Git @('-C', $root, 'config', '--get', 'core.hooksPath')).Code -eq 0) {
        return 'core.hooksPath is set and Git is older than 2.54. Update Git and run Enable'
    }
    if (-not (Test-PlainPath (Split-Path -Parent $hook)) -or -not (Test-PlainPath $hook)) {
        return "$hook goes through a symbolic link or junction. Update Git to 2.54 or later and run Enable"
    }
    # Git for Windows runs post-checkout.exe as this hook when there is no post-checkout.
    if (Test-Path -LiteralPath "$hook.exe") {
        if (Test-OurHookFile $hook) {
            Backup-File $hook
            [IO.File]::Delete($hook)
        }
        return "$hook.exe is not the toolkit's and Git is older than 2.54. Update Git and run Enable"
    }
    if (Test-OurHookFile $hook) { return }
    if (Test-Path -LiteralPath $hook) {
        return "$hook is not the toolkit's and Git is older than 2.54. Update Git and run Enable"
    }
    Save-File $hook $encoding.GetBytes($checkoutScript)
}

# Removes the toolkit hook, from the config and from the file. What someone else changed stays.
function Uninstall-InheritanceHook {
    $command = Get-LocalConfig 'hook.aisy-observability.command'
    if ($command -and -not (Test-OurHookCommand $command)) {
        Write-Output "WARNING: hook.aisy-observability in $(Join-Path $commonDirectory 'config') was changed by someone else; it was left as it is"
    } elseif ($command -or (Get-LocalConfig 'hook.aisy-observability.event')) {
        Backup-File (Join-Path $commonDirectory 'config')
        $result = Invoke-Git @('-C', $root, 'config', '--local', '--remove-section', 'hook.aisy-observability')
        if ($result.Code -ne 0) { throw 'git config could not remove the hook.aisy-observability section' }
        Write-Output 'Removed the Git config hook for new worktrees'
    }
    $hook = Join-Path $commonDirectory 'hooks\post-checkout'
    if (Test-OurHookFile $hook) {
        Backup-File $hook
        [IO.File]::Delete($hook)
        Write-Output "Removed the Git hook for new worktrees: $hook"
    } elseif ([IO.File]::Exists($hook) -and [IO.File]::ReadAllText($hook).Contains('# aisy-observability post-checkout')) {
        Write-Output "WARNING: $hook was changed by someone else; it was left as it is"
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

# A linked worktree with a .codex folder still gets Codex capture from the main checkout.
function Test-HarmlessCodexSkip([string] $Name, $Tree) {
    return $Name -eq 'codex' -and -not $Tree.IsMain -and -not $Tree.Problem -and
        (Test-Path -LiteralPath (Join-Path $Tree.Path '.codex') -PathType Container)
}

# Keeps the hooks files out of Git, in this clone only.
function Add-ExcludeLines([string[]] $Files) {
    $excludePath = Join-Path $commonDirectory 'info\exclude'
    $original = if ([IO.File]::Exists($excludePath)) { [IO.File]::ReadAllText($excludePath) } else { '' }
    $lines = @($original -split "`r?`n")
    $missing = @($Files | ForEach-Object { "/$_" } | Where-Object { $lines -cnotcontains $_ })
    if (-not $missing.Count) { return }
    $addition = ($missing -join "`n") + "`n"
    if ($original -and -not $original.EndsWith("`n")) { $addition = "`n$addition" }
    [byte[]] $bytes = @(if ([IO.File]::Exists($excludePath)) { [IO.File]::ReadAllBytes($excludePath) }) + $encoding.GetBytes($addition)
    Save-File $excludePath $bytes
}

# Why a hooks file in a worktree would show up in Git, if it would.
function Get-UnignoredReason([string] $Path, [string] $Relative) {
    if ((Invoke-Git @('-C', $Path, 'check-ignore', '-q', '--', $Relative)).Code -eq 0) { return }
    $rule = (Invoke-Git @('-C', $Path, 'check-ignore', '-v', '--no-index', '--', $Relative)).Lines -join ' '
    return "Git does not ignore $Relative there. Rule that applies: $rule"
}

# The hooks files Enable writes for a runtime and the worktrees it leaves out. Reason: why the whole clone
# is skipped. Codex uses the hooks of the main checkout in every worktree, so that one decides for it.
function Get-RuntimeTargets([string] $Name, $Worktrees) {
    $plan = @{ Targets = @(); Skipped = @(); Reason = $null }
    if ($Name -eq 'codex') {
        if (-not @($Worktrees | Where-Object { $_.IsMain }).Count) {
            $plan.Reason = 'the repository is bare, and Codex is not verified with one'
        } elseif ($installedScript -match '["%]') {
            $plan.Reason = "the repository path contains a character that cmd.exe would expand: $installedScript"
        }
        if ($plan.Reason) { return $plan }
    }
    $relative = $hooksFiles[$Name]
    foreach ($tree in $Worktrees) {
        $reason = Get-BlockReason $Name $tree
        $document = $null
        if (-not $reason) {
            try { $document = Read-HooksDocument (Join-Path $tree.Path $relative) }
            catch { $reason = "$relative cannot be merged: $($_.Exception.Message)" }
        }
        if (-not $reason) { $plan.Targets += @{ Name = $Name; Tree = $tree; Document = $document }; continue }
        if ($Name -eq 'codex' -and $tree.IsMain) { $plan.Reason = $reason; return $plan }
        $harmless = Test-HarmlessCodexSkip $Name $tree
        if ($harmless) { $reason = "$reason (Codex uses the main checkout's hooks there)" }
        $plan.Skipped += @{ Path = $tree.Path; Reason = $reason; Failed = -not $harmless }
    }
    return $plan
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
    try { $config = Read-Config } catch { throw "$($_.Exception.Message). Nothing was written." }

    $worktrees = @(Get-Worktrees)
    Write-MissingLocked
    $targets = @()
    foreach ($name in $runtimes) {
        $plan = Get-RuntimeTargets $name $worktrees
        if ($plan.Reason) {
            $script:skipped = $true
            Write-Output "$name`: skipped -- $($plan.Reason)"
            continue
        }
        foreach ($item in $plan.Skipped) {
            if ($item.Failed) { $script:skipped = $true }
            Write-Output "$name`: skipped in $($item.Path) -- $($item.Reason)"
        }
        $targets += $plan.Targets
    }
    if (-not $targets.Count) { Write-Output 'Nothing was written.'; return }
    $names = @($runtimes | Where-Object { $name = $_; @($targets | Where-Object { $_.Name -eq $name }).Count })

    Add-ExcludeLines @($names | ForEach-Object { $hooksFiles[$_] })
    # A rule of a worktree's own .gitignore can still un-ignore the file: that worktree is left out.
    $kept = @()
    $dropped = @{}
    foreach ($target in $targets) {
        $name = $target.Name
        if ($dropped[$name]) { continue }
        $reason = Get-UnignoredReason $target.Tree.Path $hooksFiles[$name]
        if (-not $reason) { $kept += $target; continue }
        if ($name -eq 'codex' -and $target.Tree.IsMain) {
            $dropped[$name] = $script:skipped = $true
            Write-Output "$name`: skipped -- $reason"
            continue
        }
        if (Test-HarmlessCodexSkip $name $target.Tree) { $reason = "$reason (Codex uses the main checkout's hooks there)" }
        else { $script:skipped = $true }
        Write-Output "$name`: skipped in $($target.Tree.Path) -- $reason"
    }
    $targets = $kept
    if (-not $targets.Count) {
        Restore-Files
        Write-Output 'Nothing was written.'
        return
    }
    $names = @($names | Where-Object { $name = $_; @($targets | Where-Object { $_.Name -eq $name }).Count })

    foreach ($pair in @(@($installedScript, [IO.File]::ReadAllBytes($source)),
            @($installedInstaller, [IO.File]::ReadAllBytes($PSCommandPath)),
            @($installedCheckout, $encoding.GetBytes($checkoutScript)))) {
        if (-not [IO.File]::Exists($pair[0]) -or
            [Convert]::ToBase64String([IO.File]::ReadAllBytes($pair[0])) -cne [Convert]::ToBase64String($pair[1])) {
            Save-File $pair[0] $pair[1]
        }
    }

    # Before the hooks: the check below goes through the writer, which reads this file.
    $before = if ($config) { Format-Json $config }
    if (-not $config) { $config = Read-Json $defaultConfig }
    $enabled = Find-Member $config 'enabled'
    if (-not $enabled) { [void] (Add-JsonMember $config 'enabled' (Read-Json 'true')) }
    elseif ($enabled.value.raw -cne 'true') { $enabled.value = Read-Json 'true' }
    Initialize-Runtimes $config $worktrees
    $listed = @(Get-Runtimes $config)
    Set-Runtimes $config @($listed + @($names | Where-Object { $listed -cnotcontains $_ }))
    if ((Format-Json $config) -cne $before) { Save-Json $configPath $config }

    # Enable covers the whole clone: no worktree stays excluded.
    foreach ($state in @(Get-StateDirectories)) {
        foreach ($name in $runtimes) {
            if (Test-PlainState $state "off.$name") { Remove-StateFile (Join-Path $state "off.$name"); continue }
            $script:skipped = $true
            Write-Output "$name`: exclusion not cleared, $state goes through a symbolic link or junction"
        }
    }

    # Check every command before registering any of them.
    foreach ($name in $names) { Test-HookCommand $name }

    $updated = @{ claude = 0; codex = 0 }
    foreach ($target in $targets) {
        if (Add-OurHooks $target.Document $target.Name) {
            Save-Json (Join-Path $target.Tree.Path $hooksFiles[$target.Name]) $target.Document
            $updated[$target.Name]++
        }
    }
    foreach ($tree in $worktrees) {
        if ($tree.Problem) { continue }
        if (-not (Test-PlainState $tree.State 'checked')) {
            $script:skipped = $true
            Write-Output "Not marked as checked, $($tree.State) goes through a symbolic link or junction"
            continue
        }
        $checked = Join-Path $tree.State 'checked'
        if (-not [IO.File]::Exists($checked)) { Save-File $checked ([byte[]]::new(0)) }
    }
    $inheritance = Install-InheritanceHook

    foreach ($name in $names) {
        $count = @($targets | Where-Object { $_.Name -eq $name }).Count
        $noun = if ($count -eq 1) { 'worktree' } else { 'worktrees' }
        Write-Output "$name`: enabled in $count $noun ($($updated[$name]) updated, $($count - $updated[$name]) unchanged)"
    }
    if ($inheritance) { Write-Output "WARNING: new worktrees will not inherit capture -- $inheritance" }
    Write-Output "Script, config and logs: $installDirectory"
}

# --- Repair -----------------------------------------------------------------------------------------
# Prepares the current worktree for the runtimes the clone records. It turns nothing on, clears no exclusion
# and touches no other worktree. It works with capture paused too: the hooks stay idle until it resumes.

function Invoke-Repair {
    $state = Get-StateDirectory $root
    try {
        $config = Read-Config
        if (-not $config) { return }
        if (-not (Find-Member $config 'runtimes')) {
            Write-Output 'aisy observability: the config does not record the runtimes: run Enable'
            return
        }
        $listed = @(Get-Runtimes $config)
        $gitDirectory = (Invoke-Git @('-C', $root, 'rev-parse', '--path-format=absolute', '--git-dir')).Lines[0]
        $tree = @{ Path = $root; IsMain = [IO.Path]::GetFullPath($gitDirectory) -eq $commonDirectory; Problem = $null }
        $written = @()
        foreach ($name in @(@('claude', 'codex') | Where-Object { $listed -ccontains $_ })) {
            $relative = $hooksFiles[$name]
            $path = Join-Path $root $relative
            $reason = Get-BlockReason $name $tree
            if (-not $reason) {
                try { $document = Read-HooksDocument $path }
                catch { $reason = "$relative cannot be merged: $($_.Exception.Message)" }
            }
            if (-not $reason) {
                Add-ExcludeLines @($relative)
                $reason = Get-UnignoredReason $root $relative
            }
            if ($reason) {
                if (Test-HarmlessCodexSkip $name $tree) { $reason = "$reason (Codex uses the main checkout's hooks there)" }
                Write-Output "$name`: skipped in $root -- $reason"
                continue
            }
            if (Add-OurHooks $document $name) {
                Save-Json $path $document
                $written += $name
            }
        }
        if ($written.Count) {
            Write-Output "aisy observability: capture set up for this worktree ($($written -join ', '))"
        }
    } finally {
        # Also after a failure, so that it is not repeated on every checkout. Not backed up, so it stays.
        if ($state -and (Test-PlainState $state 'checked')) {
            [void] [IO.Directory]::CreateDirectory($state)
            [IO.File]::WriteAllBytes((Join-Path $state 'checked'), [byte[]]::new(0))
        }
    }
}

# --- Installed writer -------------------------------------------------------------------------------
# A writer installed by an older version ignores the off marks and "runtimes": while it stays, capture
# cannot be called off.

# Why the installed writer is not the copy next to this script. Nothing if it is.
function Get-WriterProblem {
    if (-not [IO.File]::Exists($installedScript)) { return 'the installed writer is missing: run Enable' }
    $source = Join-Path $PSScriptRoot 'Observe.ps1'
    if (-not [IO.File]::Exists($source)) {
        return 'the installed writer cannot be checked without Observe.ps1 next to this script: run Enable'
    }
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($source)) -cne
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($installedScript))) {
        return 'the installed writer is outdated: run Enable'
    }
}

# Replaces an outdated installed writer with the copy next to this script. Failure: why it is still outdated.
function Update-Writer {
    $result = @{ Updated = $false; Failure = $null }
    # Without a config or a writer nothing is recorded.
    if (-not [IO.File]::Exists($configPath) -or -not [IO.File]::Exists($installedScript) -or
        -not (Get-WriterProblem)) { return $result }
    $source = Join-Path $PSScriptRoot 'Observe.ps1'
    if (-not [IO.File]::Exists($source)) {
        $result.Failure = 'Observe.ps1 is not next to this script, so the installed writer cannot be checked'
        return $result
    }
    try {
        Save-File $installedScript ([IO.File]::ReadAllBytes($source))
        $result.Updated = $true
    } catch {
        $result.Failure = "the installed writer is outdated and could not be replaced: $($_.Exception.Message)"
        # The failed write may have left it truncated.
        try {
            $previous = $script:backups[$installedScript]
            if ($null -ne $previous -and [Convert]::ToBase64String([IO.File]::ReadAllBytes($installedScript)) -cne
                [Convert]::ToBase64String($previous)) {
                [IO.File]::WriteAllBytes($installedScript, $previous)
            }
        } catch { $result.Failure = "$($result.Failure). It could not be restored either" }
    }
    return $result
}

# --- Disable and Remove -----------------------------------------------------------------------------

function Get-WorktreesUsingScript($Worktrees) {
    $paths = @(foreach ($line in (Invoke-Git @('-C', $root, 'worktree', 'list', '--porcelain')).Lines) {
        if ($line -match '^worktree (.+)$') { [IO.Path]::GetFullPath($Matches[1]) }
    })
    # The list above can name the Git directory instead of the main checkout.
    $paths += @($Worktrees | ForEach-Object { $_.Path })
    foreach ($path in ($paths | Sort-Object -Unique)) {
        foreach ($relative in $hooksFiles.Values) {
            if (Test-ReferencesScript (Join-Path $path $relative)) { $path; break }
        }
    }
}

function Remove-StateFile([string] $Path) {
    if (-not [IO.File]::Exists($Path)) { return }
    Backup-File $Path
    [IO.File]::Delete($Path)
}

# Stops capture in the current worktree only. The hooks stay; the writer honours the mark.
function Disable-Worktree {
    try { $config = Read-Config } catch { throw "$($_.Exception.Message). Nothing was written." }
    $listed = @()
    $writer = @{ Updated = $false }
    if ($config) {
        $writer = Update-Writer
        if ($writer.Failure) { throw "$($writer.Failure). Capture may still be recording: run Enable. Nothing was written." }
        if ($writer.Updated) { Write-Output "Updated the installed writer: $installedScript" }
        # In memory only: this action does not write the config.
        Initialize-Runtimes $config @(Get-Worktrees)
        $listed = @(Get-Runtimes $config)
    }
    $state = Get-StateDirectory $root
    if (-not $state) { throw 'Git cannot read this worktree. Nothing was written.' }
    foreach ($name in $runtimes) {
        if ($listed -cnotcontains $name) {
            $note = if (-not $writer.Updated) { '; nothing written' }
            Write-Output "$name`: capture is already off in the whole clone$note"
            continue
        }
        $mark = Join-Path $state "off.$name"
        foreach ($path in @((Split-Path -Parent $state), $state, $mark)) {
            if (-not (Test-PlainPath $path)) { throw "$path is a symbolic link or junction. Nothing was written." }
        }
        Save-File $mark ([byte[]]::new(0))
        Write-Output "$name`: capture is off for sessions started in $root"
        if (-not (Test-CaptureEnabled $config)) {
            Write-Output "$name`: capture is paused in the clone; this worktree stays excluded when it resumes"
        }
    }
}

function Disable-Observability {
    $worktrees = @(Get-Worktrees)
    Write-MissingLocked

    # The config first: the writer stops recording even where a hook cannot be removed.
    $config = $null
    $broken = $false
    try { $config = Read-Config }
    catch {
        $script:skipped = $broken = $true
        Write-Output "WARNING: $($_.Exception.Message); it was left as it is"
    }
    if ($config) {
        $original = Format-Json $config
        Initialize-Runtimes $config $worktrees
        Set-Runtimes $config @(Get-Runtimes $config | Where-Object { $runtimes -cnotcontains $_ })
        if ((Format-Json $config) -cne $original) { Save-Json $configPath $config }
    }

    $blockedNames = @()
    foreach ($name in $runtimes) {
        $relative = $hooksFiles[$name]
        $removed = 0
        $blocked = $false
        foreach ($tree in $worktrees) {
            $path = Join-Path $tree.Path $relative
            if (-not $tree.Problem -and -not (Test-ReferencesScript $path)) { continue }
            $reason = Get-BlockReason $name $tree
            if (-not $reason) {
                try { $document = Read-HooksDocument $path }
                catch { $reason = "$relative cannot be edited safely: $($_.Exception.Message)" }
            }
            if ($reason) {
                $script:skipped = $blocked = $true
                Write-Output "$name`: skipped in $($tree.Path) -- $reason"
                continue
            }
            $result = Remove-OurHooks $document $name
            if (-not $result.Changed) { continue }
            Save-Json $path $document
            $removed++
            # Codex only reads the main checkout's file, so only there does trust matter.
            if ($name -eq 'codex' -and $tree.IsMain -and $result.Shifted) {
                Write-Output 'codex: some of your hooks moved up in their list, so Codex will ask you to trust them again'
            }
        }
        if ($removed) {
            $noun = if ($removed -eq 1) { 'worktree' } else { 'worktrees' }
            Write-Output "$name`: hooks removed from $relative in $removed $noun"
        } elseif (-not $blocked) {
            Write-Output "$name`: no toolkit hooks in $relative"
        }
        if ($blocked -and $config) { $blockedNames += $name }
    }

    # With no runtime left, a new worktree has nothing to inherit. An unreadable config does not say so.
    if (-not $broken -and -not ($config -and @(Get-Runtimes $config).Count)) { Uninstall-InheritanceHook }

    $inUse = @(Get-WorktreesUsingScript $worktrees)
    if ($inUse.Count) { Write-Output "Hooks that run the toolkit script remain in: $($inUse -join ', ')" }
    $listed = @(if ($config) { Get-Runtimes $config })
    # A worktree that could not be looked at may still have hooks that run the script.
    $unknown = @($worktrees | Where-Object { $_.Problem })
    if ($Action -eq 'Disable' -or $broken -or $inUse.Count -or $listed.Count -or $unknown.Count) {
        $writer = Update-Writer
        if ($writer.Updated) { Write-Output "Updated the installed writer: $installedScript" }
        if ($writer.Failure) {
            $script:skipped = $true
            Write-Output "WARNING: $($writer.Failure). Capture may still be recording: run Enable"
        } else {
            foreach ($name in $blockedNames) { Write-Output "$name`: capture is off anyway: config no longer lists $name" }
        }
        Write-Output "Kept script, config and logs: $installDirectory"
        return
    }
    foreach ($file in @($installedScript, $installedInstaller, $installedCheckout, $configPath)) {
        if ([IO.File]::Exists($file)) {
            Backup-File $file
            [IO.File]::Delete($file)
            Write-Output "Deleted $file"
        }
    }
    foreach ($state in @(Get-StateDirectories)) {
        # Only the files the toolkit writes there, and never through a link.
        if (-not (Test-PlainPath (Split-Path -Parent $state)) -or -not (Test-PlainPath $state)) { continue }
        foreach ($leaf in @('off.claude', 'off.codex', 'checked')) { Remove-StateFile (Join-Path $state $leaf) }
        if ((Test-Path -LiteralPath $state) -and -not (Get-ChildItem -LiteralPath $state -Force)) {
            [IO.Directory]::Delete($state)
        }
    }
    Write-Output "Logs, if any, were kept in: $(Join-Path $installDirectory 'logs')"
}

# --- Status -----------------------------------------------------------------------------------------
# Read-only: no backups, exclusions, folders or config initialisation.

# Missing: an event has no toolkit handler. Moved: a toolkit handler runs a script from another path.
function Get-HooksState($Document, [string] $Name) {
    $state = @{ Missing = $false; Moved = $false }
    $expected = $installedScript.Replace('\', '/')
    $hooks = Find-Member $Document 'hooks'
    foreach ($eventName in $events[$Name]) {
        $entry = if ($hooks) { Find-Member $hooks.value $eventName }
        $ours = @(if ($entry) {
            foreach ($group in $entry.value.items) {
                $handlers = Get-Handlers $group
                if ($handlers) { $handlers.value.items | Where-Object { Test-OurHandler $_ $Name } }
            }
        })
        if (-not $ours.Count) { $state.Missing = $true }
        foreach ($handler in $ours) {
            if ((Get-HandlerText $handler).IndexOf($expected, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $state.Moved = $true }
        }
    }
    return $state
}

# Why the hooks of a runtime do not capture in the current worktree. Nothing if they do. RepairIn is the
# worktree where Repair would add what is missing.
function Get-HooksProblem([string] $Name, $Current, $Worktrees) {
    # Codex reads the hooks of the main checkout in every worktree, so that file is the one that counts.
    $trees = @(if ($Name -eq 'codex') { $Worktrees | Where-Object { $_.IsMain } } else { $Current })
    $plan = Get-RuntimeTargets $Name $trees
    if (-not $plan.Targets.Count) {
        return @{ Reason = if ($plan.Reason) { $plan.Reason } else { $plan.Skipped[0].Reason } }
    }
    $target = $plan.Targets[0]
    $state = Get-HooksState $target.Document $Name
    $relative = $hooksFiles[$Name]
    $moved = "the hooks in $relative run a script from another path (was the repository moved?): run Enable"
    if ($Name -eq 'claude') {
        if ($state.Missing) { return @{ Reason = "hooks are missing in $relative"; RepairIn = $Current.Path } }
        if ($state.Moved) { return @{ Reason = $moved } }
        return
    }
    if ($state.Moved) { return @{ Reason = $moved } }
    if ($state.Missing) {
        return @{ Reason = "hooks are missing in $relative of the main checkout"; RepairIn = $target.Tree.Path }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Current.Path '.codex') -PathType Container)) {
        return @{ Reason = 'there is no .codex folder here, so Codex loads no hooks'; RepairIn = $Current.Path }
    }
}

# How new worktrees get their hooks: the Git config hook, a post-checkout file, or why neither is there.
function Get-InheritanceState {
    $configHooks = Test-GitHasConfigHooks
    $command = Get-LocalConfig 'hook.aisy-observability.command'
    if ($command) {
        $hookEvents = @((Get-LocalConfig 'hook.aisy-observability.event') -split "`n")
        if (-not (Test-OurHookCommand $command) -or $hookEvents -cnotcontains 'post-checkout') {
            return "changed by someone else -- $(Join-Path $commonDirectory 'config')"
        }
        if ($configHooks) {
            if ($command -ine (Get-CheckoutHookCommand)) { return 'not installed -- the repository moved: run Enable' }
            if (-not [IO.File]::Exists($installedCheckout)) { return "not installed -- $installedCheckout is missing" }
            return 'Git config hook (Git 2.54+)'
        }
    }
    $hook = Join-Path $commonDirectory 'hooks\post-checkout'
    $hooksPath = (Invoke-Git @('-C', $root, 'config', '--get', 'core.hooksPath')).Code -eq 0
    if (-not $configHooks -and -not $hooksPath -and (Test-Path -LiteralPath "$hook.exe")) {
        return "not installed -- $hook.exe is not the toolkit's and Git is older than 2.54: update Git and run Enable"
    }
    if ([IO.File]::Exists($hook) -and
        [IO.File]::ReadAllText($hook).Contains('# aisy-observability post-checkout')) {
        if (-not (Test-OurHookFile $hook)) { return "changed by someone else -- $hook" }
        if ($hooksPath) { return 'not installed -- core.hooksPath is set, so Git does not run the toolkit hook' }
        return "Git hook $hook"
    }
    if ($command) { return 'not installed -- the Git config hook needs Git 2.54 or later' }
    if (-not $configHooks -and $hooksPath) {
        return 'not installed -- core.hooksPath is set and Git is older than 2.54: update Git and run Enable'
    }
    if (-not $configHooks -and [IO.File]::Exists($hook)) {
        return "not installed -- $hook is not the toolkit's and Git is older than 2.54: update Git and run Enable"
    }
    return 'not installed -- this clone has no toolkit post-checkout hook'
}

function Show-Status {
    Write-Output "Data: $installDirectory"
    Write-Output "Config: $configPath"
    Write-Output "Logs: $(Join-Path $installDirectory 'logs')"
    Write-Output 'For tools: the output of "git rev-parse --path-format=absolute --git-common-dir" + /aisy/observability/'
    Write-Output '.git is hidden in Explorer: paste a path into its address bar.'

    $config = $null
    $broken = $null
    try { $config = Read-Config } catch { $broken = $_.Exception.Message }
    # Without "runtimes" the writer captures both, so they are evaluated the same way here.
    $recorded = $config -and (Find-Member $config 'runtimes')
    $listed = @(if ($recorded) { Get-Runtimes $config } elseif ($config) { 'claude', 'codex' })
    $enabled = $config -and (Test-CaptureEnabled $config)
    $active = @($listed | Where-Object { $_ -cin @('claude', 'codex') })
    # Without a config nothing is recorded, whatever writer is there.
    $writerProblem = if ([IO.File]::Exists($configPath)) { Get-WriterProblem }
    $clone = if (-not $active.Count) { if ($writerProblem) { 'unknown' } else { 'off' } } elseif ($enabled) { 'enabled' } else { 'paused' }
    $names = if ($config -and -not $recorded) { 'not recorded (run Enable)' }
        elseif ($active.Count) { $active -join ', ' } else { 'none' }
    Write-Output "Clone: $clone, runtimes: $names"
    if ($broken) { Write-Output "WARNING: $broken" }

    $state = Get-StateDirectory $root
    Write-Output "Worktree: $root"
    Write-Output "Worktree state: $state"

    $worktrees = @(Get-Worktrees)
    $gitDirectory = (Invoke-Git @('-C', $root, 'rev-parse', '--path-format=absolute', '--git-dir')).Lines[0]
    $current = @{ Path = $root; IsMain = [IO.Path]::GetFullPath($gitDirectory) -eq $commonDirectory; Problem = $null }
    foreach ($name in $runtimes) {
        if ($writerProblem) { Write-Output "$name`: $writerProblem"; continue }
        if ($active -cnotcontains $name) {
            $why = if ($broken) { 'the config cannot be read' } elseif (-not $config) { 'no config: run Enable' }
                else { '"runtimes" does not list it' }
            Write-Output "$name`: not capturing here -- off in the clone ($why)"
            continue
        }
        $problem = if ($state -and [IO.File]::Exists((Join-Path $state "off.$name"))) {
            @{ Reason = 'excluded with Disable -Worktree (Enable clears it)' }
        } else { Get-HooksProblem $name $current $worktrees }
        $line = if (-not $enabled) {
            "paused in the clone; $(if ($problem) { $problem.Reason } else { 'will capture here when "enabled" is true' })"
        } elseif ($problem) { "not capturing here -- $($problem.Reason)" }
        else { "capturing in sessions started at $root" }
        Write-Output "$name`: $line"
        if ($problem -and $problem.RepairIn) {
            # Repair does nothing without "runtimes", and needs the installed copy of this script.
            if ($recorded -and [IO.File]::Exists($installedInstaller)) {
                Write-Output "  To add them, run in $($problem.RepairIn):"
                Write-Output "  powershell -NoProfile -ExecutionPolicy RemoteSigned -File `"$installedInstaller`" -Action Repair"
            } else { Write-Output '  To add them, run Enable.' }
        }
    }
    Write-Output "Inheritance by new worktrees: $(Get-InheritanceState)"
}

# --- Main -------------------------------------------------------------------------------------------

$skipped = $false
$consoleEncoding = $null
if ($Worktree -and $Action -ne 'Disable') {
    Write-Output 'ERROR: -Worktree only goes with -Action Disable. Nothing was written.'
    exit 1
}
if (-not $Runtime -and $Action -notin @('Status', 'Repair')) {
    Write-Output "ERROR: -Action $Action needs -Runtime claude, codex or both. Nothing was written."
    exit 1
}
try {
    # Git prints paths as UTF-8.
    try { $consoleEncoding = [Console]::OutputEncoding; [Console]::OutputEncoding = $encoding } catch {}
    $topLevel = Invoke-Git @('rev-parse', '--show-toplevel')
    if ($topLevel.Code -ne 0 -or -not $topLevel.Lines.Count) {
        throw ('this is not a Git working tree: without Git there is no observability and there are no ' +
            'worktrees to run tasks in parallel. Nothing was written.')
    }
    $root = [IO.Path]::GetFullPath($topLevel.Lines[0])
    # Under the Git directory, so that no checkout can replace the script that the hooks run.
    # It is shared by every worktree of the clone.
    $commonDirectory = (Invoke-Git @('-C', $root, 'rev-parse', '--git-common-dir')).Lines[0]
    if (-not [IO.Path]::IsPathRooted($commonDirectory)) { $commonDirectory = Join-Path $root $commonDirectory }
    $commonDirectory = [IO.Path]::GetFullPath($commonDirectory)
    $installDirectory = Join-Path $commonDirectory 'aisy\observability'
    $installedScript = Join-Path $installDirectory 'Observe.ps1'
    $installedInstaller = Join-Path $installDirectory 'Set-Observability.ps1'
    $installedCheckout = Join-Path $installDirectory 'post-checkout'
    $configPath = Join-Path $installDirectory 'config.local.json'
    foreach ($path in @((Split-Path -Parent $installDirectory), $installDirectory, $installedScript,
            $installedInstaller, $installedCheckout, $configPath)) {
        if (-not (Test-PlainPath $path)) { throw "$path is a symbolic link or junction. Nothing was written." }
    }

    switch ($Action) {
        'Enable' { Enable-Observability }
        'Disable' { if ($Worktree) { Disable-Worktree } else { Disable-Observability } }
        'Remove' { Disable-Observability }
        'Status' { Show-Status }
        'Repair' { Invoke-Repair }
    }
} catch {
    if ($Action -eq 'Repair') {
        # One line: it shows up in the middle of the output of a Git command.
        if ($backups.Count) { Restore-Files }
        Write-Output "aisy observability: this worktree was not set up -- $($_.Exception.Message)"
    } else {
        Write-Output "ERROR: $($_.Exception.Message)"
        if ($backups.Count) {
            Restore-Files
            Write-Output 'The files changed by this run were restored.'
        }
        $skipped = $true
    }
} finally {
    if ($consoleEncoding) { try { [Console]::OutputEncoding = $consoleEncoding } catch {} }
}
if ($skipped -and $Action -ne 'Repair') { exit 1 }
exit 0
