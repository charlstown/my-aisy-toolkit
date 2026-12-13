# PoC Codex CLI - opens one Codex session of the PoC and records what you saw in it.
#   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools\Start-PocSession.ps1 -Session S1
# Sessions, in order:
#   S1  main\          approve the folder and the hooks here (main\.codex\hooks.json, label "main")
#   S2  wt-own\        linked worktree that existed before S1 and has its own .codex\hooks.json (label "wt-own")
#   S3  wt-new-nodir\  worktree created now with git worktree add, without .codex\
#   S4  wt-new-dir\    worktree created now with git worktree add, plus an empty .codex\ folder
#   S5  (optional)     codex --worktree from main\: Codex creates its own worktree under CODEX_HOME\worktrees
# Codex runs with "-s workspace-write" and a fixed prompt. No flag bypasses approvals, trust or the sandbox.
# Before S1 it copies CODEX_HOME\config.toml to evidence\ (read only on CODEX_HOME). ASCII only (PS 5.1).
param(
    [Parameter(Mandatory = $true)] [ValidateSet('S1', 'S2', 'S3', 'S4', 'S5')] [string] $Session
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$root = Split-Path -Parent $PSScriptRoot
$main = Join-Path $root 'main'
$evidence = Join-Path $root 'evidence'
$sessionsFile = Join-Path $evidence 'sessions.jsonl'
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$prompt = 'Responde solo con la palabra OK. No ejecutes comandos ni leas ficheros.'

function Invoke-Git([string[]] $GitArgs) {
    $ErrorActionPreference = 'Continue'
    $out = & git @GitArgs 2>&1
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs -join ' ') failed: $($out -join ' ')" }
    return @($out | ForEach-Object { "$_" })
}

