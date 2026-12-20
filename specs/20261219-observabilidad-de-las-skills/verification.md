# Verificación de la observabilidad de las skills

## R2 privacidad

En Windows PowerShell 5.1.26100.10248 con Git 2.52, la regresión reprodujo el inicio indebido con `s:glpat-…` antes de la corrección. Tras el cambio pasaron los 11 casos seleccionados de `.github/scripts/verify-observability.ps1`. El escritor real excluyó las credenciales sintéticas de etiquetas e identificadores, incluido `plan`, en los JSONL de `basic` y `diagnostic`. Se conservaron los hooks v1 y los identificadores válidos de control. Coincidieron ambas huellas SHA-256 con LF.

Filtro aplicado en memoria para reservar la suite completa a T10.

```powershell
$path = (Resolve-Path -LiteralPath .github/scripts/verify-observability.ps1).Path
$suite = [IO.File]::ReadAllText($path).Replace('$PSScriptRoot', '(Split-Path -Parent $path)')
$filter = 'if ($Name -notmatch "^(Claude Agent result|Claude skill is recorded|Codex model request|Codex tool event|Claude conversation|GitLab token labels|embedded credentials|basic level|diagnostic level|setup-observability)") { return }'
$suite = $suite.Replace('$script:cases++', $filter + [Environment]::NewLine + '  $script:cases++')
if (-not $suite.Contains($filter)) { throw 'Filter missing' }
. ([scriptblock]::Create($suite))
```
