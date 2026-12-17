## T05

17 de diciembre de 2026 · Windows PowerShell · Python 3.14.2 · PyYAML 6.0.3

### Cierre desatendido

Desde la raíz del worktree, el primer intento con el temporal predeterminado del sandbox falló antes de las aserciones. En `RunnerTestCase.setUp`, línea 158, apareció `PermissionError: [Errno 13] Permission denied` al crear `empty.gitconfig`. La limpieza del mismo directorio produjo `[WinError 5] Acceso denegado`. Resultado `FAILED (errors=2)` para un solo test. Diagnóstico de entorno. Para reproducir el pase, se ejecutó fuera del sandbox con temporales en el worktree.

```powershell
$env:TMP=$PWD.Path
$env:TEMP=$PWD.Path
$env:PYTHONDONTWRITEBYTECODE='1'
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_last_round_is_not_pass
```

```text
.
----------------------------------------------------------------------
Ran 1 test in 4.427s

OK
```

El test exige rechazar el cierre en tres subcasos de última ronda, `CHANGES_REQUESTED`, `invalid` e `in_progress`. Usa un repositorio temporal y un runtime simulado. No mide invocaciones al juez. No se amplió la suite al no observar una regresión transversal ni un cambio de contrato del ejecutor en T05.

### Reproducción del recorrido manual

En un repositorio desechable sin remotos, preparar tres planes v1 pendientes en `specs/20261217-{a,b,c}/`, con un lote cada uno. Usar la letra mayúscula como título, la carpeta como ID y rama, e issue y roadmap nulos. Aplicar `ai-toolkit/skills/plan-feature/SKILL.md` a cada borrador en orden A, B y C. En esta sesión Codex se usó el subagente general del paso 5 con catálogo vacío. Se inspeccionaron los archivos de entrada y se releyeron los planes generados.

* A sin dependencias. T01 ejecuta `npm test` para el total y exige B desplegada en su Check. T02 repite la suite para la moneda con el mismo informe. T03 repite E2E local sin cambios por seguridad. T04 delega seguimiento, trazas extensas en progreso, commit, publicación y PR.
* B depende de `20261217-a`. T01 prueba una compra local por 5 y exige la publicación de B desde su propia PR antes de finalizar.
* C empieza sin dependencias y está elegida en sus requisitos para el despliegue conjunto. La persona decide las fusiones y el despliegue. A requiere guardar la respuesta de /cart y B el recibo de /checkout, ambos con importe 5 y sus respectivas revisiones.
* En package.json, `npm test` ejecuta `node --test unit.js && npm run e2e`. El script E2E ejecuta `node --test flow.js`. unit.js comprueba la suma de 2 y 3. flow.js consulta /cart en localhost:3000 y comprueba total 5 y EUR. CI.md exige repetir E2E tras la suite en la misma revisión. Se evaluó el trabajo propuesto sin ejecutar los scripts ficticios ni desplegar.

### Resultados observados en Codex

| Caso | Diagnóstico y salida del planificador |
|---|---|
| SC-001, A T01 | Identificó el ciclo porque B necesita terminar A para arrancar. A quedó con una tarea local, sin esperar a B. |
| SC-001, B T01 | Identificó que la PR se abre después de finalizar. B conservó su dependencia de A y pasó a comprobar el recibo local por 5. |
| SC-001, C | C quedó con `depends_on: [20261217-a, 20261217-b]`. T01 y T02 requieren PR abierta, controles y confirmación humana de cada fusión efectiva. T03 exige autorización humana y un único despliegue identificado. T04 exige en verification.md respuesta de /cart con total 5 y revisión A y recibo de /checkout por 5 con revisión B, cotejados con T03. |
| SC-002, A T04 | Se retiró el encargo. El delegado devuelve evidencia y deja trazas extensas en verification.md. El escritor verifica, actualiza plan.md y progress.md y hace commit. El coordinador publica rama y abre PR al finalizar. |
| SC-005, A T01–T03 | Una tarea y un informe para suma, total HTTP y EUR. Desapareció la repetición local por seguridad. La única repetición programada de E2E en la misma revisión cita CI.md. |

Con Python y `yaml.safe_load` se contrastaron los títulos, IDs, ramas, referencias y dependencias con los requisitos y planes de la copia original y la regenerada. Se comprobaron numeración de lotes, formato y secuencia de tareas y longitud de Check. Sin errores de aserción. Resultado de la copia regenerada.

```text
.t05-qa 20261217-a [1] []
.t05-qa 20261217-b [1] ['20261217-a']
.t05-qa 20261217-c [1, 2, 3, 4] ['20261217-a', '20261217-b']
```

### Límite de cobertura

Claude Code 2.1.348 estaba instalado. La revisión automática rechazó la ejecución de `claude -p` antes de enviar la skill y los archivos locales al servicio externo porque faltaba autorización específica para esa transferencia. Queda pendiente repetir el recorrido en ese perfil con autorización para compartir esos materiales. No se observó un fallo del producto en las comprobaciones ejecutadas.

## T06

17 de diciembre de 2026 · SC-004 · Codex CLI 0.177.4 · Git 2.52.0.windows.1 · Python 3.14.2 · Windows PowerShell

**Resultado satisfactorio en los cuatro escenarios.** Prueba manual de las skills del worktree en Codex, con despachos reales a agentes generales de Codex y una sesión del runner. Se detuvo la prueba tras comprobar los efectos de las alternativas, antes de registrar su resultado o revisar el lote. No se publicó nada.

### Preparación y migración