function Get-Worktrees {
    return @(Invoke-Git @('-C', $main, 'worktree', 'list', '--porcelain') | Where-Object { $_ -match '^worktree ' } |
        ForEach-Object { [IO.Path]::GetFullPath((($_ -replace '^worktree ', '') -replace '/', '\')) })
}

function Read-YesNo([string] $Question) {
    while ($true) {
        $answer = ([string] (Read-Host $Question)).Trim().ToLowerInvariant()
        if ($answer -in @('s', 'si', 'y', 'yes')) { return $true }
        if ($answer -in @('n', 'no')) { return $false }
        Write-Host 'Responde s o n.'
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $main '.git'))) { throw "Missing $main. Run tools\New-PocCodex.ps1 first." }
if (-not (Get-Command codex -ErrorAction SilentlyContinue)) { throw 'codex is not in PATH.' }
[void] [IO.Directory]::CreateDirectory($evidence)
$previous = @()
if (Test-Path -LiteralPath $sessionsFile) {
    $previous = @(Get-Content -LiteralPath $sessionsFile -Encoding UTF8 | Where-Object { $_.Trim() } | ForEach-Object { $_ | ConvertFrom-Json })
}
if ($Session -ne 'S1' -and -not @($previous | Where-Object { $_.session -eq 'S1' }).Count) {
    throw 'Run S1 first: the other sessions check what happens after approving in the main checkout.'
}

$approve = @(
    '- Si aparece "Trust this folder?": elige "Trust and continue".',
    '- Si aparece "Hooks need review": elige "Trust all and continue".'
)
$other = '- Si aparece otra pantalla (sandbox de Windows, modelo nuevo...), elige la opcion que no cambie nada y anotala al final.'
$finish = '- Espera la respuesta "OK" del modelo. Despues escribe /exit y pulsa Intro.'
$created = $false
$codexArgs = @('-s', 'workspace-write', $prompt)
switch ($Session) {
    'S1' {
        $dir = $main
        $title = 'S1 - checkout principal: aprobar carpeta y hooks'
        $expect = 'Esperado: SI pide confiar en la carpeta y SI pide revisar 2 hooks.'
        $steps = $approve + @($other, $finish)
        $configPath = Join-Path $codexHome 'config.toml'
        $backup = Join-Path $evidence 'codex-config.before.toml'
        if (-not (Test-Path -LiteralPath $backup)) {
            if (Test-Path -LiteralPath $configPath) { Copy-Item -LiteralPath $configPath -Destination $backup }
            else { [IO.File]::WriteAllText($backup, '', $utf8) }
            Write-Host "Copia previa de $configPath guardada en $backup"
        }
    }
    'S2' {
        $dir = Join-Path $root 'wt-own'
        $title = 'S2 - worktree vinculado previo, con su propio .codex\hooks.json'
        $expect = 'Esperado segun el codigo de Codex: no pide nada y registra con la etiqueta "main".'
    }
    'S3' {
        $dir = Join-Path $root 'wt-new-nodir'
        $title = 'S3 - worktree nuevo (git worktree add) sin carpeta .codex'
        $expect = 'Esperado segun el codigo de Codex: no pide nada y NO registra.'
    }
    'S4' {
        $dir = Join-Path $root 'wt-new-dir'
        $title = 'S4 - worktree nuevo (git worktree add) con .codex\ vacia'
        $expect = 'Esperado segun el codigo de Codex: no pide nada y registra con la etiqueta "main".'
    }
    'S5' {
        $dir = $main
        $codexArgs = @('--worktree') + $codexArgs
        $title = 'S5 (opcional) - worktree gestionado por Codex (codex --worktree)'
        $expect = 'Esperado segun el codigo de Codex: crea el worktree en CODEX_HOME\worktrees, no pide nada y NO registra.'
    }
}
if ($Session -ne 'S1') {
    $steps = @('- Si aparece "Trust this folder?" o "Hooks need review", acepta igual que en S1 y responde "s" al final: es el dato que buscamos.',
        $other, $finish)
}
if ($Session -in @('S3', 'S4') -and -not (Test-Path -LiteralPath $dir)) {
    $branch = 'poc-' + (Split-Path -Leaf $dir)
    # -B so that a rerun after deleting the folder reuses the branch instead of failing.
    [void] (Invoke-Git @('-C', $main, 'worktree', 'prune'))
    [void] (Invoke-Git @('-C', $main, 'worktree', 'add', '-q', '-B', $branch, $dir))
    $created = $true
}
if ($Session -eq 'S3' -and (Test-Path -LiteralPath (Join-Path $dir '.codex'))) { throw "$dir\.codex must not exist for S3." }
if ($Session -eq 'S4') { [void] [IO.Directory]::CreateDirectory((Join-Path $dir '.codex')) }

$version = ''
try { $version = [string] (& codex --version 2>$null | Select-Object -First 1) } catch {}
Write-Host ''
Write-Host "=== $title ==="
Write-Host "Carpeta: $dir"
Write-Host ("Comando: codex " + (($codexArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '))
Write-Host $expect
$steps | ForEach-Object { Write-Host $_ }
[void] (Read-Host 'Pulsa Intro para abrir Codex')

$before = Get-Worktrees
$start = [DateTime]::UtcNow
Push-Location -LiteralPath $dir
try { & codex @codexArgs } finally { Pop-Location }
$exitCode = $LASTEXITCODE
$end = [DateTime]::UtcNow
$managed = @(Get-Worktrees | Where-Object { $before -notcontains $_ })

Write-Host ''
Write-Host "Sesion $Session terminada. Responde lo que viste en ella:"
$trust = Read-YesNo '1) Aparecio la pantalla "Trust this folder?" (confiar en la carpeta)? [s/n]'
$review = Read-YesNo '2) Aparecio la pantalla "Hooks need review"? [s/n]'
$reply = Read-YesNo '3) El modelo llego a responder al prompt (por ejemplo "OK")? [s/n]'
$note = [string] (Read-Host 'Nota opcional: otros avisos o pantallas (Intro para omitir)')
# In S5 the session runs in the worktree that Codex created, not in main\.
$sessionTree = $dir
if ($Session -eq 'S5') { $sessionTree = if ($managed.Count) { $managed[0] } else { $null } }
$dotCodex = $null
$ownHooks = $null
if ($sessionTree) {
    $dotCodex = Test-Path -LiteralPath (Join-Path $sessionTree '.codex')
    $ownHooks = Test-Path -LiteralPath (Join-Path $sessionTree '.codex\hooks.json')
}

$record = [ordered]@{
    session = $Session
    title = $title
    dir = $dir
    start = $start.ToString('o')
    end = $end.ToString('o')
    codex_exit = $exitCode
    codex_version = $version
    codex_home = $codexHome
    trust_prompt = $trust
    hooks_review_prompt = $review
    reply_ok = $reply
    note = $note
    worktree_created_now = $created
    dot_codex_exists = $dotCodex
    own_hooks_file = $ownHooks
    managed_worktrees = $managed
}
[IO.File]::AppendAllText($sessionsFile, (($record | ConvertTo-Json -Compress -Depth 3) + "`n"), $utf8)

$order = @('S1', 'S2', 'S3', 'S4')
$index = [array]::IndexOf($order, $Session)
if ($index -ge 0 -and $index -lt $order.Count - 1) {
    Write-Host "Guardado. Siguiente: tools\Start-PocSession.ps1 -Session $($order[$index + 1])"
} else {
    Write-Host 'Guardado. Siguiente: tools\Check-PocCodex.ps1 (y pega su salida). S5 es opcional.'
}
exit 0
