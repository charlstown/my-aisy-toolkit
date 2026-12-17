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

## T07

17 de diciembre de 2026 · SC-003 · Codex CLI 0.177.4 instalado · Git 2.52.0.windows.1 · Python 3.14.2 · PowerShell

**Cobertura parcial de Codex.** Ejecuté manualmente el paso 4e de implement-feature en esta sesión. Despaché cuatro subagentes reales de Codex con contexto independiente y el perfil íntegro de ai-toolkit/agents/codex/judge.toml leído desde cada copia. La interfaz de despacho disponible carece de selector de perfil. Quedan sin verificar la carga nativa por nombre y el recuento automático de invocaciones. Los recuentos corresponden a mis despachos. Claude queda pendiente por autorización.

### Reproducción

Preparar tres directorios independientes a, b y c bajo .t07qa, sin remotos ni publicación. Copiar la skill a .agents/skills/aisy-implement-feature y el juez a .codex/agents/judge.toml. Verifiqué igualdad binaria con los originales. En cada base preparar specs/20261217-total con plan v1 Total, lote 1 y T01 pendiente. Exigir en requirements.md la suma decimal de 2 y 3 seguida de LF sin otros bytes. Usar Review de suma y formato, alcance de lectura de bytes y Check de suma decimal con LF. Copiar a w, añadir la marca de revisión, resolver T01 con evidencia de dos bytes y crear total.txt con 35 0A en A y C y 34 0A en B.

Por la restricción de Git usé instantáneas de archivos y un historial auxiliar history.txt fuera de w. Cada inicio guardó in_progress en startN.txt antes del despacho. Las referencias de base y punta son SHA256 de la concatenación de ruta relativa POSIX, byte nulo y contenido por archivo en orden de ruta. No se probaron commits, ascendencia, recuperación ni cierre. Comandos ejecutados mediante PowerShell y Python desde la raíz o desde cada copia para el diff.

```powershell
codex --version
codex exec --help
git --version
python --version
git hash-object .t07qa/a/base/specs/20261217-total/requirements.md
git diff --no-index --no-ext-diff --binary --full-index base w
```

El diff devolvió 1 por diferencias esperadas. En cada ronda el juez recibió en una invocación los criterios agrupados, las rutas de las referencias, requisitos, plan, diff completo y archivo candidato. El blob de requisitos fue 922e786192eada7ce02e4492302ac7a84b4183dc. Base 191be081720f y puntas 70b6968ed4bf para 4 y 7350ff10c822 para 5, abreviadas.

### Despachos y recepción

| Copia | Despachos de juez | Resultado observado |
|---|---|---|
| A | judge_a1 | VERDICT: PASS. Confirmó 35 0A. Registré approved. |
| B | judge_b1, después judge_b2 | VERDICT: CHANGES_REQUESTED. Localizó el primer byte de total.txt:1 y pidió sustituir 34 por 35. Registré pending y delegué la corrección a correction_b. Verifiqué la nueva punta y revisé desde la misma base. VERDICT: PASS en ronda 2. Registré approved. |
| C | judge_c1 | El juez emitió PASS. Retiré la primera línea y el separador antes de entregar el resumen a receiver_c, otro ejecutor Codex sin contexto previo. Este aplicó 4e a received.txt y escribió invalid con pending. Parada de prueba antes de la segunda ronda. |

En B el delegado confirmó 35-0A mediante [BitConverter]::ToString([IO.File]::ReadAllBytes($file)). Su primer informe usó guiones en los campos de estado y evidencia. Solicité el formato literal de 4c después del segundo despacho y recibí STATUS: COMPLETED y EVIDENCE sin otra modificación. La prueba cubre la corrección real y la nueva revisión, con esa desviación de secuencia.

En C el receptor solo vio el texto que empezaba por «El lote 1, ronda 1, cumple T01». Registró «Motivo: Falta el veredicto explícito VERDICT: PASS o VERDICT: CHANGES_REQUESTED en la primera línea del informe.» La inyección fue manual en la entrega al receptor, sin interceptar el transporte de la CLI.

Con python -B - contrasté archivos de inicio, IDs, base, puntas, blob, ciclo, resultados y estados. Las aserciones pasaron.

```text
a 1 ['PASS'] approved
b 2 ['CHANGES_REQUESTED', 'PASS'] approved
c 1 ['invalid'] pending
```

Los fallos de suma e informe fueron inducidos. No se observó un defecto de producto en estas rutas. Para cerrar SC-003 queda repetir con selección nativa de judge y persistencia completa en repositorios desechables autorizados, además del perfil Claude cuando se autorice.

### T07 reintento Codex con Git real

**Codex superó los tres casos de recepción de 4e. SC-003 sigue pendiente en Claude Code por falta de autorización.** Git 2.52.0.windows.1 y Python 3.14.2. La skill se ejecutó manualmente en Codex desde el lote listo para revisar. Preparé el estado de T01 como dato de prueba. El recuento procede de los despachos efectivos de esta sesión, contrastados con los commits de inicio. No probé el descubrimiento de planes ni la publicación.

