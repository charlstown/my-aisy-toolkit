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

## T08 · Informe y ciclo de los agregados

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 se ejecutó el bloque de [R2 privacidad](#r2-privacidad) con este filtro de `.github/scripts/verify-observability.ps1`.

```powershell
$filter = 'if ($Name -notmatch "^Report ") { return }'
```

Pasaron los cinco casos con `Enable`, el escritor instalado y `Set-Observability.ps1 -Action Report` en procesos reales de repositorios Git desechables.

- SC-003 y SC-006. Una entrega de plan verificada y un cierre conversacional dieron 2/2 finalizaciones y un caso sin datos. El inicio interrumpido quedó fuera de la comparación por huella y sin tasa evaluable. Se comprobaron un clon vacío, dos clones en la misma consulta, ambos límites UTC inclusivos y el rechazo de un intervalo invertido.
- Se distinguieron los ceros de duración y tokens de los contadores ausentes. La petición satisfactoria de Codex no cambió el bloqueo funcional ni aportó tokens a la invocación. Un hook v1 sin vínculo quedó separado. Se excluyó un evento con esquema desconocido.
- SC-002 y SC-004. Dos lotes en tres rondas con dictámenes y correcciones en Git dieron 1/2 aprobaciones iniciales y 2/2 finales. Dos series compartían plan, tarea y ordinal. El informe separó la espera y la reanudación, un hallazgo con origen acreditado y otro sin atribución. Tras `git worktree remove` desaparecieron las tareas vigentes. Dos lecturas mantuvieron los mismos datos y los mismos bytes de `history.json`.
- Con registros v1 de seis y ocho días, el plazo predeterminado conservó solo el primero. Con `retentionDays = 1` quedó fuera de la consulta y `SessionStart` lo retiró del histórico. Se conservó una invocación reciente tras caducar su segmento.
- Una edición pendiente de la memoria invalidó la aprobación anterior. `ClearHistory` mantuvo intactos los planes, revisiones, ejecuciones y JSONL. La consulta y el cierre posterior sobre el mismo plan respetaron el corte.

Pasaron el parser y `git diff --check`. Las entradas de ambos runtimes fueron sintéticas. La suite completa queda para T10 y la sesión real de Codex para T11. Claude Code sigue pendiente en [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111).

## Lote 2 · Entrega

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con filtros en memoria sobre `.github/scripts/verify-observability.ps1`. Este filtro reúne los siete controles distintos de los pases focalizados.

```powershell
$filter = 'if ($Name -notmatch "^(Report requires each implementation|Report preserves both|Report respects live|Report distinguishes verified|Report keeps native|Report expires work|setup-observability)") { return }'
```

Antes de la corrección, `history.json` registró `completed` sin selección, con `delivery.linked = false` ante un commit inexistente y con un commit anterior a la resolución de la tarea. Tras la corrección pasaron los siete controles con scripts reales, señales sintéticas y repositorios Git desechables independientes.

- El informe dejó esos tres cierres y una selección doble con una sola entrega en `unknown`, con `missing_proof / 4`. La entrega válida y la tarea parcial dieron 1/2 finalizaciones. Un histórico anterior con el vínculo fallido tampoco aportó una finalización.
- Se mantuvo 1/1 tras retirar el worktree de dos lotes aprobados. Al cambiar una aprobación en un worktree activo, la consulta dejó el cierre sin acreditar. Pasaron también los controles de borrado, caducidad, versiones, métricas nativas y ambas huellas SHA-256 LF.
- Con las funciones de `Set-Observability.ps1` cargadas hasta `# --- Main`, `Test-ObservationDelivery $call $end` comprobó dos planes con entregas en worktrees distintos, segundo vínculo fallido, orden inverso y cierre vacío. En otro Git desechable del verificador, `Test-ImplementationCommit $plan $head $data.Batches` aceptó el plan histórico resuelto sin adopción y rechazó tarea pendiente, revisión obligatoria ausente y marca retirada.

La suite completa queda para T10.

## Lote 2 · Consolidación

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con dos filtros en memoria sobre `.github/scripts/verify-observability.ps1`. Cada pase usó los scripts reales, señales sintéticas y repositorios Git desechables independientes.

```powershell
# Regresiones y huellas
$filter = 'if ($Name -notmatch "^(Report retains|Cleanup selection|setup-observability)") { return }'
# Controles afectados y huellas
$filter = 'if ($Name -notmatch "^(Report expires|Report preserves both|Report respects live|Report requires each implementation|disabled, excluded|Disable -Worktree excludes|setup-observability)") { return }'
```

Antes del cambio, ambas regresiones fallaron por ausencia de `history.json`. Después pasaron 3/3 y 7/7 controles, nueve distintos.

- `New-ReviewedReport 'interrupted' -InterruptAfterReview` archivó la ejecución al verificar la tarea y el lote al recibir el dictamen, con la fecha del registro v1 y la del commit de revisión respectivamente. Tras `git worktree remove`, dos lecturas de `Report` mantuvieron una ejecución, 1/1 aprobaciones y una invocación desconocida sin cierre. La tarea salió de la vista vigente. Los bytes del histórico permanecieron idénticos.
- La selección previa a la retirada conservó la fecha de un registro v1 anterior sin atribuirlo a la limpieza. La pausa y la exclusión del worktree impidieron su archivo, incluso desde otro checkout. Tras `ClearHistory`, otra selección dejó intacta la fuente y el histórico vacío. Pasaron también la caducidad, la validación de entregas, las dos series independientes, la revisión modificada y ambas huellas SHA-256 LF.
- En una variante en memoria de `New-ReviewedReport 'resumed' -InterruptAfterReview`, dos rondas `invalid` dejaron el ciclo 1 bloqueado. Una nueva selección con el ciclo 2 abierto retiró ese cierre. Tras el nuevo `PASS` y la retirada del worktree, `Invoke-Installer $sample.Main 'Report'` contó 1/1 aprobaciones finales, con tres rondas conservadas y dos invocaciones sin desenlace.

La suite completa queda para T10.

## Lote 2 · Motivos

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con este filtro en memoria sobre `.github/scripts/verify-observability.ps1`. Cada caso de integración usó los scripts reales, señales sintéticas y repositorios Git desechables independientes.

```powershell
$filter = 'if ($Name -notmatch "^(Report preserves both|Report preserves causal|Report retains a verified|Report respects live|Report expires work|Cleanup selection|setup-observability)") { return }'
```

Antes del cambio fallaron los dos controles de atribución. No había grupo de planificación ni motivo en el grupo sin atribuir. Después pasaron los siete controles, incluida la comprobación de las dos huellas SHA-256 de publicación con LF.

- `New-ReviewedReport 'causes' -WithCorrections -PlannerOrigin` registró un motivo de verificación para `aisy-plan-feature` en Claude con su huella y la versión de prueba `v1.2.3`, otro motivo sin atribuir y los dos cierres para `aisy-implement-feature` en Codex. El texto privado del hallazgo quedó fuera del histórico.
- Tras caducar el JSONL del planificador sin cierre, una nueva selección conservó ambos motivos en el día UTC de cierre del lote. Tras retirar el worktree, dos consultas `Invoke-Installer $main 'Report' -From $close -To $close` conservaron la atribución y los bytes del histórico. `ClearHistory` dejó ambos motivos fuera del informe.
- Con las funciones de `Set-Observability.ps1` hasta `# --- Main`, `Merge-ObservationHistory $history $data $closer.invocation_id` y `Get-DailyObservationGroups $history` separaron un motivo de verificación atribuido a `aisy-plan-feature` y cinco sin autoría en una muestra en memoria de seis hallazgos. Una segunda autoría incompatible dejó los seis sin atribuir. También pasaron los casos con corte en el instante del cierre, autoría tardía con y sin titular del cierre, referencia histórica por ID a otro día y rechazo de texto libre en las dimensiones del hallazgo.

La suite completa queda para T10.

## Lote 2 · Pendientes

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) sobre `.github/scripts/verify-observability.ps1` con estos dos filtros en memoria. Cada pase usó los scripts reales, señales sintéticas y repositorios Git desechables independientes.

