# PoC Codex CLI - removes from CODEX_HOME\config.toml only the entries Codex wrote for the PoC folders.
#   Preview (default, writes nothing): powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools\Remove-PocCodexTrust.ps1
#   Apply:                             ... tools\Remove-PocCodexTrust.ps1 -Apply
# A block is removed only if its header names a PoC path (this folder or a worktree that S5 created) and every
# line in it is trust_level, trusted_hash, trusted_content_hash or enabled. Anything else is reported and kept.
# With -Apply it first saves a copy in evidence\codex-config.before-cleanup.toml. ASCII only (PS 5.1).
param([switch] $Apply, [string] $CodexHome)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$evidence = Join-Path $root 'evidence'
if (-not $CodexHome) { $CodexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' } }
$configPath = Join-Path $CodexHome 'config.toml'

function Get-NormPath([string] $Path) {
    if (-not $Path) { return '' }
    $p = $Path -replace '/', '\'
    try { $p = [IO.Path]::GetFullPath($p) } catch {}
    return $p.TrimEnd('\').ToLowerInvariant()
}

if (-not (Test-Path -LiteralPath $configPath)) { Write-Output "No existe $configPath. Nada que hacer."; exit 0 }
$pocKeys = @(Get-NormPath $root)
$sessionsFile = Join-Path $evidence 'sessions.jsonl'
if (Test-Path -LiteralPath $sessionsFile) {
    $pocKeys += @(Get-Content -LiteralPath $sessionsFile -Encoding UTF8 | Where-Object { $_.Trim() } |
        ForEach-Object { ($_ | ConvertFrom-Json).managed_worktrees } | Where-Object { $_ } | ForEach-Object { Get-NormPath $_ })
}

$bytes = [IO.File]::ReadAllBytes($configPath)
$hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
$text = (New-Object System.Text.UTF8Encoding($false)).GetString($bytes)
if ($hasBom) { $text = $text.Substring(1) }
$newline = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "\r?\n"

# Split into blocks: each block is a header line and the lines up to the next header.
$blocks = @()
$current = @{ Header = $null; Lines = New-Object System.Collections.Generic.List[string] }
foreach ($line in $lines) {
    if ($line -match '^\s*\[') {
        $blocks += $current
        $current = @{ Header = $line; Lines = New-Object System.Collections.Generic.List[string] }
    }
    $current.Lines.Add($line)
}
$blocks += $current

$remove = @()
$kept = @()
foreach ($block in $blocks) {
    if (-not $block.Header) { continue }
    $normalized = ($block.Header -replace '/', '\').ToLowerInvariant()
    if (-not @($pocKeys | Where-Object { $_ -and $normalized.Contains($_) }).Count) { continue }
    $body = @($block.Lines | Select-Object -Skip 1 | Where-Object { $_.Trim() })
    $unexpected = @($body | Where-Object { $_ -notmatch '^\s*(trust_level|trusted_hash|trusted_content_hash|enabled)\s*=' })
    if ($unexpected.Count) { $kept += $block } else { $remove += $block }
}

if (-not $remove.Count -and -not $kept.Count) { Write-Output "config.toml no tiene entradas del PoC ($configPath)."; exit 0 }
foreach ($block in $remove) {
    Write-Output "Se quita: $($block.Header.Trim())"
    $block.Lines | Select-Object -Skip 1 | Where-Object { $_.Trim() } | ForEach-Object { Write-Output "    $_" }
}
foreach ($block in $kept) { Write-Output "Se conserva (tiene otras claves, revisalo a mano): $($block.Header.Trim())" }
if (-not $Apply) { Write-Output "Vista previa: no se ha cambiado nada. Ejecuta con -Apply para quitarlas de $configPath."; exit 0 }
if (-not $remove.Count) { Write-Output 'Nada que quitar.'; exit 0 }

$backup = Join-Path $evidence 'codex-config.before-cleanup.toml'
[void] [IO.Directory]::CreateDirectory($evidence)
[IO.File]::WriteAllBytes($backup, $bytes)
$output = New-Object System.Collections.Generic.List[string]
foreach ($block in $blocks) {
    if ($remove -contains $block) { continue }
    foreach ($line in $block.Lines) { $output.Add($line) }
}
$newText = $output -join $newline
$encoding = New-Object System.Text.UTF8Encoding($hasBom)
[IO.File]::WriteAllText($configPath, $newText, $encoding)
if ([IO.File]::ReadAllText($configPath) -cne $newText) {
    [IO.File]::WriteAllBytes($configPath, $bytes)
    throw "The file did not read back as written; the original was restored."
}
Write-Output "Hecho: $($remove.Count) bloques quitados de $configPath. Copia anterior: $backup"
exit 0
