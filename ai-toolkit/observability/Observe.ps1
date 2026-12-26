# Arguments are read by hand: a param() binding error would reach stderr, and hooks must stay silent.
# -Project is the Claude Code project root, used to confirm slash command skills and to find the session's worktree.
# -Invocation selects the explicit skill protocol on stdin. Only a persisted start returns its new ID.
# -Signal projects a Codex event inside the sandbox. Only the installed hook persists the result.
$Signal = $args.Count -eq 3 -and $args[2] -ceq '-Signal' -and $args[1] -ceq 'codex'
$Invocation = $Signal -or ($args.Count -eq 3 -and $args[2] -eq '-Invocation')
$Runtime = if (($Invocation -or $args.Count -in @(2, 4)) -and $args[0] -eq '-Runtime') { [string] $args[1] }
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

# Reject recognizable credentials even after a namespace, a plan date or an arbitrary prefix.
# Require a boundary or a key-like suffix for sk so task-1 and ask_user_question survive.
function Test-CredentialLabel([string] $Value) {
    return $Value -match 'glpat-|gh[pousr]_|github_pat_|(?:AKIA|ASIA)[A-Z0-9]{16}|xox[baprs]-|eyJ[A-Za-z0-9_-]+\.' -or
        $Value -match '(?:npm|hf)_[a-z0-9]{16}|(?:^|[:._-])sk[-_]|sk[-_](?:proj-|ant-|srvacct-|or-v[0-9]+-|live_|test_|[a-z0-9]{16})'
}