```powershell
$filter = 'if ($Name -notmatch "^(Report shows pending|Report preserves causal|setup-observability)") { return }'
$filter = 'if ($Name -notmatch "^(Report preserves both|Report retains a verified|Report respects live|Report expires work|Report distinguishes verified)") { return }'
```

Antes del cambio, el nuevo caso falló en `pending verdict`. Tras la corrección pasaron 3/3 y 5/5 controles, incluidas las dos huellas SHA-256 LF y la retirada del worktree. El parser de PowerShell aceptó ambos scripts modificados.

- `New-ReviewedReport 'pending' -WithCorrections -PlannerOrigin -BeforeCorrections { … }` separó los dictámenes con `GIT_COMMITTER_DATE`. Antes de corregir, el informe mostró un lote aprobado y otro pendiente con `CHANGES_REQUESTED`, un motivo de verificación atribuido al planificador y otro sin atribuir. La tasa inicial fue 1/2 y la final 1/1 con un caso sin datos. Solo el lote cerrado entró en el histórico.
- Tras el cierre, `Invoke-Installer $sample.Main 'Report' -From $first -To $first` mantuvo las tasas del primer instante. La consulta en `$last` mostró 1/1 final, sin primeros dictámenes ni hallazgos del instante anterior. El intervalo completo dio 1/2 inicial y 2/2 final en dos lotes, tres rondas y dos hallazgos. El informe filtra cada ronda y sus hallazgos por la fecha del dictamen. El agregado diario conserva los motivos en el día UTC del cierre del lote.
- Con las funciones de `Set-Observability.ps1` hasta `# --- Main`, `Format-ObservationReport -Summary $s -From $at -To $at` mostró 0/1 inicial y final no disponible con un caso sin datos para un único lote pendiente con segunda ronda en curso. También pasaron la primera ronda inválida, los límites a ambos lados del dictamen y la exclusión en el instante exacto del corte de retención.

