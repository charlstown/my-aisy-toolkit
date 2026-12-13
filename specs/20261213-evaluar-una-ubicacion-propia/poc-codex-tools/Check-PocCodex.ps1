# PoC Codex CLI - reads the evidence of the sessions and prints one verdict per question. Writes nothing.
#   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools\Check-PocCodex.ps1
# Sources: evidence\sessions.jsonl (Start-PocSession), evidence\events.jsonl (Probe.ps1, one line per hook),
# CODEX_HOME\sessions\**\rollout-*.jsonl (sandbox of each session, read only) and CODEX_HOME\config.toml
# compared with evidence\codex-config.before.toml (only PoC entries are printed). ASCII only (PS 5.1).
param([string] $CodexHome)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$evidence = Join-Path $root 'evidence'
$main = Join-Path $root 'main'
if (-not $CodexHome) { $CodexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' } }
Add-Type -AssemblyName System.Web.Extensions
$serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$serializer.MaxJsonLength = [int]::MaxValue

function Get-NormPath([string] $Path) {
    if (-not $Path) { return '' }
    $p = $Path -replace '/', '\'
    if ($p.StartsWith('\\?\')) { $p = $p.Substring(4) }
    try { $p = [IO.Path]::GetFullPath($p) } catch {}
    return $p.TrimEnd('\').ToLowerInvariant()
}

function Read-JsonLines([string] $Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    return @(Get-Content -LiteralPath $Path -Encoding UTF8 | Where-Object { $_.Trim() } |
        ForEach-Object { try { $_ | ConvertFrom-Json } catch {} })
}

function ConvertTo-Utc($Value) {
    if ($Value -is [DateTime]) { return $Value.ToUniversalTime() }
    return [DateTime]::Parse([string] $Value, [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
}

function Format-YesNo($Value) { if ($Value) { 'si' } else { 'no' } }

function Format-List2($Values) {
    $list = @($Values | Where-Object { $null -ne $_ -and "$_" -ne '' } | ForEach-Object { "$_" } | Select-Object -Unique)
    if (-not $list.Count) { return '-' }
    return $list -join ', '
}

# --- Evidence -----------------------------------------------------------------------------------------
$sessions = [ordered]@{}
foreach ($record in (Read-JsonLines (Join-Path $evidence 'sessions.jsonl'))) { $sessions[$record.session] = $record }
$events = @(Read-JsonLines (Join-Path $evidence 'events.jsonl') | Where-Object { $_.mode -eq 'session' })
$selftest = @(Read-JsonLines (Join-Path $evidence 'selftest.jsonl'))

# Rollouts of the PoC window: first line = session_meta (id, cwd, timestamp); turn_context carries sandbox_policy.
$rollouts = @()
$sessionsDir = Join-Path $CodexHome 'sessions'
if ($sessions.Count -and (Test-Path -LiteralPath $sessionsDir)) {
    $earliest = (@($sessions.Values | ForEach-Object { ConvertTo-Utc $_.start }) | Sort-Object | Select-Object -First 1).AddMinutes(-2)
    foreach ($file in @(Get-ChildItem -LiteralPath $sessionsDir -Recurse -Filter 'rollout-*.jsonl' -File |
            Where-Object { $_.LastWriteTimeUtc -ge $earliest })) {
        try {
            $first = Get-Content -LiteralPath $file.FullName -TotalCount 1 -Encoding UTF8
            $meta = $serializer.DeserializeObject($first)['payload']
            $started = if ($meta['timestamp']) { ConvertTo-Utc $meta['timestamp'] } else { $file.CreationTimeUtc }
            $sandbox = @(Select-String -LiteralPath $file.FullName -Pattern '"sandbox_policy":\{"type":"([a-z-]+)"' -AllMatches |
                ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
            $rollouts += [pscustomobject]@{ id = [string] $meta['id']; cwd = [string] $meta['cwd']; started = $started; sandbox = $sandbox }
        } catch {}
    }
}

function Get-Report([string] $Name) {
    if (-not $sessions.Contains($Name)) { return $null }
    $s = $sessions[$Name]
    $start = ConvertTo-Utc $s.start
    # Grace for late hooks, but never into the next session.
    $end = (ConvertTo-Utc $s.end).AddSeconds(15)
    $next = @($sessions.Values | ForEach-Object { ConvertTo-Utc $_.start } | Where-Object { $_ -gt $start } | Sort-Object | Select-Object -First 1)
    if ($next.Count -and $next[0] -lt $end) { $end = $next[0] }
    $ev = @($events | Where-Object { $t = ConvertTo-Utc $_.ts; $t -ge $start.AddSeconds(-2) -and $t -le $end })
    $dirs = @(@($s.dir) + @($s.managed_worktrees) | Where-Object { $_ } | ForEach-Object { Get-NormPath $_ })
    if ($Name -eq 'S5') { $dirs = @(@($s.managed_worktrees) | Where-Object { $_ } | ForEach-Object { Get-NormPath $_ }) }
    $ids = @($ev | ForEach-Object { $_.payload_session_id } | Where-Object { $_ } | Select-Object -Unique)
    $ro = @($rollouts | Where-Object {
            ($ids -contains $_.id) -or
            (($dirs -contains (Get-NormPath $_.cwd)) -and $_.started -ge $start.AddSeconds(-5) -and $_.started -le $end) -or
            ($Name -eq 'S5' -and (Get-NormPath $_.cwd).StartsWith((Get-NormPath (Join-Path $CodexHome 'worktrees'))) -and
                $_.started -ge $start.AddSeconds(-5) -and $_.started -le $end) })
    $sessionDir = if ($dirs.Count) { $dirs[0] } elseif ($ro.Count) { Get-NormPath $ro[0].cwd } else { '' }
    $writes = @($ev | ForEach-Object { $_.write_ok })
    return [pscustomobject]@{
        Name = $Name
        Session = $s
        Dir = $sessionDir
        Events = $ev
        Labels = @($ev | ForEach-Object { $_.label } | Select-Object -Unique)
        EventNames = @($ev | ForEach-Object { $_.payload_hook_event_name } | Select-Object -Unique)
        Sandbox = @($ro | ForEach-Object { $_.sandbox } | Select-Object -Unique)
        RolloutIds = @($ro | ForEach-Object { $_.id } | Select-Object -Unique)
        WriteOk = ($writes.Count -gt 0 -and -not ($writes -contains $false))
        WriteErrors = @($ev | Where-Object { -not $_.write_ok } | ForEach-Object { $_.write_error } | Select-Object -Unique)
        Inside = @($ev | ForEach-Object { $_.write_target_inside_toplevel } | Select-Object -Unique)
        PayloadCwdIsDir = @($ev | ForEach-Object { (Get-NormPath $_.payload_cwd) -eq $sessionDir } | Select-Object -Unique)
        ProcessCwdIsDir = @($ev | ForEach-Object { (Get-NormPath $_.process_cwd) -eq $sessionDir } | Select-Object -Unique)
        ToplevelIsDir = @($ev | ForEach-Object { (Get-NormPath $_.git_toplevel) -eq $sessionDir } | Select-Object -Unique)
        Restricted = @($ev | ForEach-Object { $_.token_restricted } | Select-Object -Unique)
    }
}

$reports = [ordered]@{}
foreach ($name in @('S1', 'S2', 'S3', 'S4', 'S5')) { $reports[$name] = Get-Report $name }

# --- Output -------------------------------------------------------------------------------------------
$version = Format-List2 @($sessions.Values | ForEach-Object { $_.codex_version })
Write-Output "== PoC Codex CLI: veredictos ($([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))) =="
Write-Output "Codex: $version | CODEX_HOME: $CodexHome | PoC: $root"
Write-Output "Sesiones registradas: $(Format-List2 $sessions.Keys) | eventos de hooks: $($events.Count) | rollouts en la ventana: $($rollouts.Count)"
$selftestOk = $selftest.Count -ge 2 -and -not (@($selftest | ForEach-Object { $_.write_ok }) -contains $false)
Write-Output "Autoprueba de la instalacion (hooks ejecutados como Codex, sin sesion): $(if ($selftestOk) { 'OK' } else { 'FALLO o ausente' })"
Write-Output ''
Write-Output '-- Por sesion --'
foreach ($r in @($reports.Values | Where-Object { $_ })) {
    $s = $r.Session
    Write-Output ("[{0}] {1}" -f $r.Name, $s.title)
    Write-Output ("     pantallas: confiar-carpeta={0} revisar-hooks={1} | respondio={2} | .codex existe={3} hooks.json propio={4}" -f `
        (Format-YesNo $s.trust_prompt), (Format-YesNo $s.hooks_review_prompt), (Format-YesNo $s.reply_ok),
        (Format-YesNo $s.dot_codex_exists), (Format-YesNo $s.own_hooks_file))
    Write-Output ("     hooks ejecutados: {0} ({1}) | etiquetas: {2} | sandbox de la sesion: {3}" -f `
        $r.Events.Count, (Format-List2 $r.EventNames), (Format-List2 $r.Labels), (Format-List2 $r.Sandbox))
    if ($r.Events.Count) {
        $e = $r.Events[0]
        Write-Output ("     escritura en <git-common-dir>\aisy: {0} | destino dentro de la raiz del worktree: {1} | token restringido: {2} | integridad: {3}" -f `
            $(if ($r.WriteOk) { 'OK' } else { 'FALLO ' + (Format-List2 $r.WriteErrors) }), (Format-List2 $r.Inside),
            (Format-List2 $r.Restricted), (Format-List2 @($r.Events | ForEach-Object { $_.integrity })))
        Write-Output ("     cwd: payload={0} | proceso={1} | git toplevel={2} | git common dir={3}" -f `
            (Format-List2 @($r.Events | ForEach-Object { $_.payload_cwd })), (Format-List2 @($r.Events | ForEach-Object { $_.process_cwd })),
            (Format-List2 @($r.Events | ForEach-Object { $_.git_toplevel })), (Format-List2 @($r.Events | ForEach-Object { $_.git_common_dir })))
        Write-Output ("     permission_mode={0} | procesos padre={1} | variables CODEX*={2} | campos del payload={3}" -f `
            (Format-List2 @($r.Events | ForEach-Object { $_.payload_permission_mode })), ($e.parent_chain -join ' < '),
            (Format-List2 @($r.Events | ForEach-Object { $_.env_codex_names })), (Format-List2 @($r.Events | ForEach-Object { $_.payload_keys })))
    }
    if ($s.managed_worktrees) { Write-Output "     worktree creado por Codex: $(Format-List2 $s.managed_worktrees)" }
    if ($s.note) { Write-Output "     nota: $($s.note)" }
}
Write-Output ''
Write-Output '-- Veredictos --'

function Write-Verdict([string] $Id, [string] $Question, [string] $Answer) {
    Write-Output "$Id $Question"
    Write-Output "   -> $Answer"
}

function Test-Ran($r) { return $r -and $r.Session.reply_ok }

# P1 - which hooks.json in a linked worktree that has its own
$r = $reports['S2']
$a = if (-not $r) { 'PENDIENTE: falta S2.' }
elseif (-not $r.Events.Count) { if (Test-Ran $r) { 'NINGUNO: la sesion corrio y no se ejecuto ningun hook.' } else { 'INDETERMINADO: la sesion no llego a ejecutar el prompt.' } }
elseif (($r.Labels -join ',') -eq 'main') { 'EL DEL CHECKOUT PRINCIPAL (main\.codex\hooks.json). El hooks.json propio del worktree se ignora.' }
elseif (($r.Labels -join ',') -eq 'wt-own') { 'EL PROPIO DEL WORKTREE (wt-own\.codex\hooks.json).' }
else { "AMBOS o mezcla: $(Format-List2 $r.Labels)." }
Write-Verdict 'P1' 'Que hooks.json usa Codex en un worktree vinculado que tiene el suyo propio (S2)?' $a

# P2 - approval kept after approving in main
$parts = @()
foreach ($name in @('S2', 'S4', 'S5')) {
    $r = $reports[$name]
    if (-not $r) { continue }
    $asked = @()
    if ($r.Session.trust_prompt) { $asked += 'confiar en la carpeta' }
    if ($r.Session.hooks_review_prompt) { $asked += 'revisar hooks' }
    $text = if ($asked.Count) { "pidio de nuevo: $($asked -join ' y ')" } else { 'no pidio nada' }
    if ($r.Events.Count) { $text += "; hooks ejecutados con etiqueta $(Format-List2 $r.Labels)" }
    else { $text += '; no se ejecuto ningun hook (no hubo nada que conservar)' }
    $parts += "${name}: $text"
}
$a = if ($parts.Count) { $parts -join ' | ' } else { 'PENDIENTE: faltan S2 y S4.' }
$keep = @(@('S2', 'S4') | Where-Object { $reports[$_] -and $reports[$_].Events.Count -and -not $reports[$_].Session.hooks_review_prompt -and -not $reports[$_].Session.trust_prompt })
if ($keep.Count) { $a = "SI en $($keep -join ' y '). $a" }
elseif (@(@('S2', 'S4') | Where-Object { $reports[$_] -and ($reports[$_].Session.hooks_review_prompt -or $reports[$_].Session.trust_prompt) }).Count) { $a = "NO. $a" }
Write-Verdict 'P2' 'Conserva Codex la aprobacion (carpeta y hooks) dada en el checkout principal?' $a

# P3 - write under <git-common-dir>\aisy under workspace-write
$withEvents = @($reports.Values | Where-Object { $_ -and $_.Events.Count })
if (-not $withEvents.Count) { $a = 'PENDIENTE: ninguna sesion ejecuto hooks.' }
else {
    $failed = @($withEvents | Where-Object { -not $_.WriteOk })
    $ws = @($withEvents | Where-Object { $_.Sandbox -contains 'workspace-write' })
    $outside = @($withEvents | Where-Object { $_.WriteOk -and ($_.Inside -contains $false) })
    $detail = ($withEvents | ForEach-Object {
            "$($_.Name)=" + $(if ($_.WriteOk) { 'OK' } else { 'FALLO' }) + " (sandbox $(Format-List2 $_.Sandbox), dentro de la raiz $(Format-List2 $_.Inside), token restringido $(Format-List2 $_.Restricted))" }) -join ' | '
    $a = if ($failed.Count) { "NO en $(($failed | ForEach-Object { $_.Name }) -join ', '): $(Format-List2 @($failed | ForEach-Object { $_.WriteErrors }))." }
    elseif ($outside.Count) { 'SI, tambien desde un worktree vinculado, donde el directorio comun queda fuera de la raiz del worktree.' }
    else { 'SI en el checkout principal; sin dato aun desde un worktree vinculado.' }
    if (-not $ws.Count) { $a += ' AVISO: ningun transcript confirma sandbox workspace-write.' }
    $a += " Detalle: $detail"
}
Write-Verdict 'P3' 'Puede el hook escribir en <git-common-dir>\aisy\ con la sesion en workspace-write?' $a

# P4 - cwd
if (-not $withEvents.Count) { $a = 'PENDIENTE.' }
else {
    $a = ($withEvents | ForEach-Object {
            "$($_.Name): payload.cwd=carpeta de la sesion $(Format-List2 @($_.PayloadCwdIsDir | ForEach-Object { Format-YesNo $_ })), " +
            "cwd del proceso=carpeta $(Format-List2 @($_.ProcessCwdIsDir | ForEach-Object { Format-YesNo $_ })), " +
            "git toplevel=carpeta $(Format-List2 @($_.ToplevelIsDir | ForEach-Object { Format-YesNo $_ }))" }) -join ' | '
}
Write-Verdict 'P4' 'Como recibe el hook el cwd (campo cwd del payload, directorio del proceso, raiz Git)?' $a

# P5, P6, P7 - new worktrees created after approving
function Get-NewWorktreeVerdict($r, [string] $Missing) {
    if (-not $r) { return $Missing }
    $asked = if ($r.Session.trust_prompt -or $r.Session.hooks_review_prompt) { ' Pidio aprobar de nuevo.' } else { ' Sin pedir aprobacion.' }
    if ($r.Events.Count) { return "SI registra desde la primera sesion (etiquetas $(Format-List2 $r.Labels)).$asked" }
    if (Test-Ran $r) { return "NO registra: la sesion corrio y no se ejecuto ningun hook.$asked" }
    return 'INDETERMINADO: la sesion no llego a ejecutar el prompt.'
}
Write-Verdict 'P5' 'Worktree nuevo tras aprobar, creado con git worktree add, SIN .codex\ (S3): registra?' (Get-NewWorktreeVerdict $reports['S3'] 'PENDIENTE: falta S3.')
Write-Verdict 'P6' 'Worktree nuevo tras aprobar, creado con git worktree add, CON .codex\ vacia (S4): registra?' (Get-NewWorktreeVerdict $reports['S4'] 'PENDIENTE: falta S4.')
Write-Verdict 'P7' '(Opcional) Worktree creado por codex --worktree (S5): registra?' (Get-NewWorktreeVerdict $reports['S5'] 'NO PROBADO (S5 es opcional).')

# --- What Codex recorded in config.toml ---------------------------------------------------------------
function Get-TomlBlocks([string] $Text) {
    $blocks = [ordered]@{}
    $header = '<inicio>'
    $body = @()
    $seen = @{}
    foreach ($line in ($Text -split "\r?\n")) {
        if ($line -match '^\s*\[') {
            $blocks[$header] = ($body -join "`n").Trim()
            $header = $line.Trim()
            if ($seen.ContainsKey($header)) { $seen[$header]++; $header = "$header #$($seen[$header])" } else { $seen[$header] = 1 }
            $body = @()
        } else { $body += $line.Trim() }
    }
    $blocks[$header] = ($body -join "`n").Trim()
    return $blocks
}
Write-Output ''
Write-Output '-- Cambios de Codex en config.toml desde antes de S1 --'
$configPath = Join-Path $CodexHome 'config.toml'
$backup = Join-Path $evidence 'codex-config.before.toml'
$pocKeys = @(Get-NormPath $root) + @($sessions.Values | ForEach-Object { $_.managed_worktrees } | Where-Object { $_ } | ForEach-Object { Get-NormPath $_ })
if (-not (Test-Path -LiteralPath $backup)) { Write-Output 'Sin copia previa (S1 no se ha ejecutado).' }
elseif (-not (Test-Path -LiteralPath $configPath)) { Write-Output "No existe $configPath." }
else {
    $before = Get-TomlBlocks ([IO.File]::ReadAllText($backup))
    $after = Get-TomlBlocks ([IO.File]::ReadAllText($configPath))
    $unrelated = 0
    $printed = 0
    foreach ($key in @($after.Keys) + @($before.Keys | Where-Object { -not $after.Contains($_) })) {
        $status = if (-not $before.Contains($key)) { '+' } elseif (-not $after.Contains($key)) { '-' } elseif ($before[$key] -cne $after[$key]) { '~' } else { $null }
        if (-not $status) { continue }
        $normalized = ($key -replace '/', '\').ToLowerInvariant()
        if (@($pocKeys | Where-Object { $_ -and $normalized.Contains($_) }).Count) {
            Write-Output "  $status $key"
            if ($after.Contains($key) -and $after[$key]) { $after[$key] -split "`n" | ForEach-Object { Write-Output "      $_" } }
            $printed++
        } else { $unrelated++ }
    }
    if (-not $printed) { Write-Output '  (ninguna entrada del PoC)' }
    Write-Output "  Bloques cambiados no relacionados con el PoC (no se muestran): $unrelated"
}

Write-Output ''
Write-Output '-- Limpieza (cuando acabes) --'
Write-Output '  1. Vista previa de lo que se quitaria de config.toml: tools\Remove-PocCodexTrust.ps1 ; para aplicarlo: tools\Remove-PocCodexTrust.ps1 -Apply'
foreach ($path in @($sessions.Values | ForEach-Object { $_.managed_worktrees } | Where-Object { $_ } | Select-Object -Unique)) {
    Write-Output "  2. Worktree de S5: git -C `"$main`" worktree remove --force `"$path`""
}
Write-Output "  3. Borrar el PoC: Remove-Item -LiteralPath `"$root`" -Recurse -Force"
$ids = @($reports.Values | Where-Object { $_ } | ForEach-Object { $_.RolloutIds } | Where-Object { $_ } | Select-Object -Unique)
if ($ids.Count) { Write-Output "  4. Opcional, sesiones de Codex del PoC: $(($ids | ForEach-Object { "codex delete $_" }) -join ' ; ')" }
exit 0
