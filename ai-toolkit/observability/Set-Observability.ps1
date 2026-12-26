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
# Report   prints local Markdown for the current clone, or -Repository "C:\one|D:\two" in argument order.
#          -From and -To are inclusive UTC dates (yyyy-MM-dd) or timestamps (yyyy-MM-ddTHH:mm:ss[.fffffff]Z).
# ClearHistory erases this clone's aggregates, retaining only a cutoff for existing sources.
# Consolidate archives verified plan work and invocation closures, or runs retention only without an ID.
# Repair   run by the Git hook (or by hand): adds the hooks of the recorded runtimes to the current worktree
#          only. Ignores -Runtime and always exits 0.
#
# Exit code 0: done for every requested runtime in every worktree. 1: a runtime or a worktree was skipped
# (the others are done), or the run failed and was undone.
param(
    [Parameter(Mandatory = $true)] [ValidateSet('Enable', 'Disable', 'Remove', 'Status', 'Repair', 'ClearHistory', 'Consolidate', 'Report')] [string] $Action,
    [ValidateSet('claude', 'codex', 'both')] [string] $Runtime,
    [ValidatePattern('^[a-f0-9]{32}\z')] [string] $InvocationId,
    [switch] $Worktree,
    [ValidateNotNullOrEmpty()] [string[]] $Repository,
    [ValidateNotNullOrEmpty()] [string] $From,
    [ValidateNotNullOrEmpty()] [string] $To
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
        } elseif ($line -cmatch '^HEAD ([a-f0-9]+)$') {
            $entries[$entries.Count - 1].Head = $Matches[1]
        } elseif ($line -cmatch '^branch refs/heads/(.+)$') {
            $entries[$entries.Count - 1].Branch = $Matches[1]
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

# --- Local evidence reader ---------------------------------------------------------------------------
# Read only. Output is a new projection, never a deserialized log, Markdown snippet, Git subject or path.
# IDs from native hooks are opaque even in old logs. Keep digests for joins and discard free-form labels.
$observationSkills = @('aisy-constitution', 'aisy-product-spec', 'aisy-tech-spec', 'aisy-roadmap',
    'aisy-new-issue', 'aisy-quick-fix', 'aisy-specify-feature', 'aisy-plan-feature', 'aisy-implement-feature',
    'aisy-clean-feature', 'aisy-ui-spec', 'aisy-clarify-uix', 'aisy-digest', 'aisy-clarify', 'aisy-for-dummies')
$objectId = '^[a-f0-9]{40}([a-f0-9]{24})?\z'
$digestId = '^[a-f0-9]{64}\z'
$signalId = '^[a-f0-9]{32}\z'
$planIdPattern = '^(?=.{1,40}\z)[0-9]{8}-[a-z0-9]+(-[a-z0-9]+)*\z'
$reasonPattern = '^(requirements|planning|implementation|verification|environment|unknown)\z'

function Get-ObservationHash([string] $Value) {
    $hasher = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($hasher.ComputeHash($encoding.GetBytes($Value)))).Replace('-', '').ToLowerInvariant() }
    finally { $hasher.Dispose() }
}

# Same identity as Observe.ps1. Neither a Git registration name nor a plan directory path is permanent.
function Get-ObservationDirectoryId([string] $Path) {
    $directory = Get-Item -LiteralPath $Path -Force
    if (-not $directory.PSIsContainer -or -not (Test-PlainPath $Path)) { throw 'unavailable origin' }
    return Get-ObservationHash ($directory.FullName.ToLowerInvariant() + '|' + $directory.CreationTimeUtc.Ticks)
}

function Test-ObservationPlanId($Value) {
    return $Value -is [string] -and $Value -cmatch $planIdPattern -and
        $Value -notmatch 'glpat-|(?:AKIA|ASIA)[A-Z0-9]{16}|xox[baprs]-|(?:^|-)sk-|sk-(?:proj-|ant-|srvacct-|or-v[0-9]+-|[a-z0-9]{16})'
}

function Read-ObservationEvent($Item) {
    if ($Item -isnot [Collections.IDictionary] -or $Item.schema_version -isnot [int] -or
        $Item.runtime -isnot [string] -or $Item.runtime -cnotin @('claude', 'codex') -or
        $Item.event -isnot [string] -or $Item.observed_at -isnot [string] -or
        $Item.observed_at -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,7})?Z\z') { return }
    $time = [DateTime]::Parse($Item.observed_at, [Globalization.CultureInfo]::InvariantCulture, 'RoundtripKind')
    $row = @{ observed_at = $time.ToString('o'); runtime = $Item.runtime; event = $Item.event; schema_version = $Item.schema_version }
    foreach ($key in 'session_id', 'execution_id', 'tool_call_id', 'agent_id') {
        if ($Item[$key] -is [string] -and $Item[$key] -cmatch '^[a-zA-Z0-9][a-zA-Z0-9._:-]{0,95}\z') {
            $row[$key] = Get-ObservationHash $Item[$key]
        }
    }
    if ($Item.schema_version -eq 1) {
        if ($row.event -cnotin $events[$row.runtime]) { return }
        if ($row.runtime -ceq 'claude' -and ($row.event -ceq 'UserPromptExpansion' -or
            ($row.event -ceq 'PostToolUse' -and $Item.tool -is [string] -and $Item.tool -ceq 'Skill')) -and
            $Item.skill -is [string] -and $Item.skill -cin $observationSkills) { $row.skill = $Item.skill }
        $keys = @()
        if ($row.runtime -ceq 'codex' -and $row.event -ceq 'PostModelRequest') {
            $keys = @('input_tokens','cached_input_tokens','cache_write_input_tokens','output_tokens','reasoning_output_tokens','total_tokens')
        } elseif ($row.runtime -ceq 'claude' -and $row.event -ceq 'PostToolUse' -and
            $Item.tool -is [string] -and $Item.tool -ceq 'Agent') {
            $row.agent_result = $true
            $keys = @('input_tokens','output_tokens','cache_creation_input_tokens','cache_read_input_tokens')
        }
        if ($Item.tokens -is [Collections.IDictionary]) {
            foreach ($key in $keys) {
                $n = $Item.tokens[$key]
                if (($n -is [int] -or $n -is [long]) -and $n -ge 0) {
                    if (-not $row.tokens) { $row.tokens = @{} }
                    $row.tokens[$key] = $n
                }
            }
        }
        $n = $Item.duration_ms
        if ($row.runtime -ceq 'claude' -and $row.event -cin @('PostToolUse','PostToolUseFailure') -and
            ($n -is [int] -or $n -is [long] -or $n -is [decimal] -or $n -is [double]) -and
            $n -ge 0 -and -not [double]::IsInfinity($n)) { $row.duration_ms = $n }
        if ($Item.outcome -is [string] -and $Item.outcome -cin @('completed','failed','cancelled')) {
            $row.technical_outcome = $Item.outcome
        }
        return $row
    }
    if ($Item.schema_version -ne 2 -or $Item.invocation_id -isnot [string] -or $Item.invocation_id -cnotmatch $signalId -or
        $Item.worktree_id -isnot [string] -or $Item.worktree_id -cnotmatch $digestId) { return }
    $row.invocation_id = $Item.invocation_id
    $row.worktree_id = $Item.worktree_id
    if ($row.event -ceq 'start') {
        if ($Item.skill -isnot [string] -or $Item.skill -cnotin $observationSkills) { return }
        $row.skill = $Item.skill
        if ($Item.skill_sha256 -is [string] -and $Item.skill_sha256 -cmatch $digestId) {
            $row.skill_sha256 = $Item.skill_sha256
            if ($Item.toolkit_version -is [string] -and $Item.toolkit_version -cmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\z') {
                $row.toolkit_version = $Item.toolkit_version
            }
        }
        if ($Item.parent_id -is [string] -and $Item.parent_id -cmatch $signalId) { $row.parent_id = $Item.parent_id }
    } elseif ($row.event -ceq 'end') {
        $proof = @{ completed = @('verified','goal_met'); partial = @('verified'); blocked = @('stop','intervention')
            abandoned = @('cancelled'); unknown = @() }
        if ($Item.outcome -isnot [string] -or $Item.outcome -cnotin $proof.Keys) { return }
        $row.outcome = $Item.outcome
        if ($row.outcome -cne 'unknown') {
            if ($Item.evidence -isnot [string] -or $Item.evidence -cnotin $proof[$row.outcome]) { return }
            $row.evidence = $Item.evidence
        }
    } elseif ($row.event -ceq 'activity') {
        if ($Item.activity -isnot [string] -or $Item.activity -cnotin @('selection','iteration','retry','clarification',
            'decision','intervention','resume','task','review','finding','correction','agent','tool','baseline','artifact','delivery')) { return }
        $row.activity = $Item.activity
        $patterns = @{ plan = $planIdPattern; task = '^T(0[1-9]|[1-9][0-9])\z'; commit = $objectId
            series_id = $digestId; artifact_id = $digestId; artifact_sha256 = $digestId
            source_invocation_id = $signalId; roadmap = '^[FP][0-9]{1,9}\.[0-9]{1,9}\z'; reason = $reasonPattern
            artifact = '^(plan|requirements|design|progress|product-spec|tech-spec|roadmap|ui-spec|document)\z' }
        foreach ($key in $patterns.Keys) {
            if (-not $Item.ContainsKey($key)) { continue }
            if ($Item[$key] -isnot [string] -or $Item[$key] -cnotmatch $patterns[$key]) { return }
            $row[$key] = $Item[$key]
        }
        if ($row.plan -and -not (Test-ObservationPlanId $row.plan)) { return }
        foreach ($key in 'batch','cycle','round','finding','exec','decision','issue','pr') {
            if (-not $Item.ContainsKey($key)) { continue }
            if ($Item[$key] -isnot [int] -or $Item[$key] -lt 1 -or ($key -eq 'exec' -and $Item[$key] -gt 9999)) { return }
            $row[$key] = $Item[$key]
        }
        $required = @{ task = 'task'; review = 'round'; finding = 'finding'; correction = 'finding'
            tool = 'tool_call_id'; agent = 'agent_id'; artifact = 'artifact_id'; baseline = 'artifact_id' }
        if ($required[$row.activity] -and -not $row[$required[$row.activity]]) { return }
        if ((($row.task -or $row.batch) -and -not $row.plan) -or ($row.cycle -and -not $row.batch) -or
            ($row.round -and -not $row.cycle) -or ($row.finding -and -not $row.round) -or
            ($row.exec -and (-not $row.task -or -not $row.series_id)) -or
            (($row.reason -or $row.source_invocation_id) -and $row.activity -notin @('finding','correction'))) { return }
        if ($row.activity -in @('baseline','artifact')) {
            if ($row.activity -eq 'baseline' -and $Item.absent -is [bool] -and $Item.absent) { $row.absent = $true }
            if (-not $row.artifact -or ([bool]$row.absent -eq [bool]$row.artifact_sha256)) { return }
        }
    } else { return }
    return $row
}

# Recheck the evidence retained across segments. A missing baseline cannot become a successful delivery.
function Test-ObservationDelivery($Call, $End, $LivePlans, $Batches) {
    if ($End.outcome -notin @('completed','partial')) { return $true }
    if ($End.outcome -eq 'completed' -and (($End.evidence -eq 'goal_met') -ne
        ($Call.skill -in @('aisy-for-dummies','aisy-digest')))) { return $false }
    $kind = @{'aisy-plan-feature' = 'plan'; 'aisy-specify-feature' = 'requirements'}[$Call.skill]
    if ($Call.skill -eq 'aisy-implement-feature') {
        if ($End.evidence -ne 'verified') { return $false }
        $partial = $End.outcome -eq 'partial'
        # The coordinator can select a plan in another worktree. Only its writer can deliver it.
        $selected = @{}
        $delivered = @{}
        $dispatched = @{}
        foreach ($item in $Call.activities) {
            if ($partial -and ($item.event -ne 'activity' -or -not $item.plan -or -not $item.worktree_id -or
                $item.linked -eq $false -or $item.invocation_id -cne $Call.invocation_id -or $item.runtime -cne $Call.runtime -or
                $item.observed_at -clt $Call.observed_at -or $item.observed_at -cgt $Call.closed_at)) { continue }
            if ($partial -and $item.activity -in @('task','artifact')) {
                if (-not $item.linked -or -not $item.task -or -not $item.batch -or ($item.exec -and -not $item.series_id) -or
                    -not $selected[$item.plan] -or $selected[$item.plan] -cge $item.observed_at) { continue }
                $key = "$($item.worktree_id)|$($item.plan)|$($item.batch)|$($item.task)|$($item.series_id)|$($item.exec)"
                if ($item.activity -eq 'task') { $dispatched[$key] = $item.observed_at; continue }
                # Git timestamps have second precision. The dispatch can share that second.
                if ($item.artifact -eq 'plan' -and $item.artifact_id -and $item.artifact_sha256 -and
                    $item.commit -and $item.outcome -eq 'completed' -and $item.closed_at -and
                    $dispatched[$key] -and $dispatched[$key] -clt $item.observed_at -and
                    $item.closed_at -cle $item.observed_at -and
                    $item.closed_at.Substring(0, 19) -cge $dispatched[$key].Substring(0, 19)) { return $true }
                continue
            }
            if ($item.activity -notin @('selection','delivery')) { continue }
            if (-not $item.plan -or $item.linked -eq $false) { return $false }
            if ($item.activity -eq 'selection') {
                $selected[$item.plan] = $item.observed_at
                $delivered.Remove($item.plan)
            } else {
                if (-not $item.linked -or -not $item.commit -or -not $selected[$item.plan] -or
                    $selected[$item.plan] -cge $item.observed_at) {
                    if ($partial) { continue }
                    return $false
                }
                # Recheck archived deliveries only in their original, still authoritative worktree.
                # A partial can still have independent proof from another plan or a completed task.
                if ($LivePlans) {
                    $plan = $LivePlans["$($item.worktree_id)|$($item.plan)"]
                    if ($plan -and -not (Test-ImplementationDelivery $plan $item.commit $Batches)) {
                        if ($partial) { continue }
                        return $false
                    }
                }
                $delivered[$item.plan] = $true
            }
        }
        if ($partial) { return $delivered.Count -gt 0 -and $delivered.Count -lt $selected.Count }
        return $selected.Count -gt 0 -and $selected.Count -eq $delivered.Count
    }
    if (-not $kind) { return $true }
    $selected = @{}
    $before = @{}
    $verified = @{}
    $delivered = @{}
    foreach ($item in $Call.activities) {
        $plan = $item.plan
        if (-not $plan) { continue }
        $key = "$($item.worktree_id)|$plan|$($item.artifact_id)"
        if ($item.activity -eq 'selection' -and -not $selected[$plan]) { $selected[$plan] = $item.observed_at }
        if ($item.artifact -eq $kind -and $selected[$plan] -and $selected[$plan] -clt $item.observed_at) {
            if ($item.activity -eq 'baseline' -and -not $before[$key]) { $before[$key] = $item }
            if ($item.activity -eq 'artifact' -and $before[$key] -and $before[$key].observed_at -clt $item.observed_at -and ($before[$key].absent -or
                ($kind -eq 'plan' -and $before[$key].artifact_sha256 -cne $item.artifact_sha256))) {
                $verified[$plan] = $item.observed_at
            }
        }
        if ($item.activity -eq 'delivery') { $delivered[$plan] = [bool]$verified[$plan] -and $verified[$plan] -clt $item.observed_at }
    }
    return $delivered.Count -gt 0 -and $false -notin $delivered.Values -and
        ($kind -ne 'plan' -or $selected.Count -eq 1) -and ($End.outcome -ne 'completed' -or $selected.Count -eq $delivered.Count)
}

