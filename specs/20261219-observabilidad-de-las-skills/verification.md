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

## R2 selección

En Windows PowerShell 5.1.26100.10248 con Git 2.52 ejecuté el bloque de R2 privacidad para `.github/scripts/verify-observability.ps1` con este filtro.

```powershell
$filter = 'if ($Name -notmatch "^(only the planner|planner |specification can|setup-observability)") { return }'
```

Antes del cambio, seleccionar un plan y entregar otro produjo un `completed` indebido. Tras la corrección pasaron los 11 casos. El JSONL real acreditó la selección y entrega coincidentes con rotación y la regeneración parcial en carpeta histórica. Se rechazaron ambos cierres ante selecciones o entregas ausentes o contradictorias, rutas inválidas y planes sin cambios. Pasaron también la cobertura parcial y completa de requisitos y las dos huellas SHA-256 LF. Repetí estos dos últimos controles al añadir el intento de cierre parcial previo a la entrega de requisitos. Pasaron ambos.
