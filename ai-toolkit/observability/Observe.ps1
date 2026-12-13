# Arguments are read by hand: a param() binding error would reach stderr, and hooks must stay silent.
# -Project is the Claude Code project root, used to confirm slash command skills and to find the session's worktree.
$Runtime = if ($args.Count -in @(2, 4) -and $args[0] -eq '-Runtime') { [string] $args[1] }
$Project = if ($args.Count -eq 4 -and $args[2] -eq '-Project') { [string] $args[3] }

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$WarningPreference = 'SilentlyContinue'
$encoding = [Text.UTF8Encoding]::new($false)

# Native events that are recorded, per runtime. Anything else is ignored.
# Codex CLI 0.174.0 hook capture was tested with a simulated local provider.
$allowedEvents = @{
    claude = @('SessionStart', 'UserPromptSubmit', 'UserPromptExpansion', 'PostToolUse', 'PostToolUseFailure',
        'SubagentStart', 'SubagentStop', 'Stop', 'StopFailure')
    codex = @('SessionStart', 'UserPromptSubmit', 'PostToolUse', 'PostModelRequest', 'SubagentStart',
        'SubagentStop', 'Stop')
}
# Native token names: never renamed or added up, because they do not measure the same across providers.
$tokenKeys = @{
    claude = @('input_tokens', 'output_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens')
    codex = @('input_tokens', 'cached_input_tokens', 'cache_write_input_tokens', 'output_tokens',
        'reasoning_output_tokens', 'total_tokens')
}
$stopFailureCodes = @('rate_limit', 'authentication_failed', 'oauth_org_not_allowed', 'account_on_hold',
    'billing_error', 'invalid_request', 'model_not_found', 'server_error', 'max_output_tokens',
    'cloud_credential_error', 'unknown')

function Test-PlainPath([string] $Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    return -not ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)
}

function Get-SafeLabel($Value) {
    if ($Value -is [string] -and
        $Value -cmatch '^[A-Za-z0-9][A-Za-z0-9_:.\-]{0,95}$' -and
        $Value -notmatch '^(sk[-_]|gh[pousr]_|github_pat_|(?:AKIA|ASIA)[A-Z0-9]{16}$|xox[baprs]-|eyJ[A-Za-z0-9_-]+\.)') {
        return $Value
    }
}

function Test-NonnegativeNumber($Value) {
    return ($Value -is [int] -or $Value -is [long] -or $Value -is [double] -or $Value -is [decimal]) -and
        $Value -ge 0 -and -not [double]::IsInfinity($Value)
}

# Not ConvertFrom-Json: Windows PowerShell 5.1 rejects objects with empty keys or keys that differ only
# in case, which tool inputs and outputs can contain. Returns nothing unless the root is an object.
function ConvertFrom-JsonObject([string] $Json) {
    Add-Type -AssemblyName System.Web.Extensions
    $serializer = [Web.Script.Serialization.JavaScriptSerializer]::new()
    $serializer.MaxJsonLength = [int]::MaxValue
    $value = $serializer.DeserializeObject($Json)
    if ($value -is [Collections.IDictionary]) { return $value }
}

# The Git directory of the worktree the session started in, found without running git: hooks fire on every
# event. Claude Code passes its project root; Codex starts the hook in the session directory.
function Get-SessionGitDirectory {
    $directory = [IO.Path]::GetFullPath($(if ($Project) { $Project } else { [Environment]::CurrentDirectory }))
    for ($level = 0; $level -le 64 -and $directory; $level++) {
        $dotGit = [IO.Path]::Combine($directory, '.git')
        if ([IO.Directory]::Exists($dotGit)) { return $dotGit }
        if ([IO.File]::Exists($dotGit)) {
            if ([IO.File]::ReadAllText($dotGit) -cnotmatch '^gitdir: ([^\r\n]+)') { throw 'unreadable .git file' }
            # Relative with worktree.useRelativePaths, and then relative to the folder that holds .git.
            return [IO.Path]::GetFullPath([IO.Path]::Combine($directory, $Matches[1]))
        }
        $directory = [IO.Path]::GetDirectoryName($directory)
    }
}

