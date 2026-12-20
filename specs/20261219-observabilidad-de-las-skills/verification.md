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

## T01 tras las dos correcciones de R2

En `00dacc4`, con Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1, pasaron los cuatro casos de `.github/scripts/verify-observability.ps1` seleccionados con el bloque de R2 privacidad y el siguiente filtro. Comprueban identidades concurrentes, versiones de la copia efectiva, entrega parcial y cancelación, exclusiones y fallos silenciosos.

```powershell
$filter = 'if ($Name -notmatch "^(two concurrent starts|the pinned version|a verified subset|disabled, excluded)") { return }'
```

Pasó también una prueba en memoria con `Invoke-Signal $repo 'claude'` en un directorio desechable de `New-Repo`, con `diagnostic` y `rotationBytes = 1`. El inicio coincidió con `Get-FileHash ai-toolkit/skills/plan-feature/SKILL.md`. El escritor descartó dos selecciones con credenciales sintéticas en `plan` o `session_id`. Tras `selection → baseline → delivery → artifact` rechazó tanto `completed` como `partial`. Una nueva `delivery` posterior al artefacto permitió un único cierre `completed`. Los siete registros JSONL quedaron libres de las credenciales y del contenido del plan. Las señales fueron sintéticas. La sesión real de Claude Code sigue pendiente en [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111).

## Ciclo 2 privacidad