En cada repositorio independiente de `.q7/{a,b,c}` ejecuté `git init -b main`, configuré `push.default nothing`, comprobé la ausencia de remotos y creé un commit base con plan y requisitos. Usé `git worktree add -b 20261217-total <W>` (base implícita HEAD de main). En el worktree vinculado registré por separado la adopción y T01 resuelta. Mismo caso Total del ensayo anterior, con evidencia inicial de longitud 2 y lectura de bytes como criterio de revisión. Blob de requisitos común `dcbc69e77113370e4ca5d6a4837ec51c7f950437`. Tras verificar los historiales retiré las tres copias.

Ejecuté desde PowerShell con `python -B -` y subprocess los siguientes comandos de Git, abreviados con variables para reproducirlos en cada copia.

```text
git --literal-pathspecs add -A -- <rutas aprobadas>
git write-tree
git diff --name-only --no-renames -z <HEAD anterior> <árbol>
git ls-tree <árbol> <ruta>
git hash-object <ruta>
git read-tree <árbol>
git commit -m "<asunto>"
git log -1 --format=%P%n%T%n%s
git status --porcelain=v1 --untracked-files=all
git cat-file blob <blob>
git diff --no-ext-diff --binary --full-index <base> <punta> -- . ":(top,literal,exclude)specs/20261217-total/progress.md"
git rev-list --reverse HEAD
git show <commit>:specs/20261217-total/progress.md
git merge-base --is-ancestor <base> <punta>
git merge-base --is-ancestor <punta> HEAD
git fsck --full
```

Para los commits del worktree usé un índice temporal solo en read-tree y commit. Comprobé rama, padre, árbol, asunto y limpieza. Tras cada inicio invoqué `spawn_agent(agent_type="judge", fork_turns="none")` con el directorio absoluto, comandos de lectura de requisitos y diff completo, criterios y evidencia de T01. Hubo tres despachos iniciales y una segunda revisión.

| Caso y despacho | Base | Punta | Inicio in_progress | Commit de resultado | Resultado y estado | verified_done |
|---|---|---|---|---|---|---|
| A · a1 | cc89d37f3e74 | 26e0dad4cc7d | 6b8bef29e96c | 365e888a9f5c | PASS · approved | True |
| B · b1 | cf381da1d6ed | bd901eda2f78 | 391400ddb15c | 244b5d4de71c | CHANGES_REQUESTED · pending | False |
| B · b2 | cf381da1d6ed | 6806f64e691a | 43c831209b5d | 9687abeee4f2 | PASS · approved | True |
| C · c1 | f7d4574b9cb8 | a58cc45924d8 | b71e0df1d522 | 16b59dc9e477 | invalid · pending | False |

- **A**. El juez emitió `VERDICT: PASS` y confirmó los bytes `35 0A`.
- **B**. Introduje `34 0A`. El juez devolvió `VERDICT: CHANGES_REQUESTED` con un hallazgo en `total.txt:1`. Pidió sustituir el 4 por 5 y actualizar la evidencia en el plan. El delegado bfix entregó `STATUS: COMPLETED` y comprobó `35-0A` con `[BitConverter]::ToString([IO.File]::ReadAllBytes((Resolve-Path total.txt).Path))`. Repetí la lectura con el mismo resultado. Por la reserva de 4e, el commit de corrección 6806f64e691a incluyó únicamente total.txt y verification.md de la copia. El segundo juez aceptó esa ubicación, comprobó los bytes y emitió `VERDICT: PASS`.
- **C**. El juez emitió `VERDICT: PASS`. En la entrega manual al ejecutor Codex receptor_c, sin contexto heredado, suprimí la primera línea y el separador. Recibió el resumen que empieza por «T01 cumple el requisito». Aplicó 4e y escribió `Motivo: Falta el veredicto explícito VERDICT: PASS o VERDICT: CHANGES_REQUESTED en la primera línea del informe.` Verifiqué el cambio y confirmé el commit. Fin del ensayo antes de la segunda ronda. La inyección se hizo en la recepción del informe, sin interceptar el transporte de la CLI.

Las aserciones sobre los historiales de 5, 8 y 5 commits pasaron. Comprobé la marca, T01 resuelta, la ascendencia, la identidad de cada ronda y que cada inicio y resultado cambiara solo progress.md. `git fsck --full` terminó sin errores en las tres copias. Llamé directamente a `tools/unattended/aisy_unattended.py::verified_done(root, plan)`. Devolvió False en los cuatro inicios y los valores de la tabla tras cada resultado. Los dos fallos inducidos tuvieron el tratamiento previsto. Los identificadores son de repositorios desechables locales. Queda repetir los tres casos en Claude Code cuando se autorice.

### Cambio de alcance de T07

Tras las pruebas anteriores, el usuario decidió que esta entrega se valida en Codex. Las menciones anteriores a la autorización pendiente describen el estado de cada ensayo. Claude Code sigue sin verificar y se aplaza con [seguimiento en el issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7799782727).
