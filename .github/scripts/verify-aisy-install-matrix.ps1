# Exercises the catalog installation contract in isolated directories.
# Run with: powershell -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$catalog = Get-Content (Join-Path $root 'catalog.yaml') -Raw
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ("aisy-install-matrix-" + [guid]::NewGuid())
$checks = 0

function Get-Skills([string] $profile) {
  $pattern = "(?ms)^  $([regex]::Escape($profile)):\r?\n    skills:\r?\n(?<skills>(?:      - ai-toolkit/skills/[^\r\n]+\r?\n)+)"
  $match = [regex]::Match($catalog, $pattern)
  if (-not $match.Success) { throw "No skills declared for profile $profile" }
  return @([regex]::Matches($match.Groups['skills'].Value, 'ai-toolkit/skills/([^/]+)/SKILL\.md') | ForEach-Object { $_.Groups[1].Value })
}

function Get-Utils {
  $utils = @([regex]::Matches($catalog, '(?m)^    - ai-toolkit/skills/([^/]+)/SKILL\.md\r?$') | ForEach-Object { $_.Groups[1].Value })
  if (-not $utils.Count) { throw 'No utils declared in packs.utils' }
  return $utils
}

# Reads as UTF-8 in any PowerShell edition and reduces a CRLF checkout to LF.
function Get-NormalizedText([string] $relativePath) {
  return [IO.File]::ReadAllText((Join-Path $root $relativePath)).Replace("`r`n", "`n")
}

function Get-InstructionsSource {
  $declared = [regex]::Matches((Get-NormalizedText 'catalog.yaml'), '(?m)^instructions:(?<value>[^\n]*)$')
  if ($declared.Count -ne 1) { throw "catalog.yaml must declare the instructions key exactly once, found $($declared.Count)" }
  $path = $declared[0].Groups['value'].Value.Trim()
  if ($path -cnotmatch '^ai-toolkit/instructions/[^/\s]+\.md$') { throw "catalog.yaml instructions is not a single ai-toolkit/instructions/<name>.md path: '$path'" }
  if (-not (Test-Path -LiteralPath (Join-Path $root $path) -PathType Leaf)) { throw "The instructions source does not exist: $path" }
  return $path
}

# The installers rely on the first and last lines being the markers, and on no other mention of them.
function Assert-BlockMarkers([string] $path) {
  $text = Get-NormalizedText $path
  $lines = @($text -replace '\n\z', '' -split "`n")
  $markers = @(
    @{ Name = 'begin'; Place = 'first'; Index = 0; Pattern = '^\s*<!-- aisy-toolkit:begin(?:\s(?:(?!-->).)*)?-->\s*$' },
    @{ Name = 'end'; Place = 'last'; Index = $lines.Count - 1; Pattern = '^\s*<!-- aisy-toolkit:end -->\s*$' }
  )
  foreach ($marker in $markers) {
    $token = "aisy-toolkit:$($marker.Name)"
    $mentions = [regex]::Matches($text, [regex]::Escape($token)).Count
    if ($mentions -ne 1) { throw "$path must mention $token exactly once, as its marker and never quoted in the text; found $mentions" }
    if ($lines[$marker.Index] -cnotmatch $marker.Pattern) { throw "$path must have the $token marker alone on its $($marker.Place) line" }
  }
}

function Get-LauncherTemplate([string] $setupText, [string] $platformName) {
  $pattern = '(?ms)^#### ' + $platformName + ' launcher template\n+```markdown\n(?<body>.*?)^```$'
  $match = [regex]::Match($setupText, $pattern)
  if (-not $match.Success) { throw "setup-ai.md has no $platformName launcher template" }
  return $match.Groups['body'].Value
}

# The step ends at the next heading or, inside a launcher template, at engine item 5.
function Assert-InstructionsStep([string] $label, [string] $installer, [string] $heading, [string[]] $required) {
  if (-not $installer.Contains('ai-toolkit/instructions/<name>.md')) { throw "$label does not validate the catalog instructions path" }
  $found = [regex]::Matches($installer, "(?m)^$heading`$")
  if ($found.Count -ne 1) { throw "$label must have the instructions step exactly once, found $($found.Count)" }
  $rest = $installer.Substring($found[0].Index + $found[0].Length)
  $next = [regex]::Match($rest, '(?m)^(?:#{1,4} |5\. )')
  $section = if ($next.Success) { $rest.Substring(0, $next.Index) } else { $rest }
  foreach ($literal in $required) {
    if (-not $section.Contains($literal)) { throw "$label instructions step does not mention '$literal'" }
  }
}