En Windows PowerShell 5.1.26100.10248 y Git 2.52, la nueva regresión reprodujo la filtración en el JSONL `basic`. Tras el cambio pasaron los 16 casos de `.github/scripts/verify-observability.ps1` seleccionados con el bloque de [R2 privacidad](#r2-privacidad) y este filtro.

```powershell
$filter = 'if ($Name -notmatch "^(Claude Agent result|a minimal event|Claude skill is recorded|Codex model request|Codex tool event|two concurrent starts|Claude conversation|GitLab token labels|embedded credentials|opaque IDs|basic level|diagnostic level|overlapping writers|Enable installs under|setup-observability)") { return }'
```

El escritor real excluyó las credenciales sintéticas `npm_`, `hf_`, `sk-or-v1-` y `glpat-` embebidas en hooks v1 y señales v2 en ambos niveles. Los ID opacos coincidieron por huella SHA-256 sin mostrar sus valores originales. Se conservaron UUID, nombres, planes v1 y commits de 40 y 64 caracteres. Pasaron la activación en Git desechable y ambas huellas de publicación LF. Con `Get-SafeLabel` en memoria comprobé además 34 nombres, entre ellos las 15 skills y los seis agentes del catálogo, y tres formatos de ID de sesión.

## Ciclo 2 creación

En Windows PowerShell 5.1.26100.10248 y Git 2.52, el escritor aceptó indebidamente `completed` al crear un `requirements.md` y reemplazar otro. Tras la corrección pasaron los 12 casos de `.github/scripts/verify-observability.ps1` seleccionados con el bloque de [R2 privacidad](#r2-privacidad) y este filtro.

```powershell
$filter = 'if ($Name -notmatch "^(only the planner|planner |specification |setup-observability)") { return }'
```

La entrega mixta ya no acredita `completed` ni `partial`. Pasaron las creaciones parciales y completas, la regeneración de un plan en carpeta histórica y ambas huellas SHA-256 LF. Con `Invoke-Signal $repo 'claude'` en dos directorios desechables (`diagnostic`, `rotationBytes = 1`), la modificación de un único archivo también rechazó ambos cierres para requisitos y permitió `completed` para el plan regenerado. Las señales fueron sintéticas.

## T05 · Lectura de actividad y retrabajo

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 se cargaron las funciones de `Set-Observability.ps1` en memoria hasta `# --- Main`. Se ejecutó `Get-ObservationData -Repository $repo` con Git desechable y el escritor real de `Observe.ps1`, con señales sintéticas y rotación de un byte. Se comprobó lo siguiente.

- D1–D8, dos series con la misma clave, caducidad de una serie al renombrar y recrear su directorio, y espera superior a 60 minutos. El resultado actual de la tarea se leyó del plan.
- Un lote con dos rondas y otro con una. Una aprobación inicial de dos y dos finales de dos. Se comprobaron ordinal, commit y motivo del hallazgo. La causa quedó sin atribuir al desaparecer la serie de origen.
- Petición de modelo sin atribución pese a compartir turno, cero de tokens observado, herramienta vinculada por ID, propietario ambiguo de llamada y revisión, línea truncada y ausencia de etiquetas y contenido sintéticos en la proyección.
- Rechazo de una memoria de revisión sin commit y de la última aprobación tras introducir un cambio posterior sin revisar.

Con `Get-ObservationData -Repository $root` sobre el historial de esta rama hasta `760cfd7` se obtuvo un solo lote en dos ciclos con cuatro rondas y seis correcciones. Se comprobó `Test-ObservationDelivery` para un plan regenerado, un plan sin cambios, dos worktrees distintos y un cierre conversacional. Pasaron el parser de PowerShell y `git diff --check`.

Se usó historial lineal para verificar la secuencia completa. Una historia de revisión con merges dentro del intervalo comprobado queda fuera de los lotes evaluables por ambigüedad de procedencia. La suite completa queda para T10.

## T06 · Agregados diarios del clon

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 se cargaron en memoria las funciones de `Set-Observability.ps1` hasta `# --- Main` y los auxiliares de `.github/scripts/verify-observability.ps1`. Se ejecutaron comprobaciones focalizadas en repositorios Git desechables independientes con `Observe.ps1` como proceso real y entradas sintéticas.

- `Invoke-Installer $real 'Enable' 'codex'`, señales de inicio, actividad y cierre con `Invoke-Signal` y lectura directa de `history.json`. La instalación conservó el cierre antes de solicitar el informe. `Disable` lo mantuvo y `ClearHistory` funcionó con la captura desactivada.
- `Get-ObservationSummary -Repository $main` antes y después de `git worktree remove` mantuvo una invocación, una ejecución y un lote aprobado con los mismos ID, commit de dictamen y fecha de cierre. Las tareas vigentes pasaron de una a cero. La huella del histórico permaneció intacta. Una modificación sin commit de la memoria en el worktree activo invalidó la aprobación en la consulta. En memoria, `Merge-ObservationHistory` conservó un lote tras añadir un segundo ciclo y releer el anterior, con 0/1 al primer intento, 1/1 al final y un hallazgo de verificación.
- `Invoke-Installer $main 'ClearHistory'` con las fuentes presentes conservó íntegros el plan, la memoria, los registros de ejecución y los JSONL. Una consulta devolvió cero cierres. Tras una nueva invocación sobre el mismo plan solo figuró el cierre nuevo, con cero lotes y ejecuciones antiguos.
- Cuatro cierres concurrentes con `Start-Observer -Invocation`, `Send-Payload` y `Wait-Observer` conservaron cuatro casos. Al simular un cierre de dos días en el histórico y en su registro de origen, los siete días predeterminados conservaron los cuatro casos. Con `retentionDays = 1` quedaron tres en la consulta y `SessionStart` retiró físicamente el vencido.
- Un evento de agente Claude vinculado conservó duración y tokens de salida a cero, dejó ausente el contador omitido y excluyó el contenido sensible. Codex y Claude quedaron en grupos distintos. Con histórico ilegible, gestor incompatible, gestor con salida y código 1 o escritor sin gestor, la captura continuó con código 0 y solo el ID de inicio como salida.

Pasaron el parser de ambos scripts, las dos huellas SHA-256 LF y `git diff --check`. La suite completa se reserva para T10. Las entradas de Claude fueron sintéticas.

## T07 · Informe Markdown bajo demanda

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 se lanzaron procesos con `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $scriptPath -Action Report` desde dos repositorios Git desechables independientes. Se leyó stdout como UTF-8. Un repositorio contenía JSONL sintético con señales v2, un evento v1 y una línea ilegible. El otro estaba vacío.

- Con `-Repository "$repo1|$repo2|$repo1" -From 2026-12-20 -To 2026-12-20` desde fuera de Git aparecieron dos repositorios, una finalización de una evaluable y una invocación desconocida. No se reprodujeron rutas, texto sensible ni tokens de modelo sin atribución. No cambió la huella del segmento ni se crearon archivos de histórico.
- Un cierre a medianoche entró al seleccionar ese instante como ambos límites UTC. Quedó fuera al acotar por el día de inicio. Pasaron la ruta predeterminada con espacios y corchetes, la cobertura parcial de eventos inválidos, el informe del clon vacío y el código 1 por fecha imposible, intervalo invertido o repositorio inaccesible. Este último caso conservó la sección del repositorio accesible.
- Se cargó `Set-Observability.ps1` hasta `# --- Main` para ejecutar `Format-ObservationReport -Summary $s -From 2026-12-19 -To 2026-12-19` sobre una muestra en memoria y su copia deserializada. Resultaron 2/2 finalizaciones con un caso desconocido, 1/2 aprobaciones iniciales y 2/2 finales. Al faltar un primer dictamen, la base inicial pasó a 1/1 con un caso sin datos. Sin casos evaluables figuró «no disponible».
- La muestra separó huellas, versiones sin identificar, hallazgos con y sin origen, intervenciones, reanudaciones y correcciones. Se distinguieron ceros de contadores ausentes en un resultado sintético de Claude. El filtro no resolvió una colisión de ID de herramienta. El contador `unreadable` simulado produjo un aviso sobre orígenes omitidos y `ReparsePoint`.

Pasaron el parser de ambos scripts y el cotejo SHA-256 LF con la guía. Las pruebas completas se reservan para T10. Las entradas de Claude fueron sintéticas.