function Read-ObservationLogs($Data, $Serializer, [string] $Directory) {
    $groups = @{}
    if (-not [IO.Directory]::Exists($Directory)) { return }
    foreach ($segment in Get-ChildItem -LiteralPath $Directory -Filter '*.jsonl' -File) {
        if ($segment.Name -cnotmatch '^[a-f0-9]{64}\.(current|[a-f0-9]{32})\.jsonl\z' -or
            -not (Test-PlainPath $segment.FullName)) { $Data.Coverage.unreadable++; continue }
        # A summary can overlap another invocation's append or rotation. Do not block either.
        $reader = $null
        try {
            $stream = [IO.File]::Open($segment.FullName, 'Open', 'Read', 'ReadWrite,Delete')
            $reader = [IO.StreamReader]::new($stream, $encoding)
            while ($null -ne ($line = $reader.ReadLine())) {
                try { $item = Read-ObservationEvent ($Serializer.DeserializeObject($line)) }
                catch { $item = $null }
                if (-not $item) { $Data.Coverage.invalid_event++; continue }
                $id = $item.invocation_id
                if (-not $id) { $Data.Hooks.Add($item); continue }
                if (-not $groups[$id]) { $groups[$id] = [Collections.Generic.List[object]]::new() }
                $groups[$id].Add($item)
            }
        } catch { $Data.Coverage.unreadable++ }
        finally { if ($reader) { $reader.Dispose() } }
    }
    foreach ($id in $groups.Keys) {
        $starts = @($groups[$id] | Where-Object { $_.event -eq 'start' })
        if ($starts.Count -ne 1) { $Data.Coverage.unpaired++; continue }
        $call = $starts[0]
        $call.outcome = 'unknown'
        $call.activities = [Collections.Generic.List[object]]::new()
        $ends = @($groups[$id] | Where-Object { $_.event -eq 'end' })
        $end = $ends[0]
        if ($ends.Count -ne 1 -or $end.runtime -cne $call.runtime -or $end.worktree_id -cne $call.worktree_id -or
            $end.observed_at -clt $call.observed_at) {
            if ($ends.Count) { $Data.Coverage.unpaired++ }
            $end = $null
        }
        foreach ($item in ($groups[$id] | Sort-Object { $_.observed_at })) {
            if ($item.event -ne 'activity') { continue }
            if ($item.runtime -cne $call.runtime -or $item.observed_at -clt $call.observed_at -or
                ($end -and $item.observed_at -cgt $end.observed_at)) { $Data.Coverage.unpaired++; continue }
            $call.activities.Add($item)
        }
        if ($end) {
            $call.closed_at = $end.observed_at
            $call.duration_ms = ([DateTimeOffset]::Parse($call.closed_at) - [DateTimeOffset]::Parse($call.observed_at)).TotalMilliseconds
            $call.end = $end
        }
        $Data.Invocations.Add($call)
    }
}

# Read paths literally from one worktree or from one pinned Git revision. No shell, filters or textconv.
function Read-PlanFile($Source, [string] $File) {
    $relative = "$($Source.folder)/$File.md"
    if ($Source.path) {
        $path = Join-Path $Source.path $relative
        if (-not (Test-PlainPath $path)) { throw 'unsafe plan file' }
        if ([IO.File]::Exists($path)) { return [IO.File]::ReadAllText($path).Replace("`r`n", "`n").TrimEnd("`n") }
    } elseif ($Source.head) {
        $result = Invoke-Git @('-C', $root, '--no-replace-objects', 'show', "$($Source.head):$relative")
        if ($result.Code -eq 0) { return ($result.Lines -join "`n").TrimStart([char]0xFEFF).TrimEnd("`n") }
    }
}

function Read-PlanHeader([string] $Text, [string] $Folder) {
    $parts = $Text -split '(?m)^---$', 3
    if ($parts.Length -ne 3 -or $parts[0] -or $parts[1] -cnotmatch '(?m)^aisy_plan: 1$') { return }
    $fields = @{}
    foreach ($line in ($parts[1].Trim() -split "`n")) {
        if ($line -cnotmatch '^([a-z_]+): (.+)$' -or $fields.ContainsKey($Matches[1])) { return }
        $fields[$Matches[1]] = $Matches[2]
    }
    if (-not (Test-ObservationPlanId $fields.id) -or $fields.requirements -cne "$Folder/requirements.md" -or
        $fields.branch -cnotmatch '^[a-zA-Z0-9_][a-zA-Z0-9_./-]*\z' -or $fields.branch.Contains('..') -or
        -not $fields.title -or $fields.issue -cnotmatch '^(null|[1-9][0-9]*)$' -or
        $fields.roadmap -cnotmatch '^(null|[FP][0-9]+\.[0-9]+)$' -or -not $fields.depends_on) { return }
    return @{ id = $fields.id; branch = $fields.branch; folder = $Folder }
}

function Read-PlanTasks([string] $Text, $Source) {
    $header = Read-PlanHeader $Text $Source.folder
    if ($header.id -cne $Source.id -or $header.branch -cne $Source.branch) { throw 'plan identity mismatch' }
    $tasks = @{}
    $batches = @{}
    $batch = 0
    $task = $null
    foreach ($line in ($Text -split "`n")) {
        if ($task -and $line -cmatch '^  - (Check|Evidence|Reason): (\S.{0,299})$') {
            if ($task.ContainsKey($Matches[1])) { throw 'duplicate task field' }
            $task[$Matches[1]] = $true
            $task.block += "`n$line"
            continue
        }
        $task = $null
        if ($line.StartsWith('## ')) {
            $batch = 0
            if ($line -cmatch '^## \S+ ([0-9]+) \xB7 .{1,80}$') {
                $batch = [int]$Matches[1]
                if ($batch -ne $batches.Count + 1) { throw 'invalid batch order' }
                $batches[$batch] = @()
            }
        } elseif ($line -cmatch '^- \[( |x|X|blocked|-)\] (T[0-9]{2}) \xB7 (?:@([a-z0-9][a-z0-9-]*) \xB7 )?([^:]{1,80}): .{1,500}$') {
            $id = $Matches[2]
            if (-not $batch -or $tasks[$id] -or $id -eq 'T00') { throw 'invalid task identity' }
            $task = @{ task = $id; batch = $batch; title = $Matches[4]; state = $Matches[1].ToLowerInvariant(); block = $line
                human = $Matches[3] -ceq 'human' }
            $tasks[$id] = $task
            $batches[$batch] += $id
        } elseif ($line -cmatch '^- \[[^]]*\] T[0-9]+(\s|$)') { throw 'invalid task' }
    }
    foreach ($task in $tasks.Values) {
        if (($task.state -eq 'x' -and -not $task.Evidence) -or ($task.state -in @('-','blocked') -and -not $task.Reason)) {
            throw 'missing task evidence'
        }
    }
    if (-not $tasks.Count) { throw 'empty plan' }
    return @{ tasks = $tasks; batches = $batches }
}

# Recover only identity from the exact file's first-parent history. A deletion, new
# addition or type change ends the current file's history even if the path was reused.
function Read-PlanOriginHeader($Tree, [string] $Folder) {
    if (-not $Tree.Branch -or -not $Tree.Head) { return }
    $history = Invoke-Git @('-C', $Tree.Path, '--no-replace-objects', '--literal-pathspecs', 'log',
        '--first-parent', '--full-history', '--diff-merges=first-parent', '--no-renames',
        '--name-status', '--format=%H', $Tree.Head, '--', "$Folder/plan.md")
    if ($history.Code) { return }
    $copy = @{ folder = $Folder }
    foreach ($line in $history.Lines) {
        if (-not $line) { continue }
        if ($line -cmatch '^(?:[a-f0-9]{40}|[a-f0-9]{64})$') {
            $copy.head = $line
            continue
        }
        if (-not $copy.head -or $line -cnotmatch '^([AM])\t') { return }
        $change = $Matches[1]
        $header = Read-PlanHeader (Read-PlanFile $copy 'plan') $Folder
        if ($header) {
            if ($header.branch -ceq $Tree.Branch) { return $header }
            return
        }
        if ($change -eq 'A') { return }
    }
}

# Resolve exactly one source per ID. An invalid preferred copy must never be replaced with a stale one.
function Get-ObservationPlans($Trees, $Coverage, $Focus, $LivePlans) {
    $candidates = @{}
    foreach ($tree in $Trees) {
        $specs = Join-Path $tree.Path 'specs'
        if (-not [IO.Directory]::Exists($specs) -or -not (Test-PlainPath $specs)) { continue }
        foreach ($dir in Get-ChildItem -LiteralPath $specs -Directory) {
            if (-not (Test-PlainPath $dir.FullName) -or -not [IO.File]::Exists((Join-Path $dir.FullName 'plan.md'))) { continue }
            $copy = @{ path = $tree.Path; folder = "specs/$($dir.Name)" }
            try { $header = Read-PlanHeader (Read-PlanFile $copy 'plan') $copy.folder } catch { $header = $null }
            if (-not $header) {
                $header = Read-PlanOriginHeader $tree $copy.folder
                if (-not $header) { $Coverage.invalid_plan++; continue }
            }
            if ($Focus -and -not $Focus.ContainsKey($header.id)) { continue }
            if (-not $candidates[$header.id]) { $candidates[$header.id] = @{} }
            $candidates[$header.id]["$($header.folder)|$($header.branch)"] = $header
        }
    }
    foreach ($id in $candidates.Keys) {
        $source = $null
        try {
            if ($candidates[$id].Count -ne 1) { throw 'ambiguous plan' }
            $source = @($candidates[$id].Values)[0]
            $declared = @($Trees | Where-Object { $_.Branch -ceq $source.branch })
            if ($declared.Count -gt 1) { throw 'ambiguous branch' }
            if ($declared.Count) {
                $tree = $declared[0]
                $source.source = 'worktree'
                $source.head = $tree.Head
            } else {
                $ref = Invoke-Git @('-C', $root, 'show-ref', '--verify', '--hash', "refs/heads/$($source.branch)")
                if ($ref.Code -eq 0) {
                    $source.source = 'branch'
                    $source.head = $ref.Lines[0]
                    $tree = $null
                } else {
                    $tree = $Trees | Where-Object { $_.IsMain }
                    if (-not $tree) { throw 'no main copy' }
                    $source.source = 'main'
                }
            }
            if ($tree) {
                $source.path = $tree.Path
                $source.worktree_id = $tree.Id
                if (-not (Test-PlainPath (Join-Path $tree.Path 'specs')) -or
                    -not (Test-PlainPath (Join-Path $tree.Path $source.folder))) { throw 'unsafe plan directory' }
            }
            $source.text = Read-PlanFile $source 'plan'
            $source.requirements = Read-PlanFile $source 'requirements'
            if (-not $source.requirements) { throw 'missing requirements' }
            $parsed = Read-PlanTasks $source.text $source
            $source.tasks = $parsed.tasks
            $source.batches = $parsed.batches
            $source.progress = Read-PlanFile $source 'progress'
            $source.results = @{}
            $source
        } catch {
            $Coverage.invalid_plan++
            if ($source) { $source.invalid_plan = $true }
        }
        if ($null -ne $LivePlans -and $source.source -eq 'worktree') {
            # Include the source identity even when its plan failed validation.
            $LivePlans["$($source.worktree_id)|$($source.id)"] = $source
        }
    }
}

# D2. Verify a result against the block at that revision, not the current checkbox. The commit
# must actually have changed the identified block. An ordinary mention of a task cannot close it.
function Get-TaskResult($Plan, [string] $Baseline, [string] $Task, [string] $Expected) {
    if (-not $Plan.head -or $Plan.head -ceq $Baseline) { return }
    $key = "$Baseline|$Task|$Expected"
    if ($Plan.results.ContainsKey($key)) { return $Plan.results[$key] }
    $Plan.results[$key] = $null
    if ((Invoke-Git @('-C', $root, '--no-replace-objects', 'merge-base', '--is-ancestor', $Baseline, $Plan.head)).Code) { return }
    $path = "$($Plan.folder)/plan.md"
    $log = Invoke-Git @('-C', $root, '--no-replace-objects', '--literal-pathspecs', 'log', '--full-history',
        '--ancestry-path', '--reverse', '--format=%H%x09%P%x09%ct%x09%s', "$Baseline..$($Plan.head)", '--', $path)
    foreach ($line in $log.Lines) {
        $parts = $line -split "`t", 4
        if (($Expected -and $parts[0] -cne $Expected) -or $parts[1] -cnotmatch $objectId -or $parts[3] -cnotmatch "^[^: ]+: $($Plan.id) $Task (.+)$") { continue }
        $subject = $Matches[1]
        try {
            $copy = @{ folder = $Plan.folder; head = $parts[0] }
            $after = (Read-PlanTasks (Read-PlanFile $copy 'plan') $Plan).tasks[$Task]
            $copy.head = $parts[1]
            $before = (Read-PlanTasks (Read-PlanFile $copy 'plan') $Plan).tasks[$Task]
            $title = $after.title -creplace '#([0-9]+)', 'issue $1'
            if (-not $before -or $before.title -cne $after.title -or $before.block -ceq $after.block -or
                $after.state -notin @('x','blocked') -or $subject -cnotin @($title, ($title -creplace '[$\x60"]',''))) { continue }
            $Plan.results[$key] = @{ commit = $parts[0]; closed_at = [DateTimeOffset]::FromUnixTimeSeconds($parts[2]).UtcDateTime.ToString('o')
                outcome = if ($after.state -eq 'x') { 'completed' } else { 'blocked' } }
            return $Plan.results[$key]
        } catch { continue }
    }
}