La suite completa queda para T10.

## Lote 2 · Ciclo 1 · Ronda 2 · Hallazgo 1

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con estos filtros sobre `.github/scripts/verify-observability.ps1`. Cada pase usó señales sintéticas y los scripts reales en los directorios desechables del verificador. Se comprobó la ruta de cada directorio temporal antes de retirarlo.

```powershell
$filter = 'if ($Name -notmatch "^(Report requires new verified work|Report requires each implementation|setup-observability)") { return }'
$filter = 'if ($Name -notmatch "^(a verified subset|Report retains a verified|Report respects live|Report expires work|Report distinguishes verified|Report preserves both)") { return }'
```

Antes del cambio, `Invoke-Installer $main 'Report'` dio 0/5 en la nueva regresión. Tras corregir el lector pasaron 3/3 y 6/6 controles, incluidas las dos huellas SHA-256 LF. Al reforzar la comprobación de identidad de las actividades históricas, repetí los tres primeros en dos pases. Pasaron 2/2 y 1/1, el parser de ambos scripts modificados y `git diff --check`.

- Un cierre sin actividades, un artefacto con commit inexistente, un despacho sin resultado, un commit anterior y un resultado `[blocked]` quedaron en `unknown`. La tasa fue `no disponible` con cinco casos sin datos.
- Al añadir una tarea nueva con registro v1 se obtuvo 0/1 y `missing_proof / 5`. El informe conservó esos valores al leer un histórico que declaraba los cinco cierres como `partial`, primero con los JSONL presentes y después sin ellos y con el worktree de prueba retirado.
- Una tarea nueva sin registro v1 y la entrega de uno de dos planes seleccionados acreditaron dos parciales. Con una entrega completa y cuatro sin prueba, la tasa fue 1/3 con cuatro casos sin datos.
- `Test-ObservationDelivery $call $call` pasó 22 comprobaciones en memoria, entre ellas la coincidencia del segundo del commit con el del despacho, vínculos incompatibles y cierres bloqueados, abandonados o desconocidos. Git solo aporta segundos, por lo que también se comprobó el orden de selección, despacho y artefacto con las marcas de las señales.

La suite completa queda para T10.

## Lote 2 · Ciclo 1 · Ronda 2 · Hallazgo 2

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con estos filtros sobre `.github/scripts/verify-observability.ps1`. Usé los scripts reales y señales sintéticas en los repositorios Git desechables del verificador. Comprobé la ruta de cada temporal antes de retirarlo.

```powershell
$filter = 'if ($Name -notmatch "^(Report keeps finding|setup-observability)") { return }'
$filter = 'if ($Name -notmatch "^(Report shows pending|Report preserves causal|Report preserves both|Report retains a verified|Report respects live|Report expires work|Cleanup selection)") { return }'
```