# Disable -Worktree leaves an off.<runtime> mark in the Git directory of the excluded worktree.
function Test-WorktreeExcluded {
    $gitDirectory = Get-SessionGitDirectory
    return $gitDirectory -and
        [IO.File]::Exists([IO.Path]::Combine($gitDirectory, "aisy/observability-worktree/off.$Runtime"))
}

# Hook payloads are UTF-8; [Console]::In would decode them with the console code page.
function Read-StandardInput {
    $buffer = [IO.MemoryStream]::new()
    try {
        [Console]::OpenStandardInput().CopyTo($buffer)
        return $encoding.GetString($buffer.ToArray()).TrimStart([char] 0xFEFF)
    } finally { $buffer.Dispose() }
}

# Projects a hook payload onto schema v1. Only the fields named here can reach the log: never prompts,
# responses, tool input or output, free-form error text, paths or transcripts.
function New-Record($Event, [bool] $Diagnostic) {
    $name = $Event.hook_event_name
    if ($name -isnot [string] -or $name -cnotin $allowedEvents[$Runtime]) { return }

    $isClaude = $Runtime -ceq 'claude'
    $isSkillCall = $isClaude -and $name -ceq 'PostToolUse' -and $Event.tool_name -ceq 'Skill'
    $isAgentCall = $isClaude -and $name -ceq 'PostToolUse' -and $Event.tool_name -ceq 'Agent'
    $response = $Event.tool_response
    if ($response -isnot [Collections.IDictionary]) { $response = $null }

    $record = [ordered]@{
        schema_version = 1
        observed_at = [DateTime]::UtcNow.ToString('o')
        runtime = $Runtime
        level = if ($Diagnostic) { 'diagnostic' } else { 'basic' }
        event = $name
    }
    $labels = [ordered]@{
        session_id = $Event.session_id
        execution_id = if ($isClaude) { $Event.prompt_id } else { $Event.turn_id }
        tool = $Event.tool_name
        tool_call_id = $Event.tool_use_id
        model = $Event.model
        agent_id = $Event.agent_id
        agent_type = $Event.agent_type
    }
    if ($isAgentCall) {
        # The Agent result identifies the subagent it ran, and its tokens belong to that model.
        if (-not $labels['agent_id']) { $labels['agent_id'] = $response.agentId }
        if (Get-SafeLabel $response.resolvedModel) { $labels['model'] = $response.resolvedModel }
    }
    foreach ($key in $labels.Keys) {
        $label = Get-SafeLabel $labels[$key]
        if ($label) { $record[$key] = $label }
    }

    # A skill is recorded only on the event that proves it; it is never carried over to other events.
    if ($isClaude -and $name -ceq 'UserPromptExpansion' -and $Event.expansion_type -ceq 'slash_command') {
        # The expansion hook also sees legacy commands. Confirm a local skill before classifying it.
        $skill = Get-SafeLabel $Event.command_name
        if ($Project -and $skill -and $skill -cnotmatch '[:]' -and $skill -cnotin @('.', '..')) {
            $skillFile = Join-Path $Project ".claude/skills/$skill/SKILL.md"
            if (Test-Path -LiteralPath $skillFile -PathType Leaf) { $record['skill'] = $skill }
        }
    } elseif ($isSkillCall) {
        $skill = Get-SafeLabel $Event.tool_input.skill
        if ($skill) { $record['skill'] = $skill }
    }

    if ($name -cin @('PostToolUseFailure', 'StopFailure') -or
        ($isSkillCall -and $response.success -is [bool] -and -not $response.success)) {
        $record['outcome'] = 'failed'
    } elseif ($isClaude -and $name -ceq 'PostToolUse') {
        $record['outcome'] = 'completed'
    } elseif ($name -ceq 'PostModelRequest' -and $Event.status -cin @('completed', 'failed', 'cancelled')) {
        $record['outcome'] = $Event.status
    }

    # Metrics are copied only when the runtime reports them. Nothing is estimated or derived.
    if ($isClaude -and $name -cin @('PostToolUse', 'PostToolUseFailure') -and
        (Test-NonnegativeNumber $Event.duration_ms)) {
        $record['duration_ms'] = $Event.duration_ms
    }
    $usage = if ($isAgentCall) { $response.usage } elseif ($name -ceq 'PostModelRequest') { $Event.token_usage }
    $tokens = [ordered]@{}
    foreach ($key in $tokenKeys[$Runtime]) {
        $count = $usage.$key
        if (($count -is [int] -or $count -is [long]) -and $count -ge 0) { $tokens[$key] = $count }
    }
    if ($tokens.Count) { $record['tokens'] = $tokens }

    # Fixed classifications only. Error messages are free-form and can embed commands, paths or secrets.
    if ($Diagnostic) {
        if ($name -ceq 'PostToolUseFailure') {
            $record['error'] = [ordered]@{ type = 'tool_failure' }
            if ($Event.is_interrupt -is [bool]) { $record['error']['interrupted'] = $Event.is_interrupt }
        } elseif ($name -ceq 'StopFailure') {
            $record['error'] = [ordered]@{ type = 'stop_failure' }
            if ($Event.error -is [string] -and $Event.error -cin $stopFailureCodes) {
                $record['error']['code'] = $Event.error
            }
        } elseif ($name -ceq 'PostModelRequest' -and $record['outcome'] -ceq 'failed') {
            $record['error'] = [ordered]@{ type = 'model_request' }
        }
    }
    return $record
}