function Read-ExecutionFile($File, $Plan, $Serializer) {
    if ($File.Name -cnotmatch '^([0-9]{4})-(start|end)\.json\z' -or -not (Test-PlainPath $File.FullName)) { return }
    $ordinal = [int]$Matches[1]
    $kind = $Matches[2]
    $item = $Serializer.DeserializeObject([IO.File]::ReadAllText($File.FullName))
    if ($item -isnot [Collections.IDictionary] -or $item.aisy_execution -isnot [int] -or $item.aisy_execution -ne 1 -or
        $item.kind -isnot [string] -or $item.kind -cne 'task' -or $item.event -isnot [string] -or $item.event -cne $kind -or
        $item.plan -isnot [string] -or $item.plan -cne $Plan.id -or $item.exec -isnot [int] -or $item.exec -ne $ordinal -or
        -not $ordinal -or $item.task -isnot [string] -or $item.task -cnotmatch '^T[0-9]{2}\z' -or -not $Plan.tasks[$item.task]) { return }
    $row = @{ plan = $Plan.id; exec = $ordinal; task = $item.task; observed_at = $File.LastWriteTimeUtc.ToString('o') }
    if ($kind -eq 'start') {
        if ($item.baseline -isnot [string] -or $item.baseline -cnotmatch $objectId -or
            $item.ContainsKey('outcome') -or $item.ContainsKey('commit') -or $item.ContainsKey('cause')) { return }
        $row.baseline = $item.baseline
        if ($item.ContainsKey('agent') -and ($item.agent -isnot [string] -or $item.agent -cnotmatch '^[a-z0-9][a-z0-9-]*\z')) { return }
        if ($item.ContainsKey('mode')) {
            if ($item.mode -isnot [string] -or $item.mode -cnotin @('sequential','parallel','unattended')) { return }
            $row.mode = $item.mode
        }
    } else {
        if ($item.ContainsKey('baseline') -or $item.ContainsKey('agent') -or $item.ContainsKey('mode') -or
            $item.outcome -isnot [string] -or $item.outcome -cnotin @('completed','blocked','stopped')) { return }
        $row.outcome = $item.outcome
        if ($item.outcome -ceq 'stopped') {
            if ($item.ContainsKey('commit')) { return }
            if ($item.ContainsKey('cause')) {
                if ($item.cause -isnot [string] -or $item.cause -cnotin @('review_required','dispatch_unavailable',
                    'result_unverified','permission_denied','other')) { return }
                $row.cause = $item.cause
            }
        } else {
            if ($item.commit -isnot [string] -or $item.commit -cnotmatch $objectId -or $item.ContainsKey('cause')) { return }
            $row.commit = $item.commit
        }
    }
    return $row
}

function Read-ExecutionSeries($Data, $Plans, $Trees, $Serializer, $TimeoutMinutes) {
    $live = @{}
    foreach ($tree in $Trees) {
        $directory = Join-Path $tree.Path '.aisy/execution'
        if (-not [IO.Directory]::Exists($directory)) { continue }
        $marker = Join-Path $directory '.gitignore'
        $tracked = Invoke-Git @('-C', $tree.Path, 'ls-files', '--', '.aisy')
        if (-not (Test-PlainPath (Split-Path -Parent $directory)) -or -not (Test-PlainPath $directory) -or
            -not (Test-PlainPath $marker) -or -not [IO.File]::Exists($marker) -or
            [IO.File]::ReadAllText($marker) -cnotmatch '^\*(\r?\n)?\z' -or $tracked.Code -or $tracked.Lines.Count) {
            $Data.Coverage.unreadable++
            continue
        }
        foreach ($dir in Get-ChildItem -LiteralPath $directory -Directory) {
            $plan = $Plans[$dir.Name]
            if (-not $plan -or $plan.id -cne $dir.Name -or -not (Test-PlainPath $dir.FullName)) { continue }
            $series = Get-ObservationDirectoryId $dir.FullName
            $starts = @{}
            $ends = @{}
            foreach ($file in Get-ChildItem -LiteralPath $dir.FullName -Filter '*.json' -File) {
                try { $item = Read-ExecutionFile $file $plan $Serializer } catch { $item = $null }
                if (-not $item) { $Data.Coverage.invalid_execution++; continue }
                if ($item.outcome) { $ends[$item.exec] = $item } else { $starts[$item.exec] = $item }
            }
            foreach ($end in $ends.Values) {
                if ($starts[$end.exec].task -cne $end.task) { $Data.Coverage.unpaired++ }
            }
            $latest = ($starts.Keys | Measure-Object -Maximum).Maximum
            foreach ($start in $starts.Values) {
                $start.worktree_id = $tree.Id
                $start.series_id = $series
                $start.state = $plan.tasks[$start.task].state
                $Data.Executions.Add($start)
                $end = $ends[$start.exec]
                if ($end.task -cne $start.task) { $end = $null }
                $result = $null
                if ($end.outcome -ne 'stopped') { $result = Get-TaskResult $plan $start.baseline $start.task $end.commit }
                if ($end -and ($end.outcome -eq 'stopped' -or
                    ($end.commit -ceq $result.commit -and $end.outcome -ceq $result.outcome))) {
                    $start.rule = 'D1'
                    $start.outcome = $end.outcome
                    $start.commit = $end.commit
                    $start.cause = $end.cause
                    $start.closed_at = $end.observed_at
                    continue
                }
                if ($end) {
                    $Data.Coverage.invalid_execution++
                    $result = Get-TaskResult $plan $start.baseline $start.task
                }
                if ($result) {
                    $start.rule = 'D2'
                    $start.outcome = $result.outcome
                    $start.commit = $result.commit
                    $start.closed_at = $result.closed_at
                    continue
                }
                if ($tree.Branch -cne $plan.branch) { $start.rule = 'D4' }
                elseif ($tree.Head -cne $start.baseline) { $start.rule = 'D5' }
                elseif ($start.state -in @('x','-')) { $start.rule = 'D6' }
                else {
                    if (-not $live[$plan.id]) { $live[$plan.id] = @() }
                    $live[$plan.id] += $start
                    continue
                }
                $start.outcome = 'stale'
                if ($latest -gt $start.exec) { $start.outcome = 'superseded'; $start.rule = 'D3' }
            }
        }
    }
    foreach ($group in $live.Values) {
        foreach ($start in $group) {
            if ($group.Count -gt 1) {
                $start.rule = 'D8'
                $start.outcome = 'conflict'
                $Data.Coverage.conflict++
            } else {
                $start.rule = 'D7'
                $start.outcome = if ([DateTimeOffset]::Parse($start.observed_at) -lt [DateTimeOffset]::UtcNow.AddMinutes(-$TimeoutMinutes)) {
                    'possibly_interrupted'
                } else { 'unconfirmed' }
            }
        }
    }
}

# --- Persisted review evidence -----------------------------------------------------------------------
# Never infer the cause from a filename or task. Older reports without an explicit category retain
# an unknown reason. The actual finding text is compared only in memory and never leaves this reader.
function Read-ReviewFindings([string] $Body, $Tasks) {
    $items = @([regex]::Matches($Body, '(?m)^[ \t]*(?:([1-9][0-9]*)[.)]|[-*]) +(\S.*)$'))
    if (-not $items.Count) { throw 'unidentified findings' }
    $ordinal = 0
    foreach ($item in $items) {
        $ordinal++
        if ($item.Groups[1].Success -and $item.Groups[1].Value -cne [string]$ordinal) { throw 'invalid finding order' }
        $line = $item.Groups[2].Value
        $finding = @{ finding = $ordinal; reason = 'unknown' }
        if ($line -cmatch '^(?:\*{0,2})(T[0-9]{2})(?=\W|$)') {
            if ($Matches[1] -cnotin $Tasks) { throw 'finding task outside batch' }
            $finding.task = $Matches[1]
        }
        if ($line -match '(?:^|\s)(?:reason|motivo|causa):\s*([a-z\xF3]+)\b') {
            $reason = $Matches[1].ToLowerInvariant() -replace '\xF3','o'
            $translated = @{ requisitos = 'requirements'; planificacion = 'planning'; implementacion = 'implementation'
                verificacion = 'verification'; entorno = 'environment' }
            if ($translated[$reason]) { $reason = $translated[$reason] }
            if ($reason -cmatch $reasonPattern) { $finding.reason = $reason }
        }
        $finding
    }
}

function Read-BatchRecord([string] $Block, $Tasks) {
    $parts = $Block -csplit '(?m)^#### Ronda '
    $header = $parts[0].TrimEnd() -split "`n"
    if ($header[0] -cne "Tareas: $($Tasks -join ', ')" -or $header[1] -cnotmatch '^Base: (.+)$') { throw 'incorrect batch' }
    $base = $Matches[1]
    if ($base -cnotmatch $objectId -or $header[2] -cnotmatch '^Ciclo: ([1-9][0-9]*)$') { throw 'incorrect cycle' }
    $cycle = [int]$Matches[1]
    if ($header[3] -cnotmatch '^Estado: (pending|approved|blocked)$' -or $parts.Count -gt 3) { throw 'incorrect batch state' }
    $state = $Matches[1]
    if (($state -eq 'blocked') -ne ([string]$header[4] -cmatch '^Motivo: \S')) { throw 'invalid blocker' }
    $rounds = @()
    for ($i = 1; $i -lt $parts.Count; $i++) {
        $lines = $parts[$i].TrimEnd() -split '\n+', 5
        if ($lines[0].TrimEnd() -cne [string]$i -or $lines[1] -cnotmatch '^Punta: (.+)$') { throw 'incorrect round' }
        $tip = $Matches[1]
        if ($tip -cnotmatch $objectId -or $lines[2] -cnotmatch '^Requisitos: (.+)$') { throw 'incorrect tip' }
        $blob = $Matches[1]
        if ($blob -cnotmatch $objectId -or $lines[3] -cnotmatch '^Resultado: (in_progress|PASS|CHANGES_REQUESTED|invalid)$') {
            throw 'incorrect result'
        }
        $result = $Matches[1]
        if ($result -eq 'invalid' -and $lines[4] -cnotmatch '(?m)^Motivo: \S') { throw 'invalid round without reason' }
        if ($i -lt $parts.Count - 1 -and $result -notin @('invalid','CHANGES_REQUESTED')) { throw 'unexpected second round' }
        $findings = @()
        if ($result -eq 'CHANGES_REQUESTED') { $findings = @(Read-ReviewFindings $lines[4] $Tasks) }
        $rounds += @{ cycle = $cycle; round = $i; tip = $tip; requirements = $blob; result = $result
            findings = $findings; proof = Get-ObservationHash ($parts[$i].TrimEnd() -creplace '(?m)^\s*Correcci\xF3n: sin cambios\. .+$','').TrimEnd() }
    }
    $expected = 'pending'
    if ($rounds.Count -and $rounds[-1].result -ceq 'PASS') { $expected = 'approved' }
    elseif ($rounds.Count -eq 2 -and $rounds[1].result -ne 'in_progress') { $expected = 'blocked' }
    if ($state -ne $expected) { throw 'inconsistent verdict' }
    return @{ base = $base; cycle = $cycle; state = $state; rounds = $rounds }
}

function Read-ReviewMemory([string] $Text, $Plan) {
    if ($Text -cnotmatch "^# Progreso\n+Plan: $($Plan.id)\n+## Tareas\n" -or
        ([regex]::Matches($Text, '(?m)^## Lotes$')).Count -ne 1) { throw 'incorrect memory identity' }
    $parts = $Text -csplit '(?m)^## Lotes$'
    $blocks = $parts[1].Trim() -csplit '(?m)^### Lote '
    $records = @{}
    for ($i = 1; $i -lt $blocks.Count; $i++) {
        $pair = $blocks[$i] -split "`n", 2
        if ($pair[0] -cnotmatch '^[1-9][0-9]*$') { throw 'invalid batch number' }
        $n = [int]$pair[0]
        if (-not $Plan.batches[$n] -or $records[$n]) { throw 'unknown or repeated batch' }
        $records[$n] = $pair[1].Trim()
    }
    return @{ tasks = $parts[0].TrimEnd(); blocks = $records }
}

# One chronological walk of the branch. Keep file lists for every commit (including changes later
# reverted), and load plan and memory blobs only at the revisions needed to establish each transition.
function Get-ReviewHistory($Plan, [string] $Base) {
    $log = Invoke-Git @('-C', $root, '--no-replace-objects', '-c', 'core.quotepath=false', 'log',
        '--first-parent', '--reverse', '--no-abbrev', '--no-renames', '--raw', '--format=%H%x09%P%x09%ct%x09%s', "$Base..$($Plan.head)")
    if ($log.Code) { throw 'missing review history' }
    $previous = $Base
    $commit = $null
    foreach ($line in $log.Lines) {
        if (-not $line) { continue }
        if ($line.StartsWith(':')) {
            if ($line -cnotmatch '^:\d+ \d+ \w+ \w+ [A-Z]\t(.+)$') { throw 'unknown change' }
            $commit.files += $Matches[1]
        } else {
            if ($commit) { $commit }
            $parts = $line -split "`t", 4
            if ($parts[1] -cne $previous) { throw 'ambiguous ancestry' }
            $previous = $parts[0]
            $commit = @{ id = $previous; subject = $parts[3]; files = @()
                time = [DateTimeOffset]::FromUnixTimeSeconds($parts[2]).UtcDateTime.ToString('o') }
        }
    }
    if ($commit) { $commit }
    if ($previous -cne $Plan.head) { throw 'missing ancestry' }
}

function Add-ReviewTransition($Batch, $Record, $Prior, $Commit, $Plan, $Positions, [int] $LastChange) {
    $cycle = $Record.cycle
    $count = $Record.rounds.Count
    if ($Prior -and $cycle -ne $Prior.cycle) {
        $Batch.closed_at = $null
        if ($Prior.state -eq 'pending' -or $cycle -ne $Prior.cycle + 1) { throw 'invalid cycle transition' }
        $Prior = $null
    } elseif (-not $Prior -and $cycle -ne 1) { throw 'missing earlier cycle' }
    if ($Record.base -cne $Batch.base -or -not $Positions.ContainsKey($Batch.base)) { throw 'base changed' }
    $oldCount = if ($Prior) { $Prior.rounds.Count } else { 0 }
    for ($i = 0; $i -lt $oldCount; $i++) {
        $old = $Prior.rounds[$i]
        $new = $Record.rounds[$i]
        if ($old.tip -cne $new.tip -or $old.requirements -cne $new.requirements -or
            ($old.result -ne 'in_progress' -and $old.proof -cne $new.proof)) { throw 'round rewritten' }
    }
    $Batch.cycle = $cycle
    $Batch.state = $Record.state
    if (-not $count) { return }
    $candidate = $Record.rounds[-1]
    if ($count -eq $oldCount + 1 -and $candidate.result -eq 'in_progress') {
        if (-not $Positions.ContainsKey($candidate.tip) -or $Positions[$candidate.tip] -lt $LastChange -or
            $Positions[$candidate.tip] -lt $Positions[$Batch.base] -or
            ($oldCount -and $Prior.rounds[-1].result -notin @('invalid','CHANGES_REQUESTED'))) { throw 'unreviewed changes' }
        $copy = @{ head = $candidate.tip; folder = $Plan.folder }
        $parsed = Read-PlanTasks (Read-PlanFile $copy 'plan') $Plan
        if (($parsed.batches[$Batch.batch] -join ',') -cne ($Batch.tasks -join ',')) { throw 'batch mismatch' }
        foreach ($task in $Batch.tasks) {
            if ($parsed.tasks[$task].state -notin @('x','-')) { throw 'unresolved task' }
        }
        $blob = Invoke-Git @('-C', $root, '--no-replace-objects', 'rev-parse', '--verify',
            "$($candidate.tip):$($Plan.folder)/requirements.md")
        if ($blob.Code -or $blob.Lines[0] -cne $candidate.requirements) { throw 'incorrect requirements' }
        $candidate.start_commit = $Commit.id
        $Batch.rounds.Add($candidate)
        $Batch.closed_at = $null
        return
    }
    if ($count -ne $oldCount) { throw 'missing round start' }
    if ($Prior.rounds[-1].result -ne 'in_progress') { return } # Only a verified no-change annotation.
    $round = $Batch.rounds[$Batch.rounds.Count - 1]
    if ($candidate.result -eq 'in_progress' -or $Positions[$round.tip] -lt $LastChange) { throw 'interrupted review' }
    $round.result = $candidate.result
    $round.commit = $Commit.id
    $round.closed_at = $Commit.time
    $round.findings = $candidate.findings
    if ($Record.state -ne 'pending') { $Batch.closed_at = $Commit.time }
}