function Get-SafeLabel($Value, [string] $Field) {
    if ($Value -isnot [string] -or $Value -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_:.\-]{0,95}\z' -or
        (Test-CredentialLabel $Value)) { return }

    if ($Field -in @('session_id', 'execution_id', 'agent_id', 'tool_call_id')) {
        # Keep UUIDs, short readable IDs and the installer's session probe. Both schemas use
        # the same digest for opaque IDs, including provider formats we do not recognize.
        if ($Value -cmatch '^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}\z' -or
            $Value -cmatch '^(?=.{1,16}\z)[a-z][a-z0-9]*(?:[:._-][a-z0-9]+){1,2}\z' -or
            ($Field -ceq 'session_id' -and $Value -cmatch '^(?:s-|aisy-activation-check-)[a-f0-9]{32}\z')) {
            return $Value
        }
        return 'sha256:' + (Get-Sha256 $encoding.GetBytes($Value))
    }

    # Tool, agent, model and skill names consist of short words, including MCP namespaces.
    if ($Value -cmatch '^[A-Za-z][A-Za-z0-9]{0,14}(?:(?:__?|[:.-])[A-Za-z0-9]{1,15})*\z' -or
        $Value -cmatch '^(?:[A-Z][a-z]{1,14}){2,6}\z') { return $Value }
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
function Get-SessionGitDirectory([ref] $Root) {
    $directory = [IO.Path]::GetFullPath($(if ($Project) { $Project } else { [Environment]::CurrentDirectory }))
    for ($level = 0; $level -le 64 -and $directory; $level++) {
        $dotGit = [IO.Path]::Combine($directory, '.git')
        $Root.Value = $directory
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
function Test-WorktreeExcluded([string] $GitDirectory) {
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
        $label = Get-SafeLabel $labels[$key] $key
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

function Get-Sha256([byte[]] $Bytes) {
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($hasher.ComputeHash($Bytes))).Replace('-', '').ToLowerInvariant()
    } finally { $hasher.Dispose() }
}

function Get-WriterKey([string] $Directory, [string] $Session) {
    return Get-Sha256 $encoding.GetBytes("$Directory|${Runtime}|$Session")
}

# Explicit signals must come from a worktree of the clone that installed this writer.
function Test-InvocationOrigin([string] $GitDirectory) {
    if (-not $GitDirectory -or -not [IO.Directory]::Exists($GitDirectory)) { return $false }
    $common = $GitDirectory
    $pointer = Join-Path $GitDirectory 'commondir'
    if ([IO.File]::Exists($pointer)) {
        $common = [IO.Path]::GetFullPath([IO.Path]::Combine($GitDirectory, [IO.File]::ReadAllText($pointer).TrimEnd()))
    }
    $parent = Join-Path $common 'aisy'
    return (Test-PlainPath $parent) -and (Join-Path $parent 'observability') -eq $PSScriptRoot
}

# Never log a path. Include the directory lifetime, since both Git and execution series reuse names.
function Get-DirectoryId([string] $Path) {
    $directory = Get-Item -LiteralPath $Path -Force
    if (-not $directory.PSIsContainer -or -not (Test-PlainPath $Path)) { throw 'unavailable origin' }
    $identity = $directory.FullName.ToLowerInvariant() + '|' + $directory.CreationTimeUtc.Ticks
    return Get-Sha256 $encoding.GetBytes($identity)
}

# Hash the bytes read from the selected copy, never a later lookup by skill name or current Git tag.
function Get-SkillHash($File, [string] $Skill) {
    if ($File -isnot [string] -or $File -cnotmatch '^[A-Za-z]:[\\/][^:]+[\\/]SKILL\.md\z') { return }
    try {
        if (-not (Test-PlainPath $File)) { return }
        $bytes = [IO.File]::ReadAllBytes($File)
        $header = $encoding.GetString($bytes).TrimStart([char] 0xFEFF) -split '(?m)^---\r?$', 3
        if ($header.Length -eq 3 -and $header[0] -ceq '' -and $header[1] -cmatch "(?m)^name: $Skill\r?$") {
            return Get-Sha256 $bytes
        }
    } catch { } # A missing or unreadable copy leaves the version unknown.
}

# Optional pins in config.local.json, established independently from verified release bytes.
# A caller cannot supply a version. An ambiguous or malformed table supplies no version either.
function Get-ReleaseVersion($Releases, [string] $Skill, [string] $Hash) {
    if ($Releases -isnot [array]) { return }
    $version = $null
    foreach ($pin in $Releases) {
        if ($pin -isnot [Collections.IDictionary] -or $pin.skill -isnot [string] -or
            $pin.skill -cnotin $catalogSkills -or $pin.sha256 -isnot [string] -or
            $pin.sha256 -cnotmatch '^[0-9a-f]{64}\z' -or $pin.version -isnot [string] -or
            $pin.version -cnotmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\z') { return }
        if ($pin.skill -ceq $Skill -and $pin.sha256 -ceq $Hash) {
            if ($version -and $version -cne $pin.version) { return }
            $version = $pin.version
        }
    }
    return $version
}

# File paths are transient inputs. Store a fingerprint of the relative path and of the bytes, or
# positive evidence of absence before generation. Access denied is never evidence of absence.
function Add-ArtifactEvidence($Record, $File, [string] $Root) {
    if ($File -isnot [string] -or $File -cnotmatch '^[A-Za-z]:[\\/][^:]+\z') { throw 'invalid file' }
    $path = [IO.Path]::GetFullPath($File)
    $prefix = $Root.TrimEnd('\') + '\'
    if (-not $path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw 'outside worktree' }
    $relative = $path.Substring($prefix.Length).ToLowerInvariant()
    $kind = $Record.artifact
    if ($kind -in @('plan', 'requirements')) {
        if (-not $Record.plan -or $relative -notmatch "^specs\\([^\\]+)\\$kind\.md\z") { throw 'wrong artifact' }
        $folder = $Matches[1]
        # Only a migrated plan may live under an older numbered folder instead of its v1 ID.
        if ($folder -ne $Record.plan -and ($kind -ne 'plan' -or $folder -notmatch '^(?![0-9]{8}-)[0-9]+-.+\z')) {
            throw 'wrong feature'
        }
    } elseif ($kind -ne 'document' -and [IO.Path]::GetFileName($path) -ne "$kind.md") {
        throw 'wrong artifact'
    }
    for ($item = $path; $item -ne $Root; $item = [IO.Path]::GetDirectoryName($item)) {
        if (-not $item -or -not (Test-PlainPath $item)) { throw 'unsafe file' }
    }
    $Record['artifact_id'] = Get-Sha256 $encoding.GetBytes($relative)
    try { $bytes = [IO.File]::ReadAllBytes($path) }
    catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] {
        if ($Record.activity -ne 'baseline') { throw }
        $Record['absent'] = $true
        return
    }
    if ($Record.activity -eq 'artifact') {
        if (-not $bytes.Length) { throw 'empty artifact' }
        if ($kind -eq 'plan') {
            $header = $encoding.GetString($bytes).TrimStart([char] 0xFEFF) -split '(?m)^---\r?$', 3
            if ($header.Length -ne 3 -or $header[0] -cne '' -or $header[1] -cnotmatch '(?m)^aisy_plan: 1\r?$' -or
                $header[1] -cnotmatch "(?m)^id: $($Record.plan)\r?$" -or
                $header[1] -notmatch "(?m)^requirements: specs/$([regex]::Escape($folder))/requirements\.md\r?$") {
                throw 'wrong plan'
            }
        }
    }
    $Record['artifact_sha256'] = Get-Sha256 $bytes
}


# Explicit schema v2 has its own allowlist. No arbitrary strings, versions, timestamps, hashes,
# outcomes of native calls, tool arguments, descriptions or nested objects pass through.
$catalogSkills = @('aisy-constitution', 'aisy-product-spec', 'aisy-tech-spec', 'aisy-roadmap',
    'aisy-new-issue', 'aisy-quick-fix', 'aisy-specify-feature', 'aisy-plan-feature', 'aisy-implement-feature',
    'aisy-clean-feature', 'aisy-ui-spec', 'aisy-clarify-uix', 'aisy-digest', 'aisy-clarify', 'aisy-for-dummies')

function Add-ActivityFields($Record, $Event, [string] $Root, $Receipt) {
    $activity = $Event.activity
    if ($activity -isnot [string] -or $activity -cnotin @('selection', 'iteration', 'retry', 'clarification',
        'decision', 'intervention', 'resume', 'task', 'review', 'finding', 'correction', 'agent', 'tool',
        'baseline', 'artifact', 'delivery')) { throw 'invalid activity' }
    $Record['activity'] = $activity
    $patterns = @{
        plan = '^(?=.{1,40}\z)[0-9]{8}-[a-z0-9]+(-[a-z0-9]+)*\z'
        task = '^T(0[1-9]|[1-9][0-9])\z'
        commit = '^[a-f0-9]{40}([a-f0-9]{24})?\z'
        roadmap = '^[FP][0-9]{1,9}\.[0-9]{1,9}\z'
        artifact = '^(plan|requirements|design|progress|product-spec|tech-spec|roadmap|ui-spec|document)\z'
        reason = '^(requirements|planning|implementation|verification|environment|unknown)\z'
        source_invocation_id = '^[a-f0-9]{32}\z'
    }
    foreach ($key in $patterns.Keys) {
        if (-not $Event.ContainsKey($key)) { continue }
        $value = $Event[$key]
        # Structured fields have their own grammars. Only a plan slug can embed a credential.
        if ($value -isnot [string] -or $value -cnotmatch $patterns[$key] -or
            ($key -ceq 'plan' -and (Test-CredentialLabel $value))) { throw 'invalid identity' }
        $Record[$key] = $value
    }
    foreach ($key in 'batch', 'cycle', 'round', 'finding', 'exec', 'decision', 'issue', 'pr') {
        if (-not $Event.ContainsKey($key)) { continue }
        $value = $Event[$key]
        if ($value -isnot [int] -or $value -lt 1 -or ($key -eq 'exec' -and $value -gt 9999)) { throw 'invalid number' }
        $Record[$key] = $value
    }
    $requires = @{ task = 'plan'; batch = 'plan'; cycle = 'batch'; round = 'cycle'; finding = 'round'; exec = 'task' }
    foreach ($key in $requires.Keys) {
        if ($Record[$key] -and -not $Record[$requires[$key]]) { throw 'missing relation' }
    }
    $required = @{ task = 'task'; review = 'round'; finding = 'finding'; correction = 'finding'
        tool = 'tool_call_id'; agent = 'agent_id'; artifact = 'artifact'; baseline = 'artifact' }
    if ($required[$activity] -and -not $Record[$required[$activity]]) { throw 'missing identity' }
    if (($Record.reason -or $Record.source_invocation_id) -and $activity -notin @('finding', 'correction')) {
        throw 'missing finding'
    }
    if ($Receipt) {
        # The originating process has already checked the files with its own sandbox permissions.
        # Never pass a path supplied by a tool to a file API in the hook.
        if ($Record.exec) {
            if (-not $Receipt.series_id) { throw 'missing series' }
            $Record['series_id'] = $Receipt.series_id
        }
        if ($activity -in @('baseline', 'artifact')) {
            if (-not $Record.artifact -or -not $Receipt.artifact_id -or
                ([bool]$Receipt.absent -eq [bool]$Receipt.artifact_sha256) -or
                ($Receipt.absent -and $activity -ne 'baseline')) { throw 'invalid artifact' }
            $Record['artifact_id'] = $Receipt.artifact_id
            if ($Receipt.absent) { $Record['absent'] = $true }
            else { $Record['artifact_sha256'] = $Receipt.artifact_sha256 }
        }
        return
    }
    if ($Record.exec) {
        $series = Join-Path $Root ".aisy\execution\$($Record.plan)"
        $Record['series_id'] = Get-DirectoryId $series
    }
    if ($activity -in @('baseline', 'artifact')) { Add-ArtifactEvidence $Record $Event.artifact_file $Root }
}

function New-InvocationRecord($Event, $Config, [string] $Root, [string] $GitDirectory, $Receipt) {
    if ($Event.event -isnot [string] -or $Event.event -cnotin @('start', 'activity', 'end')) { return }
    $record = [ordered]@{
        schema_version = 2
        observed_at = [DateTime]::UtcNow.ToString('o')
        runtime = $Runtime
        level = if ($Config.level -ceq 'diagnostic') { 'diagnostic' } else { 'basic' }
        event = $Event.event
        worktree_id = Get-DirectoryId $GitDirectory
    }
    if ($Event.event -ceq 'start') {
        if ($Event.skill -isnot [string] -or $Event.skill -cnotin $catalogSkills) { return }
        $record['invocation_id'] = if ($Receipt) { $Receipt.invocation_id } else { [guid]::NewGuid().ToString('N') }
        $record['skill'] = $Event.skill
        $hash = if ($Receipt) { $Receipt.skill_sha256 } else { Get-SkillHash $Event.skill_file $Event.skill }
        if ($hash) {
            $record['skill_sha256'] = $hash
            $version = Get-ReleaseVersion $Config.releases $Event.skill $hash
            if ($version) { $record['toolkit_version'] = $version }
        }
        if ($Event.ContainsKey('parent_id')) {
            if ($Event.parent_id -isnot [string] -or $Event.parent_id -cnotmatch '^[a-f0-9]{32}\z') { return }
            $record['parent_id'] = $Event.parent_id
        }
    } else {
        if ($Event.invocation_id -isnot [string] -or $Event.invocation_id -cnotmatch '^[a-f0-9]{32}\z') { return }
        $record['invocation_id'] = $Event.invocation_id
    }
    if ($Event.event -ceq 'end') {
        $proof = @{
            completed = @('verified', 'goal_met')
            partial = @('verified')
            blocked = @('stop', 'intervention')
            abandoned = @('cancelled')
            unknown = @()
        }
        if ($Event.outcome -isnot [string] -or $Event.outcome -cnotin $proof.Keys) { return }
        $record['outcome'] = $Event.outcome
        if ($Event.outcome -cne 'unknown' -or $Event.ContainsKey('evidence')) {
            if ($Event.evidence -isnot [string] -or $Event.evidence -cnotin $proof[$Event.outcome]) { return }
            $record['evidence'] = $Event.evidence
        }
    } else {
        $labels = @('session_id', 'execution_id')
        if ($Event.event -ceq 'activity') { $labels += 'tool_call_id', 'agent_id' }
        foreach ($key in $labels) {
            if (-not $Event.ContainsKey($key)) { continue }
            $label = Get-SafeLabel $Event[$key] $key
            if (-not $label) { return }
            $record[$key] = $label
        }
        if ($Event.event -ceq 'activity') { Add-ActivityFields $record $Event $Root $Receipt }
    }
    return $record
}


# A read-only probe in the sandbox may overlap the asynchronous hook. Allow that hook to
# append or rotate while we read. Only the check under the hook's mutex authorizes a write.
# The final check holds the per-invocation mutex, including across rotation. Only an open invocation
# admits updates. A worker may send activity from another worktree, only the origin can close.
function Test-InvocationTransition($Record, [string] $Directory, [string] $Key) {
    $start = $null
    $selections = @{}
    $deliveries = @{}
    $baselines = @{}
    $artifacts = @{}
    $checkFiles = $Record.outcome -in @('completed', 'partial')
    foreach ($segment in Get-ChildItem -LiteralPath $Directory -Filter "$Key.*.jsonl" -File) {
        if ($Record.event -eq 'start' -or -not (Test-PlainPath $segment.FullName)) { return $false }
        $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
        $stream = [IO.File]::Open($segment.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
        try {
            $reader = [IO.StreamReader]::new($stream, $encoding)
            while ($null -ne ($line = $reader.ReadLine())) {
                if ($Record.signal_id -and $line.Contains('"signal_id":"' + $Record.signal_id + '"')) { return $false }
                if (-not $checkFiles -and $line.Contains('"event":"activity"')) { continue }
                try { $item = $line | ConvertFrom-Json } catch { continue }
                if ($item.schema_version -ne 2 -or $item.invocation_id -cne $Record.invocation_id -or
                    $item.runtime -cne $Runtime) { return $false }
                if ($item.event -ceq 'end') { return $false }
                if ($item.event -ceq 'start') {
                    if ($start) { return $false }
                    $start = $item
                }
                if (-not $checkFiles -or $item.event -cne 'activity') { continue }
                # Rotated segments can be read in any order. Keep the first selection and last delivery per ID.
                $plan = [string] $item.plan
                if ($item.activity -ceq 'selection' -and
                    (-not $selections[$plan] -or $item.observed_at -clt $selections[$plan])) {
                    $selections[$plan] = $item.observed_at
                }
                if ($item.activity -ceq 'delivery' -and
                    (-not $deliveries[$plan] -or $item.observed_at -cgt $deliveries[$plan])) {
                    $deliveries[$plan] = $item.observed_at
                }
                if ($item.artifact_id) {
                    $id = "$($item.worktree_id)|$($item.plan)|$($item.artifact)|$($item.artifact_id)"
                    if ($item.activity -ceq 'baseline' -and
                        (-not $baselines[$id] -or $item.observed_at -clt $baselines[$id].observed_at)) {
                        $baselines[$id] = $item
                    }
                    if ($item.activity -ceq 'artifact' -and
                        (-not $artifacts[$id] -or $item.observed_at -cgt $artifacts[$id].observed_at)) {
                        $artifacts[$id] = $item
                    }
                }
            }
        } finally { $stream.Dispose() }
    }
    if ($Record.event -eq 'start') { return $true }
    if (-not $start) { return $false }
    if ($Record.event -ne 'end') { return $true }
    if ($start.worktree_id -cne $Record.worktree_id) { return $false }
    if (-not $checkFiles) { return $true }
    $conversation = $start.skill -cin @('aisy-digest', 'aisy-for-dummies')
    if ($Record.outcome -eq 'completed' -and $conversation -ne ($Record.evidence -ceq 'goal_met')) { return $false }
    # The skill checks the deliverable's functional criteria. For generated documents also require
    # a before/after pair for this invocation and file, so an old document cannot prove completion.
    $kind = @{'aisy-plan-feature' = 'plan'; 'aisy-specify-feature' = 'requirements'}[$start.skill]
    if (-not $kind) { return $true }
    # Planning selects one plan. Specification can deliver a subset, but every claimed delivery
    # must match a selected feature and follow its verified creation. Only plans allow regeneration.
    if ($kind -eq 'plan' -and $selections.Count -ne 1) { return $false }
    if ($Record.outcome -eq 'completed' -and $selections.Count -ne $deliveries.Count) { return $false }
    foreach ($id in $artifacts.Keys) {
        $item = $artifacts[$id]
        if ($item.artifact -cne $kind -or -not $selections[$item.plan] -or -not $deliveries[$item.plan]) { continue }
        $before = $baselines[$id]
        if ($before -and $selections[$item.plan] -clt $before.observed_at -and
            $before.observed_at -clt $item.observed_at -and $item.observed_at -clt $deliveries[$item.plan] -and
            ($before.absent -or ($kind -eq 'plan' -and $before.artifact_sha256 -cne $item.artifact_sha256))) {
            $deliveries.Remove($item.plan)
            if ($deliveries.Count -eq 0) { return $true }
        }
    }
    return $false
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

# Pair this single command with its receipt, including the sandbox's file evidence. The
# fingerprint is a consistency check. The trusted hook still validates every field and origin.
function Get-ReceiptHash($Receipt, [string] $Json) {
    $parts = foreach ($key in 'invocation_id','signal_id','worktree_id','skill_sha256','series_id',
        'artifact_id','artifact_sha256','absent') { [string] $Receipt[$key] }
    return Get-Sha256 $encoding.GetBytes("$configText|$Json|$($parts -join '|')")
}

# Only accept the dedicated one-line PowerShell pipeline. Its standard input is data, never code.
# The receipt binds the request and its file evidence to this clone's current configuration.
function Receive-CodexSignal($Hook, [string] $SessionGit) {
    if ($Hook.tool_name -isnot [string] -or $Hook.hook_event_name -cne 'PostToolUse' -or $Hook.tool_name -cne 'Bash' -or
        $Hook.tool_input.command -isnot [string] -or $Hook.tool_response -isnot [string] -or
        $Hook.tool_response.Length -gt 1024 -or $Hook.tool_response -cnotmatch '^AISY2 (\{[ -~]+\})\r?\n?\z') { return }
    $reply = $Matches[1]
    $command = $Hook.tool_input.command
    if ($command.Length -gt 8192 -or
        $command -cnotmatch "^'(\{[ -&(-~]+\})' \| powershell\.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File '([^'\r\n]+)' -Runtime codex -Signal\z") { return }
    $json = $Matches[1]
    if ($Matches[2].Replace('/', '\') -ne $PSCommandPath -or -not (Test-InvocationOrigin $SessionGit)) { return }
    $receipt = ConvertFrom-JsonObject $reply
    foreach ($key in 'signal_id','invocation_id') {
        if ($receipt[$key] -isnot [string] -or $receipt[$key] -cnotmatch '^[a-f0-9]{32}\z') { return }
    }
    foreach ($key in 'skill_sha256','artifact_id','artifact_sha256','series_id','worktree_id') {
        if ($receipt.ContainsKey($key) -and ($receipt[$key] -isnot [string] -or
            $receipt[$key] -cnotmatch '^[a-f0-9]{64}\z')) { return }
    }
    if ($receipt.ContainsKey('absent') -and ($receipt.absent -isnot [bool] -or -not $receipt.absent)) { return }
    if ($receipt.request -isnot [string] -or $receipt.request -cne (Get-ReceiptHash $receipt $json)) { return }
    # A worker can issue its command in a linked worktree. Match only Git metadata in this clone.
    $origin = $SessionGit
    if ($receipt.worktree_id -isnot [string]) { return }
    if ($receipt.worktree_id -cne (Get-DirectoryId $origin)) {
        $common = [IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($PSScriptRoot))
        $entries = Join-Path $common 'worktrees'
        if (-not (Test-PlainPath $entries)) { return }
        $origin = $null
        foreach ($candidate in @($common) + @([IO.Directory]::GetDirectories($entries))) {
            if ((Test-PlainPath $candidate) -and (Get-DirectoryId $candidate) -ceq $receipt.worktree_id) {
                $origin = $candidate
                break
            }
        }
        if (-not $origin -or -not (Test-InvocationOrigin $origin)) { return }
    }
    if (Test-WorktreeExcluded $origin) { return }
    $event = ConvertFrom-JsonObject $json
    foreach ($key in 'skill_file','artifact_file') { [void] $event.Remove($key) }
    if ($event.event -cin @('start','activity')) {
        if (-not $event.ContainsKey('session_id')) { $event['session_id'] = $Hook.session_id }
        if (-not $event.ContainsKey('execution_id')) { $event['execution_id'] = $Hook.turn_id }
    }
    $record = New-InvocationRecord $event $config '' $origin $receipt
    if (-not $record -or $record.invocation_id -cne $receipt.invocation_id) { return }
    $record['signal_id'] = $receipt.signal_id
    Write-Observation $record $true $origin
}

# PostToolUse is asynchronous. Wait briefly for the preceding start or required evidence,
# without holding the writer mutex. A missing hook or late delivery just loses capture.
function Send-CodexSignal($Record, [string] $Json) {
    if ($Json.Length -gt 7000 -or $Json -cnotmatch '^\{[ -&(-~]+\}\z') { return }
    if ($Record.event -ne 'start') {
        $dir = Join-Path $PSScriptRoot 'logs'
        if (-not (Test-PlainPath $dir)) { return }
        $key = Get-WriterKey $dir "invocation/$($Record.invocation_id)"
        $timer = [Diagnostics.Stopwatch]::StartNew()
        while (-not ([IO.Directory]::Exists($dir) -and (Test-InvocationTransition $Record $dir $key))) {
            if ($timer.ElapsedMilliseconds -ge 1200) { return }
            Start-Sleep -Milliseconds 100
        }
    }
    $receipt = [ordered]@{
        invocation_id = $Record.invocation_id
        signal_id = [guid]::NewGuid().ToString('N')
        worktree_id = $Record.worktree_id
    }
    foreach ($key in 'skill_sha256','series_id','artifact_id','artifact_sha256','absent') {
        if ($Record.Contains($key)) { $receipt[$key] = $Record[$key] }
    }
    $receipt['request'] = Get-ReceiptHash $receipt $Json
    Write-Output ('AISY2 ' + ($receipt | ConvertTo-Json -Compress))
}

function Write-Observation($Record, [bool] $Invocation, [string] $GitDirectory) {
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
    if ($record.event -in @('SessionStart', 'start')) {
        Remove-ExpiredSegments $logDirectory ([DateTime]::UtcNow.AddDays(-$retentionDays))
    }

    # A session or an explicit invocation is one logical writer. '/' cannot occur in a session ID.
    # Unidentified writers never share a file.
    # Only <key>.current.jsonl receives writes; rotation renames it into a closed segment.
    $writerId = $record['session_id']
    if ($Invocation) { $writerId = "invocation/$($record.invocation_id)" }
    if (-not $writerId) { $writerId = [guid]::NewGuid().ToString('N') }
    $key = Get-WriterKey $logDirectory $writerId
    $activeFile = Join-Path $logDirectory "$key.current.jsonl"
    $mutex = [Threading.Mutex]::new($false, "AIsyObservability-$key")
    $rotated = $false
    try {
        if (-not (Enter-WriterLock $mutex 1000)) { return }
        try {
            if (-not (Test-PlainPath $activeFile)) { return }
            if ($Invocation -and -not (Test-InvocationTransition $record $logDirectory $key)) { return }
            # The subscription can change while a signal waits for stdin or another writer.
            if ($Invocation -and ((Test-WorktreeExcluded $gitDirectory) -or -not (Test-PlainPath $configPath) -or
                $configText -cne [IO.File]::ReadAllText($configPath))) { return }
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

    if ($Invocation -and -not $record.signal_id -and $record.event -eq 'start') { Write-Output $record.invocation_id }
    # Archive verified work while its sources still exist, even if the invocation never ends.
    # Selection also covers earlier closures when cleanup is about to retire a plan worktree.
    # Run after releasing the log lock. Older installations with just the writer keep logging.
    $consolidate = $Invocation -and ($record.event -eq 'end' -or
        ($record.event -eq 'activity' -and $record.plan -and (
            $record.activity -in @('selection','review','finding','correction') -or
            ($record.activity -in @('task','artifact') -and $record.task -and $record.commit))))
    if ($consolidate -or ($record.event -in @('SessionStart','start') -and
        [IO.File]::Exists((Join-Path $PSScriptRoot 'history.json')))) {
        try {
            $manager = Join-Path $PSScriptRoot 'Set-Observability.ps1'
            if ([IO.File]::Exists($manager) -and (Test-PlainPath $manager) -and
                (Test-InvocationOrigin $gitDirectory)) {
                $options = @{ Action = 'Consolidate' }
                if ($consolidate) { $options.InvocationId = $record.invocation_id }
                & $manager @options *> $null
            }
        } catch {}
    }
    if ($rotated) {
        Remove-ExpiredSegments $logDirectory ([DateTime]::UtcNow.AddDays(-$retentionDays))
    }
}

try {
    if ($Runtime -cnotin @('claude', 'codex')) { return }
    # Capture is off unless the local config says exactly "enabled": true. Check it before reading the event.
    $configPath = Join-Path $PSScriptRoot 'config.local.json'
    if (-not (Test-PlainPath $PSScriptRoot) -or -not (Test-PlainPath $configPath) -or
        -not [IO.File]::Exists($configPath)) { return }
    $configText = [IO.File]::ReadAllText($configPath)
    $config = ConvertFrom-JsonObject $configText
    if ($config.enabled -isnot [bool] -or -not $config.enabled) { return }
    # Installations from before "runtimes" existed have no such key and keep capturing both.
    if ($config.ContainsKey('runtimes') -and
        ($config['runtimes'] -isnot [array] -or $Runtime -cnotin $config['runtimes'])) { return }
    $worktreeRoot = $null
    $gitDirectory = Get-SessionGitDirectory ([ref] $worktreeRoot)
    if (Test-WorktreeExcluded $gitDirectory) { return }
    if ($Invocation -and (-not [Console]::IsInputRedirected -or -not (Test-InvocationOrigin $gitDirectory))) { return }
    $inputText = Read-StandardInput
    $eventData = ConvertFrom-JsonObject $inputText
    if (-not $Invocation) {
        $record = New-Record $eventData ($config.level -ceq 'diagnostic')
        if (-not $record) { return }
        Write-Observation $record $false $gitDirectory
        if ($Runtime -cne 'codex' -or $record.event -cne 'PostToolUse') { return }
    }
    foreach ($name in $config['runtimes']) {
        if ($name -isnot [string] -or $name -cnotin @('codex', 'claude')) { return }
    }
    if (-not $Invocation) { Receive-CodexSignal $eventData $gitDirectory; return }
    $record = New-InvocationRecord $eventData $config $worktreeRoot $gitDirectory
    if (-not $record) { return }
    if ($Signal) { Send-CodexSignal $record $inputText.TrimEnd([char[]]"`r`n"); return }
    Write-Observation $record $true $gitDirectory
} catch {
    # Hooks and explicit signals fail open and silently, including an unreadable input or output path.
}