Antes del cambio, `New-ReviewedReport 'reopen' -PlannerOrigin -InterruptAfterReview -BlockFirstCycle` perdió el grupo del planificador en la primera lectura pendiente. Tras la corrección pasaron 2/2 controles del primer filtro, incluidas las dos huellas SHA-256 LF, y 7/7 del segundo. Repetí el primer pase al añadir el corte de borrado y la prueba de caducidad. También pasaron el parser de PowerShell de ambos scripts modificados y `git diff --check`.

- Tras caducar el JSONL del planificador, `Invoke-Installer $main 'Report'` mantuvo la atribución de `verification` a `aisy-plan-feature` en Claude con su huella. Mientras el ciclo 2 seguía pendiente, antes y después de consolidar, la aprobación inicial fue 0/1 y la final quedó sin datos. Un segundo hallazgo con autores y motivos incompatibles conservó ambos conflictos tras perder también el segmento del primer ejecutor.
- Con `retentionDays = 1` quedaron fuera los hallazgos del cierre de dos días antes. La consulta dejó intacto el histórico. Con el plazo original, el nuevo cierre registró el motivo del planificador con la versión verificada `v1.2.3`. La consulta anterior a `git worktree remove` y las dos posteriores contaron un solo lote, tres rondas, dos hallazgos y 1/1 aprobaciones finales. Al simular `cleared_at` en la fecha exacta del primer cierre, una nueva selección conservó la aprobación posterior sin regenerar los hallazgos antiguos.
- Con las funciones de `Set-Observability.ps1` hasta `# --- Main`, pasaron 17 aserciones en memoria sobre `Merge-ObservationHistory`, `Read-ObservationHistory`, `Save-ObservationHistory` y `Update-ObservationHistory -Clear`. Incluyeron el salto directo al nuevo cierre sin atribuirlo a la invocación anterior, una consolidación tardía del ciclo antiguo, el vencimiento exacto, la retirada física de la evidencia pendiente y el rechazo de texto libre anidado.

La suite completa queda para T10.

## T05 · Ciclo 2