function Read-PlanReviews($Data, $Plan) {
    if ($Plan.progress) { $memory = Read-ReviewMemory $Plan.progress $Plan }
    else { $memory = @{ blocks = @{} } }
    if ($Plan.text -cmatch '(?m)^Batch review: required$') {
        foreach ($n in $Plan.batches.Keys) {
            if ($memory.blocks[$n] -or -not $Plan.batches[$n]) { continue }
            $pending = @($Plan.batches[$n] | Where-Object { $Plan.tasks[$_].state -notin @('x','-') })
            if (-not $pending.Count) { $Data.Coverage.missing_review++ }
        }
    }
    if (-not $memory.blocks.Count) { return }
    if (-not $Plan.head -or $Plan.text -cnotmatch '(?m)^Batch review: required$') { throw 'unverified review source' }
    $copy = @{ folder = $Plan.folder; head = $Plan.head }
    if ($Plan.path) {
        foreach ($name in 'plan','progress','requirements') {
            $current = if ($name -eq 'plan') { $Plan.text } else { $Plan[$name] }
            if ($current -cne (Read-PlanFile $copy $name)) { throw 'uncommitted review source' }
        }
    }
    $batches = @{}
    $numbers = @($Plan.batches.Keys | Sort-Object)
    foreach ($n in $numbers) {
        if (-not $Plan.batches[$n]) { continue }
        if (-not $memory.blocks[$n]) {
            if ($n -lt ($memory.blocks.Keys | Measure-Object -Maximum).Maximum) { throw 'missing batch' }
            break
        }
        $record = Read-BatchRecord $memory.blocks[$n] $Plan.batches[$n]
        $batches[$n] = @{ plan = $Plan.id; batch = $n; base = $record.base; tasks = $Plan.batches[$n]
            rounds = [Collections.Generic.List[object]]::new(); worktree_id = $Plan.worktree_id }
    }
    $first = ($batches.Keys | Measure-Object -Minimum).Minimum
    $base = $batches[[int]$first].base
    $copy.head = $base
    $original = Read-PlanFile $copy 'plan'
    $prework = Read-PlanTasks $original $Plan
    foreach ($task in $prework.tasks.Values) {
        if ($task.state -in @('x','blocked')) { throw 'unverified pre-work base' }
    }
    $history = @(Get-ReviewHistory $Plan $base)
    if ($original -cnotmatch '(?m)^Batch review: required$') {
        $adoption = "chore: $($Plan.id) batch review required"
        if ($history[0].subject -ceq $adoption) {
            if ($history[0].files.Count -ne 1 -or $history[0].files[0] -cne "$($Plan.folder)/plan.md") { throw 'mixed adoption' }
        } elseif ($history[0].subject -cnotmatch "^[^: ]+: $($Plan.id) T[0-9]{2} .+") { throw 'ambiguous first base' }
    }
    $positions = @{ $base = 0 }
    $lastChange = 0
    $previous = @{ blocks = @{} }
    $prior = @{}
    $path = "$($Plan.folder)/progress.md"
    foreach ($commit in $history) {
        $index = $positions.Count
        $onlyProgress = $commit.files.Count -eq 1 -and $commit.files[0] -ceq $path
        if ($path -cin $commit.files) {
            $copy.head = $commit.id
            $updated = Read-ReviewMemory (Read-PlanFile $copy 'progress') $Plan
            $changed = @($batches.Keys | Where-Object { $previous.blocks[$_] -cne $updated.blocks[$_] })
            if ($changed.Count) {
                $n = $changed[0]
                if ($changed.Count -ne 1 -or -not $onlyProgress -or ($previous.tasks -and $previous.tasks -cne $updated.tasks) -or
                    $commit.subject -cnotmatch "^chore: $($Plan.id) batch $n .+") { throw 'unverified review edit' }
                $record = Read-BatchRecord $updated.blocks[$n] $Plan.batches[$n]
                Add-ReviewTransition $batches[$n] $record $prior[$n] $commit $Plan $positions $lastChange
                $prior[$n] = $record
            }
            $previous = $updated
        }
        if ($commit.subject -cmatch "^fix: $($Plan.id) batch ([1-9][0-9]*) cycle ([1-9][0-9]*) round ([12]) finding ([1-9][0-9]*)$") {
            $batch = $batches[[int]$Matches[1]]
            $round = if ($batch.rounds.Count) { $batch.rounds[$batch.rounds.Count - 1] }
            $ordinal = [int]$Matches[4]
            if ($round.result -cne 'CHANGES_REQUESTED' -or $batch.cycle -ne [int]$Matches[2] -or
                $round.cycle -ne [int]$Matches[2] -or $round.round -ne [int]$Matches[3] -or $ordinal -gt $round.findings.Count -or
                -not $commit.files.Count -or $path -cin $commit.files -or "$($Plan.folder)/plan.md" -cin $commit.files -or
                $round.findings[$ordinal - 1].correction) { throw 'unverified correction' }
            $round.findings[$ordinal - 1].correction = $commit.id
        }
        if (-not $onlyProgress -and $commit.files.Count) { $lastChange = $index }
        $positions[$commit.id] = $index
    }
    $approvedTip = $null
    foreach ($n in $numbers) {
        if (-not $batches[$n]) { continue }
        $batch = $batches[$n]
        if ($previous.blocks[$n] -cne $memory.blocks[$n] -or
            ($n -ne $first -and (-not $approvedTip -or $batch.base -cne $approvedTip))) {
            throw 'inconsistent batch boundaries'
        }
        $approvedTip = $null
        if (-not $batch.rounds.Count) { continue }
        foreach ($round in $batch.rounds) { $round.Remove('proof') }
        $firstRound = $batch.rounds[0]
        if ($firstRound.result -in @('PASS','CHANGES_REQUESTED')) { $batch.first_pass = $firstRound.result -eq 'PASS' }
        if ($batch.state -in @('approved','blocked')) { $batch.final_pass = $batch.state -eq 'approved' }
        if ($batch.final_pass) {
            $approvedTip = $batch.rounds[$batch.rounds.Count - 1].tip
            if ($n -eq $numbers[-1] -and $positions[$approvedTip] -lt $lastChange) { throw 'stale approval' }
            foreach ($task in $batch.tasks) {
                if ($Plan.tasks[$task].state -notin @('x','-')) { throw 'approval has unresolved task' }
            }
        }
        $Data.Batches.Add($batch)
    }
}

# An ancestor may predate the work or its approvals. Check the delivered revision against the
# effective files and the verdicts verified by Read-PlanReviews before accepting the link.
function Test-ImplementationCommit($Plan, $Commit, $Batches) {
    if (-not $Commit -or $Plan.invalid_review) { return $false }
    foreach ($task in $Plan.tasks.Values) {
        if ($task.state -notin @('x','-')) { return $false }
    }
    $copy = @{ head = $Commit; folder = $Plan.folder }
    if ($Plan.text -cne (Read-PlanFile $copy 'plan') -or
        $Plan.requirements -cne (Read-PlanFile $copy 'requirements')) { return $false }
    if ($Plan.text -cnotmatch '(?m)^Batch review: required$') {
        # Older plans can close without reviews only if the marker was never adopted.
        $adoption = Invoke-Git @('-C', $root, '--no-replace-objects', '--literal-pathspecs', 'log',
            '--no-ext-diff', '--no-textconv', '-1', '--format=%H', '-G^Batch review: required$', $Commit, '--', "$($Plan.folder)/plan.md")
        return -not $adoption.Code -and -not $adoption.Lines.Count
    }
    if (-not $Plan.progress -or $Plan.progress -cne (Read-PlanFile $copy 'progress')) { return $false }
    $approved = @{}
    foreach ($batch in $Batches) {
        if ($batch.plan -ceq $Plan.id -and $batch.final_pass) { $approved[$batch.batch] = $true }
    }
    foreach ($n in $Plan.batches.Keys) {
        if ($Plan.batches[$n] -and -not $approved[$n]) { return $false }
    }
    return $true
}

# Live signals and retained deliveries share one Git and review check per revision and plan.
function Test-ImplementationDelivery($Plan, $Commit, $Batches) {
    if (-not $Commit -or -not $Plan.head -or $Plan.invalid_plan -or $Plan.invalid_review) { return $false }
    if (-not $Plan.deliveries) { $Plan.deliveries = @{} }
    if (-not $Plan.deliveries.ContainsKey($Commit)) {
        $root = $Plan.path
        $Plan.deliveries[$Commit] = -not (Invoke-Git @('-C', $root, '--no-replace-objects', 'merge-base',
            '--is-ancestor', $Commit, $Plan.head)).Code -and (Test-ImplementationCommit $Plan $Commit $Batches)
    }
    return $Plan.deliveries[$Commit]
}

# Join only explicit relationships. A batch belongs to the invocation that recorded its closing
# verdict. Rounds retain their own origin across resumptions, independently of the causal skill.
function Connect-ObservationEvidence($Data, $Plans) {
    $calls = @{}
    $reviews = @{}
    $executions = @{}
    $causes = @()
    foreach ($call in $Data.Invocations) { $calls[$call.invocation_id] = $call }
    foreach ($execution in $Data.Executions) {
        $executions["$($execution.worktree_id)|$($execution.series_id)|$($execution.plan)|$($execution.exec)"] = $execution
    }
    foreach ($batch in $Data.Batches) {
        foreach ($round in $batch.rounds) {
            $reviews["$($batch.plan)|$($batch.batch)|$($round.cycle)|$($round.round)"] = $round
        }
    }
    foreach ($call in $Data.Invocations) {
        if ($call.parent_id -and (-not $calls[$call.parent_id] -or $call.parent_id -ceq $call.invocation_id)) {
            $call.Remove('parent_id')
            $Data.Coverage.unlinked++
        }
        $partial = $call.skill -eq 'aisy-implement-feature' -and $call.end.outcome -eq 'partial'
        foreach ($item in $call.activities) {
            $plan = $Plans[[string]$item.plan]
            $execution = $null
            $round = $null
            $finding = $null
            $source = $item.source_invocation_id
            $item.Remove('source_invocation_id')
            if (-not $item.task -and -not $item.batch -and -not $item.commit) { continue }
            $item.linked = $false
            try {
                if (-not $plan -or ($item.task -and -not $plan.tasks[$item.task]) -or
                    ($item.batch -and (-not $plan.batches[$item.batch] -or ($item.task -and
                    $plan.tasks[$item.task].batch -ne $item.batch)))) { throw 'unverified task' }
                if (($item.exec -or $item.round -or $item.activity -in @('task','artifact','delivery')) -and
                    $call.skill -eq 'aisy-implement-feature' -and $item.worktree_id -cne $plan.worktree_id) { throw 'different origin' }
                if ($item.exec) {
                    if ($call.skill -ne 'aisy-implement-feature') { throw 'different skill' }
                    $execution = $executions["$($item.worktree_id)|$($item.series_id)|$($item.plan)|$($item.exec)"]
                    if ($execution.task -cne $item.task -or ($item.commit -and $item.commit -cne $execution.commit)) {
                        throw 'different execution'
                    }
                }
                if ($item.round) {
                    $round = $reviews["$($item.plan)|$($item.batch)|$($item.cycle)|$($item.round)"]
                    if (-not $round -or $call.skill -ne 'aisy-implement-feature') { throw 'missing round' }
                    if ($item.finding) {
                        if ($item.finding -gt $round.findings.Count) { throw 'missing finding' }
                        $finding = $round.findings[$item.finding - 1]
                        if ($finding.task -and $item.task -and $finding.task -cne $item.task) { throw 'different task' }
                    }
                    $expected = if ($item.activity -eq 'correction') { $finding.correction } else { $round.commit }
                    if (($item.activity -in @('review','finding','correction') -or $item.commit) -and
                        (-not $expected -or $item.commit -cne $expected)) { throw 'different verdict or correction' }
                } elseif ($item.commit -and -not ($item.activity -eq 'delivery' -and $call.skill -eq 'aisy-implement-feature')) {
                    if (-not $plan.head -or (Invoke-Git @('-C', $root, '--no-replace-objects', 'merge-base',
                        '--is-ancestor', $item.commit, $plan.head)).Code) { throw 'different branch' }
                    if ($item.task -and $item.activity -eq 'artifact' -and ($partial -or -not $execution)) {
                        $parent = (Invoke-Git @('-C', $root, 'rev-parse', '--verify', "$($item.commit)^")).Lines[0]
                        if (-not $parent) { throw 'missing task baseline' }
                        $result = Get-TaskResult $plan $parent $item.task
                        if ($result.commit -cne $item.commit) { throw 'different task result' }
                        if ($partial) {
                            # Preserve the committed task state and Git time even for v1 links.
                            # The execution file time and the current checkbox can both differ.
                            $item.outcome = $result.outcome
                            $item.closed_at = $result.closed_at
                        }
                    }
                }
                if ($item.activity -eq 'delivery' -and $call.skill -eq 'aisy-implement-feature' -and
                    -not (Test-ImplementationDelivery $plan $item.commit $Data.Batches)) { throw 'unverified delivery' }
                $item.linked = $true
            } catch { $Data.Coverage.unlinked++; continue }
            if ($execution -or $item.activity -eq 'review') {
                $target = if ($execution) { $execution } else { $round }
                if ($target.invocation_id -and $target.invocation_id -cne $call.invocation_id) {
                    $target.Remove('invocation_id')
                    $target.conflict = $true
                } elseif (-not $target.conflict) { $target.invocation_id = $call.invocation_id }
            }
            if ($item.activity -notin @('finding','correction')) { continue }
            if ($item.task) { $finding.task = $item.task }
            if ($item.reason -and $item.reason -ne 'unknown' -and -not $finding.reason_conflict) {
                if ($finding.reason -ne 'unknown' -and $finding.reason -cne $item.reason) {
                    $finding.reason_conflict = $true
                    $finding.reason = 'unknown'
                    $Data.Coverage.conflict++
                } else { $finding.reason = $item.reason }
            }
            if ($source) { $causes += @{ source = $source; finding = $finding; item = $item } }
        }
    }
    # Corroborate each claim only after all invocations have had their work links checked.
    foreach ($claim in $causes) {
        $source = $claim.source
        $finding = $claim.finding
        $item = $claim.item
        if (-not $finding.source_conflict) {
            $origin = $calls[$source]
            $known = $false
            foreach ($activity in $origin.activities) {
                if ($activity.plan -ceq $item.plan -and $activity.activity -in @('task','artifact','delivery') -and
                    $activity.linked -ne $false -and $activity.observed_at -cle $item.observed_at -and
                    (-not $activity.task -or -not $finding.task -or $activity.task -ceq $finding.task)) { $known = $true }
            }
            if (-not $known) { $Data.Coverage.unlinked++ }
            elseif ($finding.source_invocation_id -and $finding.source_invocation_id -cne $source) {
                $finding.Remove('source_invocation_id')
                $finding.source_conflict = $true
                $Data.Coverage.conflict++
            } else { $finding.source_invocation_id = $source }
        }
    }
    foreach ($batch in $Data.Batches) {
        $last = $batch.rounds[$batch.rounds.Count - 1]
        if ($last.cycle -eq $batch.cycle) { $batch.invocation_id = $last.invocation_id }
    }
}