function Assert-ObservabilityOffer([string] $label, [string] $installer, [string] $guideUrl) {
  $preflight = [regex]::Matches($installer, '(?ms)^### Step 3a [^\n]+\n(?<body>.*?)(?=^(?:### Step 4 |4\. ))')
  $offer = [regex]::Matches($installer, '(?ms)^### Step 4b [^\n]+\n(?<body>.*?)(?=^(?:### Step 5 |5\. ))')
  $writes = [regex]::Match($installer, '(?m)^(?:### Step 4 |4\. Derive )')
  if ($preflight.Count -ne 1 -or $offer.Count -ne 1 -or -not $writes.Success -or
      $preflight[0].Index -ge $writes.Index -or $offer[0].Index -le $writes.Index) {
    throw "$label must classify the installation before writing and offer observability once afterwards"
  }
  foreach ($literal in @('Before the first local write', 'AGENTS.md', 'config.local.json',
      'git rev-parse --path-format=absolute --git-common-dir', 'confirmed targets only')) {
    if (-not $preflight[0].Groups['body'].Value.Contains($literal)) { throw "$label preflight lacks '$literal'" }
  }
  $body = $offer[0].Groups['body'].Value
  foreach ($literal in @('compatible first installation', 'Updates keep the existing choice',
      'absolute-observability-path', 'You can ask me to enable it later', 'in a separate turn',
      'Only an explicit affirmative answer', 'already confirmed runtime', $guideUrl)) {
    if (-not $body.Contains($literal)) { throw "$label offer lacks '$literal'" }
  }
  if ([regex]::Matches($body, '(?m)^> [^\n]+\?$').Count -ne 1 -or
      $body.IndexOf('Only an explicit affirmative answer') -gt $body.IndexOf($guideUrl)) {
    throw "$label must ask one question before handing off to the activation guide"
  }
}

try {
  foreach ($platform in @('claude', 'codex')) {
    $skillsRoot = if ($platform -eq 'claude') { '.claude/skills' } else { '.agents/skills' }
    foreach ($profile in @('default', 'ui-ux')) {
      $repo = Join-Path $tempRoot "$platform-$profile"
      $destinationRoot = Join-Path $repo $skillsRoot
      $legacy = Join-Path $destinationRoot 'legacy-skill/SKILL.md'
      New-Item -ItemType Directory -Force -Path (Split-Path $legacy) | Out-Null
      Set-Content -LiteralPath $legacy -Value 'historical skill must remain' -NoNewline

      $names = @(Get-Skills $profile) + @(Get-Utils)
      foreach ($name in $names) {
        $source = Join-Path $root "ai-toolkit/skills/$name/SKILL.md"
        $destination = Join-Path $destinationRoot "aisy-$name/SKILL.md"
        New-Item -ItemType Directory -Force -Path (Split-Path $destination) | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination
        if (-not (Test-Path -LiteralPath $destination)) { throw "$platform/$profile did not install aisy-$name" }
        if ((Get-FileHash $source).Hash -ne (Get-FileHash $destination).Hash) { throw "$platform/$profile changed aisy-$name content" }
        if (Test-Path -LiteralPath (Join-Path $destinationRoot "$name/SKILL.md")) { throw "$platform/$profile planned an unprefixed $name destination" }
        $checks++
      }

      if (-not (Test-Path -LiteralPath $legacy)) { throw "$platform/$profile removed the historical skill" }
    }
  }

  $setup = Get-Content (Join-Path $root 'setup-ai.md') -Raw
  foreach ($literal in @('Trigger on /aisy-setup-ai.', 'name: aisy-setup-ai', 'Trigger on $aisy-setup-ai.')) {
    if (-not $setup.Contains($literal)) { throw "Missing global launcher contract: $literal" }
    $checks++
  }

  $instructions = Get-InstructionsSource
  Assert-BlockMarkers $instructions

  $setupText = Get-NormalizedText 'setup-ai.md'
  $claudeTemplate = Get-LauncherTemplate $setupText 'Claude'
  $codexTemplate = Get-LauncherTemplate $setupText 'Codex'
  # Only the text before the templates, so a template cannot stand in for the bootstrap step.
  $bootstrap = $setupText.Substring(0, $setupText.IndexOf('#### Claude launcher template'))

  $markerNames = @('AGENTS.md', 'aisy-toolkit:begin', 'aisy-toolkit:end')
  $withImport = $markerNames + '@AGENTS.md'
  $setupStep = '### Step 4a \S+ install the repository instructions'
  Assert-InstructionsStep 'setup-ai.md' $bootstrap $setupStep $withImport
  Assert-InstructionsStep 'setup-ai.md Claude launcher template' $claudeTemplate $setupStep $withImport
  Assert-InstructionsStep 'setup-ai.md Codex launcher template' $codexTemplate $setupStep $markerNames
  Assert-InstructionsStep 'setup-other.md' (Get-NormalizedText 'setup-other.md') '#### 4\.5 Repository instructions' $markerNames

  $guideUrl = 'https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md'
  Assert-ObservabilityOffer 'setup-ai.md' $bootstrap $guideUrl
  Assert-ObservabilityOffer 'Claude launcher' $claudeTemplate $guideUrl
  Assert-ObservabilityOffer 'Codex launcher' $codexTemplate $guideUrl
  $instructionsBlock = Get-NormalizedText $instructions
  $activationRequest = 'Activa la observabilidad'
  $managedPrompt = [regex]::Match($instructionsBlock, '(?m)^<!-- [^\n]*' + $activationRequest + '[^\n]* -->$')
  if (-not $managedPrompt.Success -or -not $managedPrompt.Value.Contains('Enable') -or
      -not $managedPrompt.Value.Contains($guideUrl)) {
    throw "$instructions must map the activation request to the Enable guide in a managed comment"
  }

  Write-Host "OK: $checks prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils; instructions source and installer steps verified."
  Write-Host 'OK: first-install observability offer and managed activation comment verified.'
}
finally {
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