function Get-WriterKey([string] $Directory, [string] $Session) {
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        $identity = "$Directory|${Runtime}|$Session"
        return ([BitConverter]::ToString($hasher.ComputeHash($encoding.GetBytes($identity)))).Replace('-', '').ToLowerInvariant()
    } finally { $hasher.Dispose() }
}

function Enter-WriterLock([Threading.Mutex] $Mutex, [int] $WaitMilliseconds) {
    try { return $Mutex.WaitOne($WaitMilliseconds) }
    catch [Threading.AbandonedMutexException] { return $true }
}

# Deletes expired closed files only. Closed means a rotated segment (<key>.<guid>.jsonl), which is never
# reopened, or a <key>.current.jsonl without writes for the whole retention period: an ended or abandoned
# session. A file whose writer holds the mutex is skipped.
function Remove-ExpiredSegments([string] $Directory, [DateTime] $Cutoff) {
    foreach ($file in Get-ChildItem -LiteralPath $Directory -Filter '*.jsonl' -File) {
        if ($file.LastWriteTimeUtc -gt $Cutoff) { continue }
        if ($file.Name -cnotmatch '^([a-f0-9]{64})\.(?:current|[a-f0-9]{32})\.jsonl$') { continue }
        $mutex = [Threading.Mutex]::new($false, "AIsyObservability-$($Matches[1])")
        try {
            if (-not (Enter-WriterLock $mutex 0)) { continue }
            try {
                if (Test-PlainPath $file.FullName) {
                    $current = Get-Item -LiteralPath $file.FullName -ErrorAction SilentlyContinue
                    if ($current -and $current.LastWriteTimeUtc -le $Cutoff) {
                        [IO.File]::Delete($current.FullName)
                    }
                }
            } catch {
                # Another process can remove the file or an OS policy can prevent cleanup.
            } finally { $mutex.ReleaseMutex() }
        } finally { $mutex.Dispose() }
    }
}