# Public reader for both consolidation and on-demand reports. FocusInvocation limits
# expensive plan/history lookups to plans signalled by that invocation. Logs remain
# clone-wide so ambiguity and verified causal links are checked against all retained invocations.
function Get-ObservationData([string] $Repository = $root, [int] $TimeoutMinutes = 60, [string] $FocusInvocation,
    [hashtable] $LivePlans, [switch] $DeferHooks) {
    $root = [IO.Path]::GetFullPath((Invoke-Git @('-C', $Repository, 'rev-parse', '--show-toplevel')).Lines[0])
    $commonDirectory = [IO.Path]::GetFullPath((Invoke-Git @('-C', $root, 'rev-parse', '--path-format=absolute', '--git-common-dir')).Lines[0])
    $data = @{ Coverage = @{}; Worktrees = @{}; Excluded = @{} }
    foreach ($name in 'Invocations','Batches','Tasks','Executions','Hooks') { $data[$name] = [Collections.Generic.List[object]]::new() }
    Add-Type -AssemblyName System.Web.Extensions
    $serializer = [Web.Script.Serialization.JavaScriptSerializer]::new()
    $directory = $commonDirectory
    foreach ($name in 'aisy','observability','logs') {
        $directory = Join-Path $directory $name
        if (-not (Test-PlainPath $directory)) { throw 'unsafe log directory' }
    }
    Read-ObservationLogs $data $serializer $directory
    $focus = $null
    $focusRuntime = $null
    if ($FocusInvocation) {
        $focus = @{}
        foreach ($call in $data.Invocations) {
            if ($call.invocation_id -cne $FocusInvocation) { continue }
            $focusRuntime = $call.runtime
            foreach ($item in $call.activities) { if ($item.plan) { $focus[$item.plan] = $true } }
        }
    }
    $plans = @{}
    if (-not $FocusInvocation -or $focus.Count) {
        $trees = @(foreach ($tree in Get-Worktrees) {
            try {
                if ($tree.Problem -or -not (Test-PlainPath $tree.Path)) { throw 'unavailable worktree' }
                $git = Split-Path -Parent (Split-Path -Parent $tree.State)
                if ($git -ne $commonDirectory -and (Split-Path -Parent $git) -ne (Join-Path $commonDirectory 'worktrees')) {
                    throw 'different clone'
                }
                $tree.Id = Get-ObservationDirectoryId $git
                $data.Worktrees[$tree.Id] = $true
                # Another checkout can select the same plan. Keep its authoritative branch
                # for validation, but never archive an excluded source through that selection.
                if ($focusRuntime -and (-not (Test-PlainState $tree.State "off.$focusRuntime") -or
                    [IO.File]::Exists((Join-Path $tree.State "off.$focusRuntime")))) {
                    $data.Excluded[$tree.Id] = $true
                }
                $tree
            } catch { $data.Coverage.unreadable++ }
        })
        foreach ($plan in Get-ObservationPlans $trees $data.Coverage $focus $LivePlans) {
            $plans[$plan.id] = $plan
            foreach ($task in $plan.tasks.Values) {
                $data.Tasks.Add(@{ plan = $plan.id; task = $task.task; batch = $task.batch; state = $task.state
                    human = $task.human; worktree_id = $plan.worktree_id; source = $plan.source })
            }
            try { Read-PlanReviews $data $plan } catch { $plan.invalid_review = $true; $data.Coverage.invalid_review++ }
        }
        Read-ExecutionSeries $data $plans $trees $serializer $TimeoutMinutes
    }
    Connect-ObservationEvidence $data $plans
    foreach ($call in $data.Invocations) {
        if (-not $call.end) { continue }
        if (Test-ObservationDelivery $call $call.end) {
            $call.outcome = $call.end.outcome
            $call.evidence = $call.end.evidence
        } else {
            if ($call.skill -eq 'aisy-implement-feature') { $call.missing_proof = $true }
            $data.Coverage.missing_proof++
        }
        $call.Remove('end')
    }
    # Archive and report callers defer this join until they have loaded the retained claims.
    if (-not $DeferHooks) { Resolve-ObservationHooks $null $data }
    return $data
}

# --- Clone-local daily aggregates ---------------------------------------------------------------------
# Preserve the individual bases behind each daily count. Two closes in the same UTC day can expire
# at different instants. Neither the file's timestamp nor a later read is part of the retention clock.
$historyKinds = 'Invocations','Batches','Executions'
$historyTime = '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{7}Z\z'

function New-ObservationHistory([string] $Repository) {
    $location = Invoke-Git @('-C', $Repository, 'rev-parse', '--path-format=absolute', '--git-common-dir')
    if ($location.Code -or -not $location.Lines[0]) { throw 'unavailable Git common directory' }
    $common = [IO.Path]::GetFullPath($location.Lines[0])
    $directory = Join-Path $common 'aisy\observability'
    $file = Join-Path $directory 'history.json'
    $settings = Join-Path $directory 'config.local.json'
    foreach ($path in @($common, (Split-Path -Parent $directory), $directory, $file, $settings)) {
        if (-not (Test-PlainPath $path)) { throw 'unsafe observability path' }
    }
    Add-Type -AssemblyName System.Web.Extensions
    $serializer = [Web.Script.Serialization.JavaScriptSerializer]::new()
    $serializer.MaxJsonLength = [int]::MaxValue
    $days = 7
    $config = $null
    if ([IO.File]::Exists($settings)) {
        try { $config = $serializer.DeserializeObject([IO.File]::ReadAllText($settings)) } catch {}
        if ($config.retentionDays -is [int] -and $config.retentionDays -gt 0 -and $config.retentionDays -le 36500) {
            $days = $config.retentionDays
        }
    }
    $now = [DateTime]::UtcNow
    return @{ File = $file; Directory = $directory; Config = $config; Serializer = $serializer
        RetentionDays = $days; Since = $now.AddDays(-$days).ToString('o'); Until = $now.ToString('o')
        ClearedAt = ''; Changed = $false; Invocations = @{}; Executions = @{}; Batches = @{}; Reopened = @{}
        AmbiguousHooks = @{} }
}

# The archive is also a local input. Reject unknown fields and free text, even in nested evidence.
# Rebuild counters from the checked bases on each write. Never copy an old group or its labels.
$historyPatterns = @{
    invocation_id = $signalId; parent_id = $signalId; source_invocation_id = $signalId
    tool_call_id = $digestId; agent_id = $digestId; session_id = $digestId; execution_id = $digestId
    worktree_id = $digestId; series_id = $digestId; artifact_id = $digestId; artifact_sha256 = $digestId
    skill_sha256 = $digestId; toolkit_version = '^v[0-9]+\.[0-9]+\.[0-9]+\z'
    observed_at = $historyTime; closed_at = $historyTime; runtime = '^(codex|claude)\z'
    commit = $objectId; base = $objectId; baseline = $objectId; tip = $objectId; requirements = $objectId
    correction = $objectId; start_commit = $objectId; task = '^T[0-9]{2}\z'; roadmap = '^[FP][0-9]{1,9}\.[0-9]{1,9}\z'
    reason = $reasonPattern; state = '^( |x|-|blocked|approved)\z'; mode = '^(sequential|parallel|unattended)\z'
    rule = '^D[12]\z'; result = '^(PASS|CHANGES_REQUESTED|invalid)\z'
    event = '^(start|activity|PostToolUse|PostToolUseFailure|SubagentStart|SubagentStop)\z'
    activity = '^(selection|iteration|retry|clarification|decision|intervention|resume|task|review|finding|correction|agent|tool|baseline|artifact|delivery)\z'
    artifact = '^(plan|requirements|design|progress|product-spec|tech-spec|roadmap|ui-spec|document)\z'
    evidence = '^(verified|goal_met|stop|intervention|cancelled)\z'
    outcome = '^(completed|partial|blocked|abandoned|unknown|stopped)\z'
    technical_outcome = '^(completed|failed|cancelled)\z'
    cause = '^(review_required|dispatch_unavailable|result_unverified|permission_denied|other)\z'
}

function Assert-ObservationBase($Row) {
    if ($Row -isnot [Collections.IDictionary]) { throw 'invalid observation base' }
    foreach ($field in $Row.Keys) {
        $value = $Row[$field]
        if ($null -eq $value -and $historyPatterns[$field]) { continue }
        if ($historyPatterns[$field]) {
            if ($value -is [string] -and $value -cmatch $historyPatterns[$field]) { continue }
        } elseif ($field -ceq 'skill') {
            if ($value -is [string] -and $value -cin $observationSkills) { continue }
        } elseif ($field -ceq 'plan') {
            if (Test-ObservationPlanId $value) { continue }
        } elseif ($field -cin @('activities','hooks','rounds','findings') -and $value -is [array]) {
            foreach ($child in $value) { Assert-ObservationBase $child }
            continue
        } elseif ($field -ceq 'tasks' -and $value -is [array]) {
            foreach ($task in $value) {
                if ($task -isnot [string] -or $task -cnotmatch $historyPatterns.task) { throw 'invalid task' }
            }
            continue
        } elseif ($field -ceq 'tokens' -and $value -is [Collections.IDictionary]) {
            foreach ($key in $value.Keys) {
                if ($key -cnotin @('input_tokens','output_tokens','cached_input_tokens','cache_write_input_tokens',
                    'reasoning_output_tokens','total_tokens','cache_creation_input_tokens','cache_read_input_tokens') -or
                    ($value[$key] -isnot [int] -and $value[$key] -isnot [long]) -or $value[$key] -lt 0) { throw 'invalid token count' }
            }
            continue
        } elseif ($field -cin @('schema_version','batch','cycle','round','finding','exec','decision','issue','pr')) {
            if ($value -is [int] -and $value -gt 0) { continue }
        } elseif ($field -ceq 'duration_ms') {
            if (($value -is [int] -or $value -is [long] -or $value -is [decimal] -or $value -is [double]) -and
                $value -ge 0 -and -not [double]::IsInfinity($value)) { continue }
        } elseif ($field -cin @('linked','absent','missing_proof','conflict','agent_result','reason_conflict','source_conflict','first_pass','final_pass') -and
            $value -is [bool]) { continue }
        throw 'invalid observation field'
    }
}

function Get-ObservationKey($Kind, $Row) {
    switch ($Kind) {
        'Invocations' { return $Row.invocation_id }
        'Batches'     { return "$($Row.plan)|$($Row.batch)|$($Row.base)|$($Row.rounds[0].start_commit)" }
        'Executions'  { return "$($Row.worktree_id)|$($Row.series_id)|$($Row.plan)|$($Row.exec)" }
    }
}

function Read-ObservationHistory($History) {
    if (-not [IO.File]::Exists($History.File)) { return }
    try {
        # An atomic replacement may complete while this reader still holds the old file.
        $stream = [IO.File]::Open($History.File, 'Open', 'Read', 'Read,Delete')
        $reader = [IO.StreamReader]::new($stream, $encoding)
        try { $stored = $History.Serializer.DeserializeObject($reader.ReadToEnd()) }
        finally { $reader.Dispose() }
        if ($stored.schema_version -ne 1 -or $stored.groups -isnot [array] -or
            $stored.cleared_at -isnot [string] -or ($stored.cleared_at -and $stored.cleared_at -cnotmatch $historyTime)) {
            throw 'invalid history'
        }
        $History.ClearedAt = $stored.cleared_at
        if ($History.ClearedAt -cgt $History.Since) { $History.Since = $History.ClearedAt }
        foreach ($group in $stored.groups) {
            foreach ($kind in $historyKinds) {
                foreach ($row in $group[$kind]) {
                    Assert-ObservationBase $row
                    if (-not $row.closed_at) { throw 'missing closure' }
                    if ($row.closed_at -cle $History.Since) { $History.Changed = $true; continue }
                    # Earlier readers could retain an unverified completion or partial delivery.
                    if ($kind -eq 'Invocations' -and $row.skill -eq 'aisy-implement-feature' -and
                        $row.outcome -in @('completed','partial') -and -not (Test-ObservationDelivery $row $row)) {
                        $row.missing_proof = $true
                        $row.outcome = 'unknown'
                        [void] $row.Remove('evidence')
                        $History.Changed = $true
                    }
                    $key = Get-ObservationKey $kind $row
                    if (-not $key -or $History[$kind].ContainsKey($key)) { throw 'invalid identity' }
                    $History[$kind][$key] = $row
                }
            }
        }
        # A disputed hook has no invocation closure. Retain it once by its own UTC instant.
        if ($stored.ContainsKey('ambiguous_hooks') -and $stored.ambiguous_hooks -isnot [array]) { throw 'invalid disputed hooks' }
        foreach ($hook in $stored.ambiguous_hooks) {
            Assert-ObservationBase $hook
            if ($hook.schema_version -ne 1 -or -not $hook.observed_at -or -not $hook.session_id -or
                $hook.event -notin @('PostToolUse','PostToolUseFailure','SubagentStart','SubagentStop')) { throw 'invalid disputed hook' }
            if ($hook.observed_at -cle $History.Since) { $History.Changed = $true; continue }
            $History.AmbiguousHooks[(Get-ObservationHookKey $hook)] = $hook
        }
        # A reopened batch retains evidence from the previous close, outside all daily counts.
        foreach ($row in $stored.reopened) {
            Assert-ObservationBase $row
            $key = Get-ObservationKey 'Batches' $row
            if (-not $row.closed_at -or $History.Batches[$key] -or $History.Reopened[$key]) { throw 'invalid prior cycle' }
            if ($row.closed_at -cle $History.Since) { $History.Changed = $true; continue }
            $History.Reopened[$key] = $row
        }
    } catch { throw 'could not read local aggregate history' }
}