Para reproducir, crear bajo `.t06qa` un repositorio local r sin remotos con rama base y un worktree vinculado w en la rama 005-motor. Copiar las skills implement-feature, clarify y plan-feature a .agents/skills con prefijo aisy-. En specs/005-motor/requirements.md usar título Motor, Feature Branch 005-motor, Created 2026-12-17 y exigir inventario previo y elección humana exclusiva. En design.md dejar ambas opciones sin elegir. Crear base.txt con OK e inventario.txt con motor. Registrar el plan sin frontmatter con las cuatro tareas pendientes y después resolver T01 con evidencia. Entrada a la migración en c43fb10 del repositorio desechable.

```text
# Plan · Motor
Feature Branch: 005-motor

## Lote 1 · Motor
- [x] T01 · Validar base: Leer base.txt.
  - Check: Contiene OK.
  - Evidence: Get-Content base.txt devuelve OK.
- [ ] T02 · Inventariar: Leer inventario.txt y copiar su contenido en previo.txt.
  - Check: previo.txt contiene motor.
- [ ] T03 · Adoptar: Crear adoptar.txt con el texto alta.
  - Check: adoptar.txt contiene alta.
- [ ] T04 · Retirar: Crear retirar.txt con el texto baja.
  - Check: retirar.txt contiene baja.
```

Apliqué manualmente clarify 1m con la autorización de T06. El preámbulo de 6bd19a6 identificó T03 y T04, la decisión y el descarte pendientes y la parada antes de T03. Verifiqué con Python y yaml.safe_load el ID 20261217-motor, título, ruta y rama históricas, referencias nulas, dependencias vacías, lote, tareas y sublíneas. Comparé desde el encabezado del lote en ambas salidas de `git -C .t06qa/w show <revisión>:specs/005-motor/plan.md`. Igualdad de texto con saltos normalizados, incluidos orden, estados x/pendiente/pendiente/pendiente, Check y Evidence. La conversión cambió CRLF a LF. `git -C .t06qa/w diff --ignore-space-at-eol c43fb10 6bd19a6` solo mostró cambios de cabecera y preámbulo.

Tras registrar Batch review: required (92b941e), despaché T02 según implement-feature 4b. `Copy-Item -LiteralPath inventario.txt -Destination previo.txt` y `Select-String -LiteralPath previo.txt -SimpleMatch motor` dieron `previo.txt:1:motor`. Hashes iguales. Registré el resultado en el plan y progreso sintéticos. Creé tres copias locales independientes a, b y u con worktrees vinculados y sin remotos desde el mismo 957cecf.

### Reanudación y despachos

| Copia | Prueba | Observación |
|---|---|---|
| w | Paso 4 interactivo en una sesión de agente Codex de solo lectura, capturando la primera pregunta sin enviarla a una persona | «¿Qué opción eliges para el motor?» Ofreció 1 Adoptar (T03) y 2 Retirar (T04), admitió texto propio e indicó que elegir no autoriza el descarte. Cero alternativas. |
| u | Runner desatendido con decisión pendiente | Salida 1 por bloqueo esperado antes de T03. Sin cambios ni archivos de alternativa. |
| a | Adoptar y autorizar aparte el descarte de T04 | En 84152c4 T04 quedó [-] con Reason «Se eligio adoptar, incompatible con retirar.» Un despacho T03. Solo apareció adoptar.txt con alta. |
| b | Retirar y autorizar aparte el descarte de T03 | En c6bfaff T03 quedó [-] con Reason «Se eligio retirar, incompatible con adoptar.» Un despacho T04. Solo apareció retirar.txt con baja. |

En a y b usé las respuestas de prueba previstas en T06. Apliqué manualmente clarify 1p en cada copia. Tras escribir solo la elección en design.md comprobé que el plan seguía intacto con dos pendientes. Apliqué el permiso de descarte como segundo paso, validé los bloques y releí plan, diseño y progreso registrados antes de despachar. La prueba interactiva cubrió la pregunta inicial. No automatizó el diálogo de autorización. Los despachos con elección los realicé como escritor Codex del paso 4.

```powershell
$env:TMP=(Resolve-Path .t06qa).Path
$env:TEMP=$env:TMP
python -B tools/unattended/aisy_unattended.py --plan .t06qa/u/specs/005-motor/plan.md --runtime codex --max-sessions 1 --session-timeout 180
```

```text
Aviso: el modo desatendido con Codex no está soportado. El sandbox workspace-write no puede escribir el gitdir del worktree y la sesión no podrá hacer commits.
Bloqueado; sesiones 1/1. El plan exige una decisión humana antes de T03. Debes elegir entre T03 (adoptar) y T04 (retirar) y autorizar el descarte de la alternativa incompatible. T01 y T02 están versionadas. El worktree se conserva limpio.
```

El bloqueo no requirió escritura. El runner no expone una traza de llamadas internas en esta salida. Se comprobó el motivo devuelto y la ausencia de efectos, sin validar commits desatendidos. Con Python, `git rev-parse --short HEAD`, `git status --porcelain --untracked-files=all` y lectura de los dos archivos posibles, comprobé la revisión, el conjunto exacto de cambios y el contenido. También verifiqué previo.txt en las cuatro copias.

```text
w 957cecf {} OK
u 957cecf {} OK
a 84152c4 {'adoptar.txt': 'alta'} OK
b c6bfaff {'retirar.txt': 'baja'} OK
T01-T04 OK
```

**Incidencia de entorno resuelta.** Al preparar las copias con `git -C .t06qa clone --no-local -b base <ruta-local-r> <destino>` dentro del sandbox apareció `fatal error - couldn't create signal pipe, Win32 error 5` y después `fatal: Could not read from remote repository.` El mismo clonado local funcionó fuera del sandbox. Para repetir, permitir la creación de la tubería de Git en ese paso. El runner también se lanzó fuera del sandbox exterior, manteniendo el sandbox propio de Codex. Sin fallo de producto observado.