try {
    if ($Runtime -cnotin @('claude', 'codex')) { return }
    # Capture is off unless the local config says exactly "enabled": true. Check it before reading the event.
    $configPath = Join-Path $PSScriptRoot 'config.local.json'
    if (-not (Test-PlainPath $PSScriptRoot) -or -not (Test-PlainPath $configPath) -or
        -not [IO.File]::Exists($configPath)) { return }
    $config = ConvertFrom-JsonObject ([IO.File]::ReadAllText($configPath))
    if ($config.enabled -isnot [bool] -or -not $config.enabled) { return }
    # Installations from before "runtimes" existed have no such key and keep capturing both.
    if ($config.ContainsKey('runtimes') -and
        ($config['runtimes'] -isnot [array] -or $Runtime -cnotin $config['runtimes'])) { return }
    if (Test-WorktreeExcluded) { return }
    $eventData = ConvertFrom-JsonObject (Read-StandardInput)
    $record = New-Record $eventData ($config.level -ceq 'diagnostic')
    if (-not $record) { return }

    $rotationBytes = 10MB
    if (($config.rotationBytes -is [int] -or $config.rotationBytes -is [long]) -and $config.rotationBytes -gt 0) {
        $rotationBytes = $config.rotationBytes
    }
    $retentionDays = 7
    if ($config.retentionDays -is [int] -and $config.retentionDays -gt 0 -and $config.retentionDays -le 36500) {
        $retentionDays = $config.retentionDays
    }

    $logDirectory = Join-Path $PSScriptRoot 'logs'
    if (-not (Test-PlainPath $logDirectory)) { return }
    [void] [IO.Directory]::CreateDirectory($logDirectory)
    if ($record.event -eq 'SessionStart') {
        Remove-ExpiredSegments $logDirectory ([DateTime]::UtcNow.AddDays(-$retentionDays))
    }

    # A session is one logical writer. Unidentified writers never share a file.
    # Only <key>.current.jsonl receives writes; rotation renames it into a closed segment.
    $writerId = $record['session_id']
    if (-not $writerId) { $writerId = [guid]::NewGuid().ToString('N') }
    $key = Get-WriterKey $logDirectory $writerId
    $activeFile = Join-Path $logDirectory "$key.current.jsonl"
    $mutex = [Threading.Mutex]::new($false, "AIsyObservability-$key")
    $rotated = $false
    try {
        if (-not (Enter-WriterLock $mutex 1000)) { return }
        try {
            if (-not (Test-PlainPath $activeFile)) { return }
            $line = ($record | ConvertTo-Json -Depth 4 -Compress) + "`n"
            $currentBytes = if ([IO.File]::Exists($activeFile)) { ([IO.FileInfo]::new($activeFile)).Length } else { 0 }
            if ($currentBytes -gt 0 -and
                ($currentBytes -ge $rotationBytes -or $currentBytes + $encoding.GetByteCount($line) -gt $rotationBytes)) {
                $segment = Join-Path $logDirectory "$key.$([guid]::NewGuid().ToString('N')).jsonl"
                [IO.File]::Move($activeFile, $segment)
                $rotated = $true
            }
            $stream = [IO.File]::Open($activeFile, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite,
                [IO.FileShare]::Read)
            try {
                # A hook killed mid-write can leave a truncated line; do not glue this record to it.
                # Reading the last byte also leaves the stream positioned at the end.
                if ($stream.Length -gt 0) {
                    [void] $stream.Seek(-1, [IO.SeekOrigin]::End)
                    if ($stream.ReadByte() -ne 10) { $line = "`n$line" }
                }
                $bytes = $encoding.GetBytes($line)
                $stream.Write($bytes, 0, $bytes.Length)
            } finally { $stream.Dispose() }
        } finally { $mutex.ReleaseMutex() }
    } finally { $mutex.Dispose() }

    if ($rotated) {
        Remove-ExpiredSegments $logDirectory ([DateTime]::UtcNow.AddDays(-$retentionDays))
    }
} catch {
    # The hook must stay silent and fail open, including when its inputs or output path cannot be read.
}