function Copy-ObservationDimensions($Row, $Owner) {
    if (-not $Owner) { return }
    foreach ($field in 'skill','skill_sha256','toolkit_version','runtime') {
        if ($Owner[$field]) { $Row[$field] = $Owner[$field] }
    }
}

# Once two claims disagree, losing a log segment cannot identify an owner.
function Merge-ObservationOwner($Row, $Prior) {
    if ($Prior.conflict -or $Row.conflict -or ($Prior.invocation_id -and $Row.invocation_id -and
        $Prior.invocation_id -cne $Row.invocation_id)) {
        $Row.conflict = $true
        foreach ($field in 'invocation_id','skill','skill_sha256','toolkit_version','runtime') {
            [void] $Row.Remove($field)
        }
    } elseif ($Prior.invocation_id -and -not $Row.invocation_id) {
        $Row.invocation_id = $Prior.invocation_id
        Copy-ObservationDimensions $Row $Prior
    }
}

# A finding belongs to a verified intervention, independently of the final verdict. A later
# consolidation can still see that verdict after the intervention's log segment has expired.
function Merge-ObservationFindings($Batch, $Old, $Calls, $Since) {
    $previous = @{}
    foreach ($round in $Old.rounds) { if ($round.commit) { $previous[$round.commit] = $round } }
    foreach ($round in $Batch.rounds) {
        $prior = $previous[[string]$round.commit]
        # Git can replay an expired or cleared cycle on a later close. Keep the verdict
        # for the batch's first-pass basis, but do not regenerate its discarded findings.
        if ($round.cycle -lt $Batch.cycle -and $round.closed_at -cle $Since -and -not $prior.findings.Count) {
            $round.findings = @()
            continue
        }
        Merge-ObservationOwner $round $prior
        foreach ($finding in $round.findings) {
            $saved = if ($prior) { $prior.findings[$finding.finding - 1] }
            if ($saved.task -and -not $finding.task) { $finding.task = $saved.task }
            if ($saved.reason_conflict -or ($saved.reason -and $saved.reason -ne 'unknown' -and
                $finding.reason -ne 'unknown' -and $saved.reason -cne $finding.reason)) {
                $finding.reason_conflict = $true
                $finding.reason = 'unknown'
            } elseif (-not $finding.reason_conflict -and $finding.reason -eq 'unknown' -and $saved.reason) {
                $finding.reason = $saved.reason
            }
            if ($saved.source_conflict -or ($saved.source_invocation_id -and $finding.source_invocation_id -and
                $saved.source_invocation_id -cne $finding.source_invocation_id)) {
                $finding.Remove('source_invocation_id')
                $finding.source_conflict = $true
            }
            if ($finding.source_conflict) { continue }
            if ($saved.source_invocation_id) { $finding.source_invocation_id = $saved.source_invocation_id }
            if (-not $finding.source_invocation_id) { continue }
            $origin = if ($saved.source_invocation_id -and $saved.skill) { $saved } else { $Calls[$finding.source_invocation_id] }
            Copy-ObservationDimensions $finding $origin
        }
    }
}

function Get-ObservationCallKey($Call, $Activity) {
    $session = if ($Activity.session_id) { $Activity.session_id } else { $Call.session_id }
    $field = if ($Activity.activity -eq 'tool') { 'tool_call_id' } else { 'agent_id' }
    if ($Activity.$field) { return "$($Call.runtime)|$session|$field|$($Activity.$field)" }
}

# A repeated declaration by one invocation is still one claim. Index the whole retained
# population before a report's date filter can hide a conflicting owner.
function Get-ObservationCallOwners($Calls) {
    $owners = @{}
    foreach ($call in $Calls) {
        foreach ($item in $call.activities) {
            if ($item.activity -notin @('agent','tool')) { continue }
            $key = Get-ObservationCallKey $call $item
            if (-not $key) { continue }
            if (-not $owners[$key]) { $owners[$key] = @{} }
            $owners[$key][$call.invocation_id] = $true
        }
    }
    return $owners
}

# One native event can appear in the log and in one or more old v1 archives. The call
# ID alone is not an event ID: preserve distinct results and their native measurements.
function Get-ObservationHookKey($Hook) {
    return ($Hook.runtime, $Hook.session_id, $Hook.execution_id, $Hook.event, $Hook.observed_at,
        $Hook.tool_call_id, $Hook.agent_id, $Hook.agent_result, $Hook.skill, $Hook.technical_outcome,
        $Hook.duration_ms, $Hook.tokens.input_tokens, $Hook.tokens.output_tokens,
        $Hook.tokens.cache_creation_input_tokens, $Hook.tokens.cache_read_input_tokens) -join '|'
}

function Resolve-ObservationHooks($History, $Data, [string] $FocusInvocation) {
    $calls = @{}
    $claims = [Collections.Generic.List[object]]::new()
    foreach ($call in $Data.Invocations) {
        if ($FocusInvocation -and $Data.Excluded[[string]$call.worktree_id]) { continue }
        $at = if ($call.closed_at) { $call.closed_at } else { $call.observed_at }
        if ($History -and ($at -cle $History.Since -or $at -cgt $History.Until)) { continue }
        $claims.Add($call)
        $calls[$call.invocation_id] = $call
    }
    # Keep both sets of claims. Only the retained closure receives the result if a
    # surviving part of its JSONL identifies the same invocation.
    foreach ($call in $History.Invocations.Values) {
        if ($call.closed_at -cgt $History.Until -or $calls[$call.invocation_id] -eq $call) { continue }
        $claims.Add($call)
        $calls[$call.invocation_id] = $call
    }
    $Data.Owners = Get-ObservationCallOwners $claims
    $pending = @{}
    $unassigned = [Collections.Generic.List[object]]::new()
    foreach ($hook in $Data.Hooks) {
        if ($History -and ($hook.observed_at -cle $History.Since -or $hook.observed_at -cgt $History.Until)) { continue }
        if (-not $hook.session_id -or $hook.event -notin @('PostToolUse','PostToolUseFailure','SubagentStart','SubagentStop')) {
            $unassigned.Add($hook)
            continue
        }
        $pending[(Get-ObservationHookKey $hook)] = $hook
    }
    foreach ($call in $calls.Values) {
        foreach ($hook in $call.hooks) {
            if ($History -and $hook.observed_at -cle $History.ClearedAt) { continue }
            $pending[(Get-ObservationHookKey $hook)] = $hook
        }
        $call.hooks = [Collections.Generic.List[object]]::new()
    }
    foreach ($key in $History.AmbiguousHooks.Keys) {
        $pending.Remove($key)
        $unassigned.Add($History.AmbiguousHooks[$key])
        $Data.Coverage.ambiguous_call++
    }
    # A model request, session or turn is never an ownership key. A result can carry
    # both IDs, so consider the union of their claims before assigning any counters.
    foreach ($eventKey in $pending.Keys) {
        $hook = $pending[$eventKey]
        $matchesById = @{}
        foreach ($field in 'tool_call_id','agent_id') {
            if (-not $hook[$field] -or -not $hook.session_id) { continue }
            if ($field -eq 'agent_id' -and -not $hook.agent_result -and $hook.event -notin @('SubagentStart','SubagentStop')) { continue }
            if ($field -eq 'tool_call_id' -and $hook.event -notin @('PostToolUse','PostToolUseFailure')) { continue }
            $key = "$($hook.runtime)|$($hook.session_id)|$field|$($hook[$field])"
            foreach ($id in $Data.Owners[$key].Keys) { $matchesById[$id] = $calls[$id] }
        }
        if ($matchesById.Count -eq 1) { @($matchesById.Values)[0].hooks.Add($hook); continue }
        $unassigned.Add($hook)
        if ($matchesById.Count -gt 1) {
            $Data.Coverage.ambiguous_call++
            # Only retained closures can contribute to the archive. Keep a disputed
            # event outside either invocation, never as two attributed results.
            foreach ($id in $matchesById.Keys) {
                if ($History -and $History.Invocations[$id] -and $hook.observed_at -cgt $History.Since) {
                    $History.AmbiguousHooks[$eventKey] = $hook
                    break
                }
            }
        }
    }
    $Data.Hooks = $unassigned
}

function Merge-ObservationHistory($History, $Data, [string] $FocusInvocation) {
    $calls = @{}
    foreach ($call in $Data.Invocations) { $calls[$call.invocation_id] = $call }
    foreach ($kind in $historyKinds) {
        foreach ($row in $Data[$kind]) {
            if ($FocusInvocation -and $Data.Excluded[[string]$row.worktree_id]) { continue }
            $key = Get-ObservationKey $kind $row
            $old = $History[$kind][$key]
            if ($kind -eq 'Invocations') {
                if ($old -or ($FocusInvocation -and $key -cne $FocusInvocation)) { continue }
            } elseif ($kind -eq 'Batches') {
                # A resumption can reopen a blocked batch. Its base and first review persist across
                # cycles. An old branch copy without a live worktree cannot supersede the close.
                $prior = if ($old) { $old } else { $History.Reopened[$key] }
                if ($prior -and (-not $row.worktree_id -or $prior.cycle -gt $row.cycle)) { continue }
                Merge-ObservationFindings $row $prior $calls $History.Since
                $last = $row.rounds[-1]
                if ($last.cycle -eq $row.cycle -and $last.conflict) { [void] $row.Remove('invocation_id') }
                if ($prior -and (-not $old -or $old.cycle -lt $row.cycle)) {
                    # Preserve only earlier rounds, with the original expiry. The reopened batch
                    # has no current verdict or closer until its new cycle actually closes.
                    $History[$kind].Remove($key)
                    if ($row.closed_at) { $History.Reopened.Remove($key) }
                    else {
                        $History.Reopened[$key] = @{ plan = $row.plan; batch = $row.batch; base = $row.base
                            cycle = $row.cycle; closed_at = $prior.closed_at
                            rounds = @($row.rounds | Where-Object { $_.cycle -lt $row.cycle }) }
                    }
                    $History.Changed = $true
                    $old = $null
                }
            } elseif ($old) { Merge-ObservationOwner $row $old }
            if (-not $row.closed_at) { continue }
            if ($old) {
                $row.closed_at = $old.closed_at
                if (-not $row.invocation_id -and -not $row.conflict -and
                    -not ($kind -eq 'Batches' -and $row.rounds[-1].conflict)) {
                    # A later finding can establish authorship without identifying the closer.
                    if ($kind -ne 'Batches' -or $row.rounds[-1].commit -cne $old.rounds[-1].commit) { continue }
                    $row.invocation_id = $old.invocation_id
                    Copy-ObservationDimensions $row $old
                }
            }
            if ($row.closed_at -cle $History.Since -or $row.closed_at -cgt $History.Until) { continue }
            if ($kind -ne 'Invocations' -and $row.invocation_id) {
                Copy-ObservationDimensions $row $calls[$row.invocation_id]
            }
            $History[$kind][$key] = $row
            $History.Changed = $true
        }
    }
    Resolve-ObservationHooks $History $Data $FocusInvocation
}

function Get-ObservationFindingOrigin($Finding, $ById) {
    if (-not $Finding.source_invocation_id -or $Finding.source_conflict) { return }
    if ($Finding.skill) { return $Finding }
    # Live rounds and older aggregates may only have the verified source ID.
    return $ById[$Finding.source_invocation_id]
}

function Get-DailyObservationGroup($Groups, $Day, $Owner) {
    $key = "$Day|$($Owner.skill)|$($Owner.skill_sha256)|$($Owner.toolkit_version)|$($Owner.runtime)"
    if (-not $Groups[$key]) {
        $group = @{ day = $Day; skill = $Owner.skill; skill_sha256 = $Owner.skill_sha256
            toolkit_version = $Owner.toolkit_version; runtime = $Owner.runtime; outcomes = @{}
            activities = @{}; reasons = @{}; task_outcomes = @{}
            first_pass = 0; first_evaluable = 0; final_pass = 0; final_evaluable = 0 }
        foreach ($name in $historyKinds) { $group[$name] = [Collections.Generic.List[object]]::new() }
        $Groups[$key] = $group
    }
    return $Groups[$key]
}

function Get-DailyObservationGroups($History) {
    $groups = @{}
    foreach ($kind in $historyKinds) {
        foreach ($row in $History[$kind].Values) {
            $day = $row.closed_at.Substring(0, 10)
            $group = Get-DailyObservationGroup $groups $day $row
            $group[$kind].Add($row)
            switch ($kind) {
                'Invocations' {
                    $group.outcomes[$row.outcome]++
                    foreach ($item in $row.activities) { $group.activities[$item.activity]++ }
                }
                'Executions' { $group.task_outcomes[$row.outcome]++ }
                'Batches' {
                    if ($row.first_pass -is [bool]) { $group.first_evaluable++; $group.first_pass += [int]$row.first_pass }
                    if ($row.final_pass -is [bool]) { $group.final_evaluable++; $group.final_pass += [int]$row.final_pass }
                    foreach ($round in $row.rounds) {
                        foreach ($finding in $round.findings) {
                            $origin = Get-ObservationFindingOrigin $finding $History.Invocations
                            $cause = Get-DailyObservationGroup $groups $day $origin
                            $cause.reasons[$finding.reason]++
                        }
                    }
                }
            }
        }
    }
    return $groups.Values
}

function Save-ObservationHistory($History) {
    $stored = @{ schema_version = 1; cleared_at = $History.ClearedAt; groups = @(Get-DailyObservationGroups $History) }
    if ($History.Reopened.Count) { $stored.reopened = @($History.Reopened.Values) }
    if ($History.AmbiguousHooks.Count) { $stored.ambiguous_hooks = @($History.AmbiguousHooks.Values) }
    # Git values can be wrapped PSObjects. Serialize their projected values, never PS metadata.
    $bytes = $encoding.GetBytes(($stored | ConvertTo-Json -Compress -Depth 16))
    $temp = Join-Path $History.Directory ("history.$([guid]::NewGuid().ToString('N')).tmp")
    $stream = [IO.File]::Open($temp, 'CreateNew', 'Write', 'None')
    try {
        try {
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush($true)
        } finally { $stream.Dispose() }
        # Windows PowerShell otherwise coerces $null to an empty (invalid) backup path.
        if ([IO.File]::Exists($History.File)) { [IO.File]::Replace($temp, $History.File, [NullString]::Value) }
        else { [IO.File]::Move($temp, $History.File) }
    } finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
}