En `d08951e`, con Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1, pasaron 3/3 casos de `.github/scripts/verify-observability.ps1`. Ejecuté el bloque de [R2 privacidad](#r2-privacidad) con este filtro en memoria y comprobé la ruta del directorio temporal antes de retirarlo. Cada caso usó los scripts reales con señales sintéticas en un repositorio Git desechable distinto.

```powershell
$filter = 'if ($Name -notmatch "^(Report requires new verified work|Report preserves both|Report respects live)") { return }'
```

- `Invoke-Installer $main 'Report'` acreditó como `partial` la tarea nueva vinculada al registro v1. Los cierres sin actividad, con commit inexistente, solo despacho, commit anterior o tarea bloqueada quedaron en `unknown`. La tasa fue 0/1 con `missing_proof / 5` incluso al releer un histórico que marcaba esos cinco cierres como parciales, con y sin los JSONL y el worktree de origen.
- Dos series con la misma clave mantuvieron sus identidades. Dos lecturas tras retirar el worktree conservaron dos lotes, tres rondas, 1/2 aprobaciones iniciales y 2/2 finales. El informe separó intervención, decisión y reanudación de los dos hallazgos de T02, uno con motivo de verificación y otro sin atribuir.
- Cambiar `PASS` a `in_progress` en la memoria vigente dejó sin acreditar el cierre archivado y produjo `invalid_review / 1`. Tras `ClearHistory`, una nueva invocación sobre el mismo plan no recuperó los cierres borrados.

Para D1–D8, la reutilización de rutas y los conflictos de atribución se conserva la evidencia de [T05](#t05--lectura-de-actividad-y-retrabajo) y del [segundo hallazgo de la ronda 2](#lote-2--ciclo-1--ronda-2--hallazgo-2). La suite completa queda para T10.

## T06 · Ciclo 2

En `423bf06`, con Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1, pasó 1/1 caso de `.github/scripts/verify-observability.ps1`. Ejecuté el bloque de [R2 privacidad](#r2-privacidad) con este filtro en memoria, los scripts reales y señales sintéticas. Comprobé las rutas del worktree de prueba y del repositorio Git desechable antes de retirarlos.

```powershell
$filter = 'if ($Name -notmatch "^Report keeps finding origins") { return }'
```

- Al reabrir el lote tras caducar el JSONL del planificador, `Report` mantuvo el motivo `verification` de `aisy-plan-feature` en Claude antes y después de consolidar. El segundo hallazgo siguió sin atribuir por conflicto de autoría y motivo.
- Con `retentionDays = 1` vencieron los hallazgos del cierre de dos días antes sin alterar el histórico. Con el plazo original, el nuevo cierre conservó la versión verificada `v1.2.3`. La consulta previa a la retirada del worktree y las dos posteriores mostraron un lote, tres rondas, dos hallazgos, 0/1 aprobaciones iniciales y 1/1 finales. Los bytes de `history.json` no variaron. Simular `cleared_at` en el primer cierre impidió recuperar los hallazgos y conservó la aprobación posterior.

`git diff --exit-code 55648aa..HEAD -- .github/scripts/verify-observability.ps1 ai-toolkit/observability` confirmó que siguen vigentes los [controles de la corrección](#lote-2--ciclo-1--ronda-2--hallazgo-2) sobre la salida de la vista activa, el vencimiento original y el borrado sin alterar las fuentes. La suite completa queda para T10.

## Lote 2 · Ciclo 2 · Ronda 1 · Hallazgo 1

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) sobre `.github/scripts/verify-observability.ps1`. Cada pase usó los scripts reales, señales sintéticas y los repositorios Git desechables del verificador. Antes de retirar cada temporal comprobé la ruta absoluta, el directorio padre, el nombre y la ausencia de redirección.

```powershell
$filter = 'if ($Name -notmatch "^(Report respects live|Report preserves both|setup-observability)") { return }'
$filter = 'if ($Name -notmatch "^(Report checks archived|Report requires new verified work)") { return }'
$filter = 'if ($Name -notmatch "^(Report requires each implementation|Report expires work)") { return }'
```

Antes de corregir el lector, `Report respects live` reprodujo la tasa 1/1 al caducar el JSONL con el dictamen aún en `in_progress`. Tras la corrección pasaron 3/3, 2/2 y 2/2 controles, respectivamente.

- Con el dictamen editado, `Report` mantuvo `unknown`, la finalización sin datos, ninguna aprobación final e `invalid_review / 1` antes y después de envejecer el segmento nueve días y ejecutar `SessionStart`. Al restaurar `PASS` volvió 1/1 aun sin el JSONL. El histórico conservó sus bytes. `ClearHistory` impidió recuperar los cierres borrados.
- Tras caducar los segmentos de tres invocaciones con dos planes en worktrees distintos, dejar el segundo plan pendiente retiró la entrega completa y la parcial que dependían de él. El primer plan mantuvo su parcial verificado, con tasa global 0/1 y `missing_proof / 2`. Tras restaurar el segundo plan y retirar su worktree se mantuvo el 1/3 inicial. Una copia pendiente en otro worktree de la misma rama conservó ese 1/3.
- Se mantuvieron la tarea parcial acreditada por el registro v1, la caducidad desde el cierre, las tres rondas de dos lotes tras la retirada y ambas huellas SHA-256 LF. Pasó el parser de los dos scripts modificados. Con las funciones de `Set-Observability.ps1` cargadas hasta `# --- Main`, `Test-ObservationDelivery $call $call $plans @()` pasó nueve comprobaciones en memoria sobre evidencia parcial independiente, rechazo de un despacho aislado, procedencia de la revisión y conservación de las pruebas archivadas.

La suite completa queda para T10.

## Lote 2 · Ciclo 2 · Ronda 1 · Hallazgo 2

En Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1 ejecuté el bloque de [R2 privacidad](#r2-privacidad) con estos filtros sobre `.github/scripts/verify-observability.ps1`. Usé los scripts reales, señales sintéticas y repositorios Git desechables independientes. Antes de retirar cada temporal comprobé la ruta absoluta, el directorio padre, el nombre y la ausencia de redirección.

```powershell
$filter = 'if ($Name -notmatch "^(Report resolves hook|setup-observability)") { return }'
$filter = 'if ($Name -notmatch "^(Report distinguishes|Report keeps native token|Report expires work)") { return }'
```

Antes de corregir el lector, `Report resolves hook owners` perdió los tres conflictos al caducar solo el primer segmento. Tras la corrección pasaron 2/2 y 3/3 controles. También pasó el parser de ambos scripts modificados y coincidieron las dos huellas SHA-256 con LF.

- Dos cierres de Claude compartían un ID de agente, uno de herramienta y un tercer resultado cuyo ID de agente apuntaba a una invocación y el de herramienta a la otra. `Report` mantuvo `ambiguous_call / 3`, dos `PostToolUse` y un `PostToolUseFailure` sin atribuir. Ninguna invocación recibió los 9 ms y 23/19 tokens del primer resultado ni las medidas de los otros dos. Se comprobó con todos los segmentos, tras perder el primero, en dos lecturas sin los segmentos originales y con un histórico v1 que duplicaba los eventos entre ambos propietarios. El informe conservó los bytes del archivo.
- `Invoke-Installer $main 'Report' -From $close -To $close` dejó una sola invocación evaluable en cada cierre, sin resolver los conflictos. En el instante UTC del primer hook apareció un único evento sin atribuir. Se mantuvieron dos resultados legítimos del mismo agente, con 0 y 17 ms, sus ceros y los contadores ausentes. Reutilizar identificadores en otra sesión u otro runtime conservó las medidas correspondientes.
- `ClearHistory` impidió que una nueva invocación con el mismo ID de agente recuperara un hook anterior aún presente en el JSONL. Pasaron también los controles de caducidad desde el cierre, filtros por clon y contadores nativos.
- Con las funciones de `Set-Observability.ps1` hasta `# --- Main`, `Resolve-ObservationHooks $history $data` y `Assert-ObservationBase $bad` pasaron ocho comprobaciones en memoria. Cubrieron el lector sin histórico, un hook tardío, la unión de actividades conservadas y actuales, el recuento único, la persistencia del conflicto, el límite inferior exclusivo y el rechazo de texto libre. Los eventos en conflicto se conservan una sola vez en el campo opcional `ambiguous_hooks` y vencen desde su propio instante UTC porque carecen de un cierre atribuible.

La suite completa queda para T10.

## T09 · Instalación y activación voluntaria

En Windows PowerShell 5.1.26100.10248 con Git 2.52.0.windows.1, `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` salió con 0. Verificó las 59 copias por destino y perfil, el contrato de primera instalación y consentimiento en las tres rutas, y el comentario del bloque gestionado que lleva a Enable. La comprobación de las instrucciones del instalador es estática.

Ejecuté el bloque de [R2 privacidad](#r2-privacidad) con el siguiente filtro sobre `.github/scripts/verify-observability.ps1`.

```powershell
$filter = 'if ($Name -notmatch "^(Enable installs under|Enable is idempotent|Report distinguishes verified|Report respects live review edits|setup-observability)") { return }'
```

Pasaron 5/5 casos con salida 0. Los scripts reales instalaron ambas copias bajo el directorio Git en repositorios desechables, actualizaron hooks idempotentemente, filtraron el informe por UTC y por clon, y limpiaron los agregados sin borrar las fuentes ni reconstruirlas en la siguiente lectura. También coincidieron las dos huellas SHA-256 LF publicadas. `git diff --check` salió con 0. La interacción real del instalador, la reactivación en otra sesión y la actualización quedan para T11.

## T10 · Controles integrados de Windows

El 24 de diciembre de 2026 probé la revisión `0592b1bac2c6c171dbe733772e1150b94ee95f14` desde la raíz de su worktree en Windows 11 Home x64 (compilación 26300), con Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1. Ejecuté una sola pasada de cada comando.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1
```

| Control | Salida | Resultado |
|---|---:|---|
| Observabilidad | 0 | Pasaron 74 controles, incluidos privacidad, activación, concurrencia, informes, atribución, caducidad e histórico tras la retirada del worktree. Coincidieron las huellas SHA-256 LF publicadas. |
| Registro de ejecución | 0 | Pasaron los ejemplos y el esquema v1, la derivación D1–D8, el ciclo de vida de worktrees y la neutralidad del consumidor. |
| Matriz de instalación | 0 | Pasaron 59 verificaciones de destinos y perfiles para Claude Code y Codex, además de la oferta inicial y el comentario gestionado de activación. |
| Convención de prefijos | 0 | Pasaron los destinos, lanzadores y comandos públicos de las 15 skills del catálogo. |

Los controles ejecutaron los scripts reales con señales sintéticas y repositorios desechables o comprobaron los contratos estáticos de instalación. El ensayo interactivo de Codex corresponde a T11. La validación interactiva de Claude Code sigue abierta en [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111). La verificación en CI corresponde a la PR.