function Update-ObservationHistory([string] $Repository, [string] $FocusInvocation, [switch] $Clear) {
    # Git and the logs are read outside the clone-wide lock. Each concurrent closer merges only
    # after loading the latest published snapshot, including any intervening clear.
    if ($FocusInvocation) {
        $data = Get-ObservationData -Repository $Repository -FocusInvocation $FocusInvocation -DeferHooks
        $call = $data.Invocations | Where-Object { $_.invocation_id -ceq $FocusInvocation }
        # A task or verdict may close before the invocation. Merge checks each row's own
        # closed_at and cutoff, so an open call never enters the archive.
        if (-not $call) { return }
    }
    $history = New-ObservationHistory $Repository
    if (-not [IO.Directory]::Exists($history.Directory)) { return }
    if (-not $Clear) {
        if ($history.Directory -ne $PSScriptRoot -or $history.Config.enabled -isnot [bool] -or -not $history.Config.enabled) { return }
        if ($FocusInvocation -and $history.Config.ContainsKey('runtimes') -and
            $call.runtime -cnotin $history.Config.runtimes) { return }
    }
    $name = Get-ObservationHash $history.File.ToLowerInvariant()
    $mutex = [Threading.Mutex]::new($false, "Global\AIsyObservability-History-$name")
    try {
        try { $locked = $mutex.WaitOne(10000) } catch [Threading.AbandonedMutexException] { $locked = $true }
        if (-not $locked) { throw 'local aggregates are busy' }
        try {
            if ($Clear) {
                $history.ClearedAt = [DateTime]::UtcNow.ToString('o')
                $history.Changed = $true
            } else {
                Read-ObservationHistory $history
                if ($FocusInvocation) { Merge-ObservationHistory $history $data $FocusInvocation }
            }
            if ($history.Changed) { Save-ObservationHistory $history }
        } finally { $mutex.ReleaseMutex() }
    } finally { $mutex.Dispose() }
}

# Read-only report input. The retained population includes unresolved starts (unknown outcome).
# Active contains only work attached to a live worktree, never a fallback branch or main copy.
function Get-ObservationSummary([string] $Repository = $root, [int] $TimeoutMinutes = 60) {
    $livePlans = @{}
    $data = Get-ObservationData -Repository $Repository -TimeoutMinutes $TimeoutMinutes -LivePlans $livePlans -DeferHooks
    $history = New-ObservationHistory $Repository
    Read-ObservationHistory $history
    Merge-ObservationHistory $history $data
    $summary = @{ Coverage = $data.Coverage; RetainedSince = $history.Since; Until = $history.Until
        RetentionDays = $history.RetentionDays; Active = @{}; Owners = $data.Owners }
    $summary.Hooks = @($data.Hooks | Where-Object { $_.observed_at -cgt $history.Since -and $_.observed_at -cle $history.Until })
    $summary.Tasks = @($data.Tasks | Where-Object { $_.source -eq 'worktree' })
    $summary.Active.Tasks = $summary.Tasks
    # A missing or invalid review on the authoritative live plan cannot be replaced by an old
    # approval. This is a read-time exclusion only. Retiring the origin leaves the archive intact.
    $liveBatches = @{}
    foreach ($call in $data.Invocations) {
        $old = $history.Invocations[$call.invocation_id]
        # Count each proof gap once, from the retained evidence even after the log expires.
        if ($call.missing_proof -and ($old.missing_proof -or $old.outcome -in @('completed','partial'))) {
            $summary.Coverage.missing_proof--
        }
    }
    foreach ($row in $history.Invocations.Values) {
        if ($row.skill -eq 'aisy-implement-feature' -and $row.outcome -in @('completed','partial') -and
            -not (Test-ObservationDelivery $row $row $livePlans $data.Batches)) {
            $row.outcome = 'unknown'
            [void] $row.Remove('evidence')
            $row.missing_proof = $true
        }
        if ($row.missing_proof) { $summary.Coverage.missing_proof++ }
    }
    if (-not $summary.Coverage.missing_proof) { $summary.Coverage.Remove('missing_proof') }
    foreach ($batch in $data.Batches) { $liveBatches[(Get-ObservationKey 'Batches' $batch)] = $true }
    foreach ($key in @($history.Batches.Keys)) {
        $batch = $history.Batches[$key]
        if ($livePlans["$($batch.worktree_id)|$($batch.plan)"] -and -not $liveBatches[$key]) { $history.Batches.Remove($key) }
    }
    foreach ($kind in $historyKinds) {
        $items = [Collections.Generic.List[object]]::new()
        $active = [Collections.Generic.List[object]]::new()
        foreach ($row in $history[$kind].Values) { if ($row.closed_at -cle $history.Until) { $items.Add($row) } }
        foreach ($row in $data[$kind]) {
            if ($row.closed_at -or $history[$kind].ContainsKey((Get-ObservationKey $kind $row))) { continue }
            if ($kind -ne 'Batches' -and ($row.observed_at -cle $history.Since -or $row.observed_at -cgt $history.Until)) { continue }
            $live = $row.worktree_id -and $data.Worktrees[$row.worktree_id]
            if ($kind -ne 'Batches' -or $live) { $items.Add($row) }
            if ($live -and ($kind -ne 'Executions' -or $row.rule -in @('D7','D8'))) { $active.Add($row) }
        }
        $summary[$kind] = $items.ToArray()
        $summary.Active[$kind] = $active.ToArray()
    }
    # Count the deduplicated retained work, including disputes absent from surviving logs.
    foreach ($attempt in $summary.Executions) {
        if ($attempt.conflict) { $summary.Coverage.conflict++ }
    }
    foreach ($batch in $summary.Batches) {
        if (-not $batch.invocation_id) { $summary.Coverage.unattributed_batch++ }
        foreach ($round in $batch.rounds) {
            if ($round.conflict -and $round.closed_at -cgt $history.Since -and
                $round.closed_at -cle $history.Until) { $summary.Coverage.conflict++ }
        }
    }
    return $summary
}

# --- Read-only Markdown report -----------------------------------------------------------------------
# Keep the script ASCII for Windows PowerShell 5.1 without a BOM. Render accents on stdout.
$oAcute = [char]0xF3
$iAcute = [char]0xED
$eAcute = [char]0xE9
$uAcute = [char]0xFA

function Get-ObservationPeriod([string] $From, [string] $To) {
    $bounds = @{ From = ''; To = '' }
    foreach ($name in 'From','To') {
        $value = if ($name -eq 'From') { $From } else { $To }
        if (-not $value) { continue }
        if ($value -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}(T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,7})?Z)?\z') { throw 'invalid UTC date' }
        if ($value.Length -eq 10) {
            $value += if ($name -eq 'From') { 'T00:00:00Z' } else { 'T23:59:59.9999999Z' }
        }
        $bounds[$name] = [DateTime]::Parse($value, [Globalization.CultureInfo]::InvariantCulture, 'RoundtripKind').ToString('o')
    }
    if ($bounds.To -and $bounds.From -cgt $bounds.To) { throw 'reversed UTC dates' }
    return $bounds
}

# Report one row per batch with a dated verdict. A later closure (or an in-progress
# round) must not displace earlier verdicts or change the retained daily bases.
function Select-ObservationBatches($Batches, $InPeriod) {
    foreach ($batch in $Batches) {
        $rounds = @($batch.rounds | Where-Object $InPeriod)
        if (-not $rounds.Count) { continue }
        $row = @{ plan = $batch.plan; batch = $batch.batch; base = $batch.base; rounds = $rounds
            first_in_period = $rounds[0].closed_at -ceq $batch.rounds[0].closed_at }
        if ($row.first_in_period) { $row.first_pass = $batch.first_pass }
        if ($batch.closed_at -and @($batch | Where-Object $InPeriod).Count) {
            $row.closed_at = $batch.closed_at
            $row.final_pass = $batch.final_pass
            $row.invocation_id = $batch.invocation_id
            Copy-ObservationDimensions $row $batch
        } else {
            $row.invocation_id = $rounds[-1].invocation_id
        }
        $row
    }
}

function Format-ObservationRate($Label, $Cases, $Evaluable, $Passed) {
    $rate = if ($Evaluable) { "$Passed/$Evaluable" } else { 'no disponible' }
    "| $Label | $rate | $($Cases - $Evaluable) |"
}

function Format-ObservationRates($Calls, $Batches) {
    $outcomes = @{}
    foreach ($call in $Calls) {
        if ($call.outcome -in @('completed','partial','blocked','abandoned')) { $outcomes[$call.outcome]++ }
        else { $outcomes.unknown++ }
    }
    $initial = @($Batches | Where-Object { $_.first_in_period })
    $first = @($initial | Where-Object { $_.first_pass -is [bool] })
    $final = @($Batches | Where-Object { $_.final_pass -is [bool] })
    ''
    '| Indicador | Casos favorables/evaluables | Sin datos |'
    '|---|---:|---:|'
    Format-ObservationRate "Finalizaci${oAcute}n" $Calls.Count ($Calls.Count - $outcomes.unknown) ([int]$outcomes.completed)
    Format-ObservationRate "Aprobaci${oAcute}n inicial" $initial.Count $first.Count @($first | Where-Object { $_.first_pass }).Count
    Format-ObservationRate "Aprobaci${oAcute}n final" $Batches.Count $final.Count @($final | Where-Object { $_.final_pass }).Count
    ''
    "Invocaciones ($($Calls.Count)). Completadas $([int]$outcomes.completed), parciales $([int]$outcomes.partial), " +
        "bloqueadas $([int]$outcomes.blocked), abandonadas $([int]$outcomes.abandoned), desconocidas $([int]$outcomes.unknown)."
}

# A group's identity is the effective copy. A release label only applies to the row that verified it.
function Get-ObservationReportGroup($Groups, $Owner) {
    $key = "$($Owner.skill)|$($Owner.runtime)|$($Owner.skill_sha256)"
    if (-not $Groups[$key]) {
        $group = @{ Skill = $Owner.skill; Runtime = $Owner.runtime; Digest = $Owner.skill_sha256 }
        foreach ($kind in 'Invocations','Batches','Executions','Findings') {
            $group[$kind] = [Collections.Generic.List[object]]::new()
        }
        $Groups[$key] = $group
    }
    return $Groups[$key]
}

function Format-ObservationValue($Value) {
    if ($null -eq $Value -or $Value -is [string] -and -not $Value) { return 'sin datos' }
    return [Convert]::ToString($Value, [Globalization.CultureInfo]::InvariantCulture)
}

function Format-ObservationCalls($Calls, $Owners) {
    $details = [Collections.Generic.List[string]]::new()
    $tools = [Collections.Generic.List[string]]::new()
    $activities = @{ iteration = 'iteraciones'; retry = 'reintentos'; clarification = 'aclaraciones'
        decision = 'decisiones'; intervention = 'intervenciones'; resume = 'reanudaciones' }
    $totals = @{}
    $activityCases = 0
    ''
    "| Invocaci${oAcute}n | Resultado | Evidencia | Toolkit verificado | Duraci${oAcute}n (ms) | Herramientas (ID) | Delegaciones (ID) |"
    '|---|---|---|---|---:|---:|---:|'
    foreach ($call in ($Calls | Sort-Object { $_.observed_at }, { $_.invocation_id })) {
        $id = $call.invocation_id
        $counts = @{ tool = @{}; agent = @{} }
        if ($call.activities.Count) { $activityCases++ }
        $trail = @(foreach ($item in $call.activities) {
            if ($item.activity -in @('tool','agent')) {
                $key = Get-ObservationCallKey $call $item
                if ($key -and $Owners[$key].Count -eq 1 -and $Owners[$key][$id]) { $counts[$item.activity][$key] = $true }
                continue
            }
            if ($activities[$item.activity]) { $totals[$item.activity]++ }
            if ($item.linked -eq $false) { continue }
            if (-not $activities[$item.activity] -and $item.activity -notin @('selection','task','artifact','delivery')) { continue }
            $context = @($item.activity)
            if ($item.decision) { $context += "D$($item.decision)" }
            if ($item.plan) { $context += $item.plan }
            if ($item.task) { $context += $item.task }
            if ($item.artifact) { $context += $item.artifact }
            $context -join ' '
        })
        if ($call.parent_id) { $details.Add("- $id / llamada desde $($call.parent_id)") }
        if ($trail.Count) { $details.Add("- $id / " + ($trail -join ' > ')) }
        $toolCount = if ($counts.tool.Count) { $counts.tool.Count }
        $agents = if ($counts.agent.Count) { $counts.agent.Count }
        $tag = if ($call.skill_sha256) { $call.toolkit_version }
        "| $id | $($call.outcome) | $(Format-ObservationValue $call.evidence) | $(Format-ObservationValue $tag) | " +
            "$(Format-ObservationValue $call.duration_ms) | $(Format-ObservationValue $toolCount) | $(Format-ObservationValue $agents) |"
        # Only hooks already joined by the reader. Each Agent result has its own native counters.
        foreach ($hook in $call.hooks) {
            if ($call.runtime -ne 'claude' -or $hook.event -notin @('PostToolUse','PostToolUseFailure')) { continue }
            $cells = foreach ($field in 'input_tokens','output_tokens','cache_creation_input_tokens','cache_read_input_tokens') {
                $value = if ($hook.agent_result -and $hook.tokens) { $hook.tokens[$field] }
                Format-ObservationValue $value
            }
            $type = if ($hook.agent_result) { 'Agent' } else { $hook.event }
            $tools.Add("| $id | $type | $(Format-ObservationValue $hook.duration_ms) | " + ($cells -join ' | ') + ' |')
        }
    }
    ''
    "Actividad registrada en $activityCases de $($Calls.Count) invocaciones."
    if ($totals.Count) {
        $signals = foreach ($key in ($totals.Keys | Sort-Object)) { "$($activities[$key]) $($totals[$key])" }
        "Eventos registrados. $($signals -join ', ')."
    }
    if ($details.Count) { ''; $details.ToArray() }
    ''
    if ($tools.Count) {
        "Medidas por evento de herramienta de Claude. Tokens por resultado de Agent."
        ''
        "| Invocaci${oAcute}n | Evento | Herramienta (ms) | input_tokens | output_tokens | cache_creation_input_tokens | cache_read_input_tokens |"
        '|---|---|---:|---:|---:|---:|---:|'
        $tools.ToArray()
    } else { 'Sin datos atribuibles de tiempo de herramienta o tokens.' }
}

function Format-ObservationWork($Group) {
    if ($Group.Executions.Count) {
        ''
        "| Plan y tarea | Serie / intento | Regla | Resultado | Causa de parada | Invocaci${oAcute}n | Toolkit verificado |"
        '|---|---|---|---|---|---|---|'
        foreach ($attempt in ($Group.Executions | Sort-Object { $_.series_id }, { $_.exec })) {
            $tag = if ($attempt.skill_sha256) { $attempt.toolkit_version }
            "| $($attempt.plan) $($attempt.task) | $($attempt.series_id) / $($attempt.exec) | $($attempt.rule) | " +
                "$($attempt.outcome) | $(Format-ObservationValue $attempt.cause) | $(Format-ObservationValue $attempt.invocation_id) | $(Format-ObservationValue $tag) |"
        }
    }
    if ($Group.Batches.Count) {
        $closed = @($Group.Batches | Where-Object { $_.closed_at }).Count
        $rounds = 0
        $findings = 0
        $corrections = 0
        ''
        "| Plan y lote | Ciclo | Ronda | Dictamen | Hallazgos | Invocaci${oAcute}n de la ronda | Toolkit al cierre |"
        '|---|---:|---:|---|---:|---|---|'
        foreach ($batch in ($Group.Batches | Sort-Object { $_.plan }, { $_.batch }, { $_.base })) {
            $tag = if ($batch.skill_sha256) { $batch.toolkit_version }
            foreach ($round in $batch.rounds) {
                $rounds++
                $findings += $round.findings.Count
                foreach ($finding in $round.findings) { if ($finding.correction) { $corrections++ } }
                "| $($batch.plan) L$($batch.batch) | $($round.cycle) | $($round.round) | $($round.result) | $($round.findings.Count) | " +
                    "$(Format-ObservationValue $round.invocation_id) | $(Format-ObservationValue $tag) |"
            }
        }
        ''
        "Lotes cerrados $closed, rondas $rounds, hallazgos $findings, con correcci${oAcute}n documentada $corrections."
        if ($closed -lt $Group.Batches.Count) { "Lotes sin cierre en el periodo $($Group.Batches.Count - $closed)." }
    }
    if ($Group.Findings.Count) {
        $reasons = @{}
        ''
        "#### Origen de los hallazgos"
        ''
        "| Plan / lote / ciclo / ronda / hallazgo | Tarea afectada | Motivo | Invocaci${oAcute}n de origen | Commit de correcci${oAcute}n |"
        '|---|---|---|---|---|'
        foreach ($entry in ($Group.Findings | Sort-Object { $_.Key })) {
            $item = $entry.Item
            $reasons[$item.reason]++
            $origin = if ($item.source_invocation_id) { $item.source_invocation_id } else { 'sin atribuir' }
            "| $($entry.Key) | $(Format-ObservationValue $item.task) | $($item.reason) | $origin | $(Format-ObservationValue $item.correction) |"
        }
        ''
        $counts = foreach ($key in ($reasons.Keys | Sort-Object)) { "$key $($reasons[$key])" }
        "Hallazgos por motivo ($($Group.Findings.Count)). $($counts -join ', ')."
    }
}

function Format-ObservationReport($Summary, [int] $Number = 1, [string] $From, [string] $To) {
    $bounds = Get-ObservationPeriod $From $To
    $since = $Summary.RetainedSince
    $until = $Summary.Until
    $bracket = '('
    if ($bounds.From -cgt $since) { $since = $bounds.From; $bracket = '[' }
    if ($bounds.To -and $bounds.To -clt $until) { $until = $bounds.To }
    # The retained lower bound is exclusive. A user-specified instant inside retention is inclusive.
    $inPeriod = {
        $at = if ($_.closed_at) { $_.closed_at } else { $_.observed_at }
        $at -and $at -cgt $Summary.RetainedSince -and $at -cge $since -and $at -cle $until
    }
    $byId = @{}
    foreach ($call in $Summary.Invocations) { $byId[$call.invocation_id] = $call }
    $owners = if ($Summary.Owners -is [Collections.IDictionary]) { $Summary.Owners } else { Get-ObservationCallOwners $Summary.Invocations }
    $groups = @{}
    $period = @{}
    foreach ($kind in 'Invocations','Batches','Executions','Hooks') {
        if ($kind -eq 'Batches') { $period.Batches = @(Select-ObservationBatches $Summary.Batches $inPeriod) }
        else { $period[$kind] = @($Summary[$kind] | Where-Object $inPeriod) }
        if ($kind -eq 'Hooks') { continue }
        foreach ($row in $period[$kind]) {
            $owner = if ($row.skill) { $row } else { $byId[[string]$row.invocation_id] }
            $group = Get-ObservationReportGroup $groups $owner
            $group[$kind].Add($row)
            if ($kind -ne 'Batches') { continue }
            # A verdict's owner and the intervention that caused a finding may be different.
            foreach ($round in $row.rounds) {
                foreach ($finding in $round.findings) {
                    $origin = Get-ObservationReportGroup $groups (Get-ObservationFindingOrigin $finding $byId)
                    $key = "$($row.plan) L$($row.batch) C$($round.cycle) R$($round.round) H$($finding.finding)"
                    $origin.Findings.Add(@{ Key = $key; Item = $finding })
                }
            }
        }
    }

    "## Repositorio $Number"
    ''
    "Retenci${oAcute}n local de $($Summary.RetentionDays) d${iAcute}as. Intervalo UTC conservado ($($Summary.RetainedSince), $($Summary.Until)]."
    if ($since -cgt $until -or $since -ceq $until -and $bracket -eq '(') {
        'Periodo solicitado fuera del intervalo conservado.'
    } else {
        "Periodo del informe en UTC $bracket$since, $until]. Se usa el cierre o, si falta, el inicio o la fecha del evento."
    }
    ''
    '### Cobertura'
    ''
    $known = @($period.Invocations | Where-Object { $_.skill_sha256 }).Count
    $closed = @($period.Batches | Where-Object { $_.closed_at })
    $linked = @($closed | Where-Object { $_.invocation_id }).Count
    $linkedAttempts = @($period.Executions | Where-Object { $_.invocation_id }).Count
    "Invocaciones con huella $known de $($period.Invocations.Count). " +
        "Lotes cerrados con invocaci${oAcute}n acreditada $linked de $($closed.Count). " +
        "Ejecuciones de tarea vinculadas $linkedAttempts de $($period.Executions.Count)."
    ''
    if ($Summary.Coverage.Count) {
        '**Cobertura parcial.** Incidencias del lector en las fuentes disponibles, sin filtro temporal.'
        ''
        foreach ($key in ($Summary.Coverage.Keys | Sort-Object)) { "- $key / $($Summary.Coverage[$key])" }
        if ($Summary.Coverage.unreadable) {
            "- Se omitieron or${iAcute}genes ilegibles o inseguros. Puede incluir worktrees que Windows marca como ReparsePoint."
        }
        ''
    }
    "Hooks sin atribuir en el periodo ($($period.Hooks.Count)). Compartir turno o tener ${eAcute}xito en una llamada no acredita el resultado de la skill."
    $native = $period.Hooks | Group-Object {
        @($_.runtime, $_.event, $_.technical_outcome, $_.skill).Where({ $_ }) -join ' / '
    }
    foreach ($set in ($native | Sort-Object Name)) { "- $($set.Name) / $($set.Count)" }
    ''
    '### Resultados del periodo'
    ''
    "La finalizaci${oAcute}n mide las invocaciones completadas entre las de resultado conocido. " +
        "Requiere una entrega verificada o un cierre conversacional acreditado. " +
        "La aprobaci${oAcute}n inicial cuenta PASS entre los lotes con PASS o CHANGES_REQUESTED en su primera ronda dentro del periodo. " +
        "La final cuenta los aprobados entre los aprobados o bloqueados en el periodo. Los lotes sin cierre figuran sin datos finales."
    Format-ObservationRates $period.Invocations $period.Batches
    ''
    "Compare solo huellas conocidas de la misma skill, runtime y repositorio. Los totales describen el periodo. " +
        "Las herramientas y delegaciones cuentan ID distintos y sin conflicto por invocaci${oAcute}n. " +
        "La ausencia de un evento o contador indica falta de datos."
    ''
    "**Retrabajo.** Las rondas y sus hallazgos se filtran por fecha del dictamen. " +
        "Cada lote se asigna a la invocaci${oAcute}n de cierre o, si falta el cierre, a la de su ${uAcute}ltimo dictamen del periodo. " +
        "Los motivos se agrupan por la intervenci${oAcute}n de origen acreditada. " +
        "La tarea afectada no implica autor${iAcute}a. Las decisiones y esperas no se cuentan como correcciones."
    foreach ($key in ($groups.Keys | Sort-Object)) {
        $group = $groups[$key]
        ''
        if (-not $group.Skill) { "### Sin atribuir a una skill" }
        elseif (-not $group.Digest) { "### $($group.Skill) / $($group.Runtime) / huella desconocida (fuera de comparaci${oAcute}n)" }
        else { "### $($group.Skill) / $($group.Runtime) / SHA-256 $($group.Digest)" }
        if ($group.Invocations.Count -or $group.Batches.Count) { Format-ObservationRates $group.Invocations $group.Batches }
        if ($group.Invocations.Count) { Format-ObservationCalls $group.Invocations $owners }
        Format-ObservationWork $group
    }
    ''
    '### Actividad vigente'
    ''
    $open = @($Summary.Active.Invocations | Where-Object $inPeriod)
    $attempts = @($Summary.Active.Executions | Where-Object $inPeriod)
    "Inicios sin cierre del periodo en worktrees presentes. Invocaciones $($open.Count), ejecuciones D7 o D8 $($attempts.Count)."
    foreach ($call in $open) { "- $($call.invocation_id) / $($call.skill) / $($call.runtime)" }
    ''
    "Estado actual sin filtro temporal. Tareas $($Summary.Active.Tasks.Count), lotes abiertos $($Summary.Active.Batches.Count)."
    $state = @{ ' ' = 'pendiente'; x = 'completada'; '-' = 'omitida'; blocked = 'bloqueada' }
    foreach ($task in ($Summary.Active.Tasks | Sort-Object { $_.plan }, { $_.task })) {
        "- $($task.plan) L$($task.batch) $($task.task) / $($state[$task.state])"
    }
    foreach ($batch in $Summary.Active.Batches) { "- $($batch.plan) L$($batch.batch) / ciclo $($batch.cycle) / $($batch.state)" }
    ''
}

# --- Main -------------------------------------------------------------------------------------------

$skipped = $false
$consoleEncoding = $null
if ($Worktree -and $Action -ne 'Disable') {
    Write-Output 'ERROR: -Worktree only goes with -Action Disable. Nothing was written.'
    exit 1
}
if ($Action -eq 'ClearHistory' -and $Runtime) {
    Write-Output 'ERROR: ClearHistory applies to the whole clone. Omit -Runtime. Nothing was written.'
    exit 1
}
if ($Action -ne 'Report' -and ($Repository -or $From -or $To)) {
    Write-Output 'ERROR: -Repository, -From and -To only go with -Action Report. Nothing was written.'
    exit 1
}
if ($Action -eq 'Report' -and ($Runtime -or $InvocationId)) {
    Write-Output 'ERROR: Report agrupa todos los runtimes. Omite -Runtime e -InvocationId.'
    exit 1
}
if (-not $Runtime -and $Action -notin @('Status', 'Repair', 'ClearHistory', 'Consolidate', 'Report')) {
    Write-Output "ERROR: -Action $Action needs -Runtime claude, codex or both. Nothing was written."
    exit 1
}
try {
    # Git prints paths as UTF-8.
    try { $consoleEncoding = [Console]::OutputEncoding; [Console]::OutputEncoding = $encoding } catch {}
    if ($Action -eq 'Report') {
        try { $null = Get-ObservationPeriod $From $To }
        catch {
            Write-Output 'ERROR: Usa fechas UTC yyyy-MM-dd o yyyy-MM-ddTHH:mm:ss[.fffffff]Z, con -From anterior o igual a -To.'
            exit 1
        }
        $lazy = $env:GIT_NO_LAZY_FETCH
        $prompt = $env:GIT_TERMINAL_PROMPT
        try {
            $env:GIT_NO_LAZY_FETCH = '1'
            $env:GIT_TERMINAL_PROMPT = '0'
            '# Observabilidad local de las skills'
            ''
            if (-not $Repository) {
                # On startup Windows PowerShell can fall back to PSHOME when it treats brackets
                # in the working directory as wildcards. The process still has the literal path.
                $here = $PWD.ProviderPath
                if ($here -eq $PSHOME -and [Environment]::CurrentDirectory.Contains('[')) {
                    $here = [Environment]::CurrentDirectory
                }
                $Repository = @($here)
            }
            $seen = @{}
            $number = 0
            # -File on Windows PowerShell cannot bind multiple array arguments. A Windows path
            # cannot contain a pipe. Use the input position instead of disclosing the path.
            foreach ($checkout in ($Repository -split '\|')) {
                $number++
                try {
                    if (-not $checkout) { throw 'empty checkout' }
                    $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($checkout)
                    if (-not [IO.Directory]::Exists($path)) { throw 'unavailable checkout' }
                    $common = Invoke-Git @('-C', $path, 'rev-parse', '--path-format=absolute', '--git-common-dir')
                    if ($common.Code -or -not $common.Lines[0]) { throw 'missing Git clone' }
                    if ($seen[$common.Lines[0]]) { continue }
                    $summary = Get-ObservationSummary -Repository $path
                    $section = @(Format-ObservationReport -Summary $summary -Number $number -From $From -To $To)
                    $seen[$common.Lines[0]] = $true
                    $section
                } catch {
                    "## Repositorio $number"
                    ''
                    '**Cobertura parcial.** No se pudo consultar este repositorio o su historial local.'
                    ''
                    $skipped = $true
                }
            }
        } finally {
            $env:GIT_NO_LAZY_FETCH = $lazy
            $env:GIT_TERMINAL_PROMPT = $prompt
        }
        if ($skipped) { exit 1 }
        exit 0
    }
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
        'Consolidate' {
            if ($PSScriptRoot -ne $installDirectory) { return }
            # Keep partial-clone lookups local and non-interactive, even in a foreground skill.
            $lazy = $env:GIT_NO_LAZY_FETCH
            $prompt = $env:GIT_TERMINAL_PROMPT
            try {
                $env:GIT_NO_LAZY_FETCH = '1'
                $env:GIT_TERMINAL_PROMPT = '0'
                Update-ObservationHistory -Repository $root -FocusInvocation $InvocationId
            } finally {
                $env:GIT_NO_LAZY_FETCH = $lazy
                $env:GIT_TERMINAL_PROMPT = $prompt
            }
        }
        'ClearHistory' {
            Update-ObservationHistory -Repository $root -Clear
            Write-Output 'Cleared local aggregates for this clone. Plans, reviews and source records were kept.'
        }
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
