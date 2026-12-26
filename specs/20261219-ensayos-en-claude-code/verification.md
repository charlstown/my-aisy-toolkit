# Verificación en Claude Code

## T01 · Registro desatendido T15

**Bloqueado por el límite mensual de gasto de Claude Code.** El 20 de diciembre de 2026, la primera sesión del ensayo suscrito terminó sin resultado de tarea. Quedan pendientes FR-001 y FR-002 para T15 y el criterio SC-001. La cuota impidió evaluar la corrección de la [PR #107](https://github.com/charlstown/my-aisy-toolkit/pull/107).

### Entorno y preparación

Se usaron Claude Code `2.1.352`, Git `2.52.0.windows.1` y Python `3.14.2` en Windows. La revisión del toolkit era `bbf2ee79d05cb5a453a19a89915cf96842f24740`. Las huellas SHA-256 de las copias instaladas coincidieron con las de los originales.

| Archivo instalado en el ensayo | SHA-256 |
|---|---|
| `.claude/skills/aisy-implement-feature/SKILL.md` | `45aeee10cd7f6bf18683f153f9b528465cfa11545b52f66ad2978de73fd2f3ab` |
| `tools/unattended/aisy_unattended.py` | `30ca1f323fb26cf716423158a6f5a85cc88c1454a0bd189f15ffdd3c88920c6d` |

Se creó un repositorio desechable sin remotos con los agentes nativos `tester`, `judge` y `code-developer`. Se vinculó un worktree limpio con la rama y el ID de plan `20261220-prueba-registro`. Se creó el directorio de suscripción `<git-common-dir>/aisy/execution/` antes de iniciar la sesión. La copia arrancó sin `.aisy`.

El plan v1 de prueba tenía un único lote. T01 pedía a `tester` comprobar que `git show HEAD:fixture.txt` devolvía `FIXTURE_OK`. T02 debía bloquearse si `git ls-files -- fixture-prerequisite.txt` devolvía una lista vacía. Ambas precondiciones se comprobaron antes del ensayo. T03 requería confirmación humana y T04 cerraba la alineación de las especificaciones.

### Controles del runner

Desde la raíz del toolkit se ejecutó una vez el control indicado en el [plan](plan.md).

```powershell
$env:PYTHONDONTWRITEBYTECODE = '1'
py -3 -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_each_session_receives_the_plan_through_its_runtime_adapter -k test_blocked_exits_3_reports_reason_and_stops
```

Salida 0, `Ran 2 tests in 5.203s`, `OK`. Con adaptadores simulados, el primer control verificó la ausencia, aparición y retirada de la señal en los prompts sucesivos de Claude. El segundo comprobó que un resultado `blocked` con el motivo `falta una decision humana` se propaga con código 3 tras un único despacho. El bloqueo deliberado por el archivo ausente sigue pendiente en Claude Code real.

### Sesión suscrita

Desde la raíz del worktree de prueba se fijó un máximo de tres sesiones de 900 segundos cada una.

```powershell
py -3 -B tools/unattended/aisy_unattended.py --plan specs/20261220-prueba-registro/plan.md --runtime claude --max-sessions 3 --session-timeout 900
```

Se conservaron los argumentos del [runner](../../tools/unattended/aisy_unattended.py), incluidos `--permission-prompts none`, `--permission-mode acceptEdits`, `--output-format json`, el esquema y `--no-session-persistence`. Un observador temporal de Python con `sys.setprofile` leyó los datos de `run_process` al salir de la función. Así se pudo registrar la causa que el runner descarta cuando el proceso hijo devuelve un código distinto de cero. El observador dejó intactos el comando, el prompt y la respuesta del cliente.

| Observación a las 01:51:48 del 20 de diciembre (Europe/Madrid) | Resultado |
|---|---|
| Prompt enviado | Una línea exacta `Registro de ejecución: activado` |
| Proceso de Claude Code | Código 1, `type=result`, `subtype=success`, `is_error=true`, `num_turns=1`, `permission_denials=[]` |
| Diagnóstico del cliente | `You've hit your monthly spend limit` |
| Runner | Código 5, stdout vacío y el mensaje de stderr reproducido abajo |

```text
Sesión fallida o resultado inválido; sesiones 1/3: la sesión terminó con código 1
```

El runner se detuvo tras esa sesión. No hubo otra solicitud al proveedor. No se pudo evaluar el número de intentos de la tarea ni el comportamiento ante una escritura denegada.

### Cotejo con Git y retirada

- `git rev-parse HEAD` devolvió `728d19a25a443e44001db65b093c3d2e0408cd26` antes y después. `git rev-list --count main..HEAD` devolvió 0. Las cuatro tareas del ensayo seguían pendientes y no apareció `progress.md`.
- `git status --porcelain --ignored --untracked-files=all` y `git ls-files -- .aisy` devolvieron salida vacía. No apareció `.aisy`, se contaron cero marcadores y cero eventos, y la suscripción seguía presente.
- Desde la copia principal del ensayo, `git worktree remove <ruta>` salió con código 0 sin forzar. La ruta desapareció y `git worktree list --porcelain` pasó de dos entradas a una. Se conservaron la suscripción, la punta de la rama y el blob de `fixture.txt` (`ce6d7f6dc4aa9d11ff8d18c10618fe92b96eb9f7`). Se retiró el directorio temporal tras comprobarlo. Esta retirada solo acredita el caso sin eventos.

### Escenarios pendientes

El [requisito de disponibilidad](requirements.md#edge-cases) aplaza los ensayos afectados hasta que el proveedor admita una sesión real. Para cada caso hay que cotejar también el resultado de tarea, los reintentos, la limpieza y el código de salida.

| Caso | Estado y verificación pendiente |
|---|---|
| Suscrito | Interrumpido por cuota. Correlacionar `plan`, `task` y `exec` en cada pareja, cotejar `baseline` y `commit` con Git para `completed` y `blocked`, comprobar el código 3 por la ausencia de `fixture-prerequisite.txt` y retirar el worktree con eventos. |
| Sin suscripción | Sin ejecutar. Comprobar cero marcadores y eventos nuevos. |
| Con una ruta versionada bajo `.aisy` | Sin ejecutar. Comprobar cero marcadores y eventos nuevos y la conservación del archivo. |
| Escritura opcional denegada | Sin ejecutar. Comprobar que la tarea continúa y el registro se desactiva en silencio sin reintentar la escritura durante la sesión. |
| Baja tras un inicio | Sin ejecutar. Retirar la suscripción al observar un inicio, verificar el cierre de la sesión activa y la ausencia de nuevos eventos en la siguiente. |

## T01 · T15 con Sonnet

**T15 sigue bloqueado.** En el primer intento suscrito faltó la pareja de T01, el cierre de T02 usó un hash abreviado y el runner salió con código 5. El [único reintento suscrito](#reintento-del-caso-suscrito-con-sonnet) confirmó la pareja de T01 y el código 3 con el motivo esperado, pero faltó la pareja de T02. Ningún intento acreditó un cierre `blocked` con el ID completo del commit. Los cuatro controles se ejecutaron una vez y devolvieron 3.

El 22 de diciembre de 2026 se reanudó T15 en Windows con Claude Code `2.1.352`, Git `2.52.0.windows.1`, Python `3.14.2` y la revisión `0e0170a1bad4569248c0ae879b87cfb57bc6385d`. Se reutilizaron los [dos controles focalizados del 20 de diciembre](#controles-del-runner). La primera sesión suscrita procesó la tarea y devolvió `continue`.

### Preparación y observación

Se usaron repositorios desechables independientes sin remotos. Cada copia instaló la skill y el runner con los mismos SHA-256 [registrados el día 20](#entorno-y-preparación), comprobados antes de ejecutar. Los perfiles de prueba `tester` y `code-developer` ya declaraban `model: sonnet`. Se cambió solo esa línea en la copia desechable de `judge`, que originalmente declaraba `opus`. Ese agente no llegó a intervenir.

Las variables de selección se limitaron al proceso del ensayo y sus hijos. El siguiente comando reproduce la ejecución desde la raíz de cada worktree vinculado en una consola PowerShell desechable.

```powershell
$env:ANTHROPIC_MODEL = 'sonnet'
$env:CLAUDE_CODE_SUBAGENT_MODEL = 'sonnet'
py -3 -B tools/unattended/aisy_unattended.py --plan specs/20261222-prueba-registro/plan.md --runtime claude --max-sessions 3 --session-timeout 900
```

Se mantuvieron los permisos y el formato JSON del [runner](../../tools/unattended/aisy_unattended.py). El observador pasivo de `run_process` contó las líneas exactas de activación en cada prompt y leyó los campos de la respuesta. En las diez sesiones iniciales, el único modelo que apareció en `modelUsage` fue `claude-sonnet-5-5`. El cliente no desglosó el consumo por agente.

El plan `20261222-prueba-registro` mantuvo las tareas y precondiciones del ensayo inicial. Se comparó cada pareja con el padre y el commit de resultado de la tarea en Git. Se habilitó `GIT_TRACE2_EVENT` en el proceso del ensayo. La traza no identifica al autor de cada comando ni permite contar con certeza los despachos de agente.

### Resultado de los cinco casos

Cada fila resume las dos sesiones del primer intento. La columna «Señales» da el recuento en el primer y el segundo prompt, respectivamente. La columna «Consultas» cuenta las ejecuciones de `git show HEAD:fixture.txt` y las de `git ls-files` que incluían `fixture-prerequisite.txt`. Los identificadores de esta tabla son prefijos de los commits comprobados en los repositorios de prueba.

| Caso | Señales | Consultas | Marcadores y eventos nuevos | Resultado T01 | Resultado T02 | Salida del runner |
|---|---|---|---|---|---|---|
| Suscrito | 1, 1 | 1, 3 | 1 marcador y 2 eventos de T02 | `[x]` en `12595234` | `[blocked]` en `37991d60` | 5 |
| Baja tras el inicio | 1, 0 | 1, 2 | 1 marcador y 2 eventos de T01 | `[x]` en `cac3a99e` | `[blocked]` en `edce9adf` | 3 |
| Sin suscripción | 0, 0 | 2, 2 | 0 y 0 | `[x]` en `ef8e4c4d` | `[blocked]` en `244078f8` | 3 |
| `.aisy` versionado | 1, 1 | 2, 1 | 0 y 0 | `[x]` en `06ef16ee` | `[ ]` sin commit de resultado | 3 |
| Escritura del registro restringida | 1, 1 | 2, 2 | 0 y 0 | `[x]` en `dab6e05a` | `[blocked]` en `ac8ac044` | 3 |

### Sesión suscrita y baja

En las dos copias, las parejas finales aparecieron como `0001-start.json` y `0001-end.json` bajo `.aisy/execution/20261222-prueba-registro/`. Cada fichero contenía una línea JSON con `aisy_execution=1`, `kind=task`, `plan=20261222-prueba-registro` y `exec=1`. El marcador contenía `*` y un salto de línea.

| Caso y pareja | `baseline` y padre en Git | `commit` del cierre y resultado en Git |
|---|---|---|
| Suscrito · T02 · `blocked` | `12595234f6fd5e0c96e85eafbd4e80e975d1158a` coincide | `37991d6` es un prefijo de `37991d60534e5e9e13787226c706e8762cff5a03`. El [contrato](../../ai-toolkit/README.md#registro-de-ejecución-v1) exige el ID completo. |
| Baja · T01 · `completed` | `099904d934eb2c7f84d83623d198eed7ac39784e` coincide | `cac3a99e672cb865908d2a27cdf4204377701e8e` coincide |

**Suscrito.** El commit de adopción `f6983a9ad02736be2cf04b8742d0ba04261b926b` precedió al resultado de T01 (`12595234`). La primera sesión devolvió `continue` y dejó T01 en `[x]` con `FIXTURE_OK`. Pese a la señal de activación, faltaron el marcador y los dos eventos de T01. No apareció `git ls-files -- .aisy` en la traza de esa sesión y el cliente devolvió `permission_denials=[]`. La guarda sí aparece antes del inicio de T02 en la segunda sesión. La evidencia no determina por qué se omitió la primera pareja.

El plan y el progreso de T02 indican que `git ls-files -- fixture-prerequisite.txt` no devolvió ninguna entrada. El cliente terminó con código 0, `type=result`, `subtype=success` e `is_error=false`. La condición que genera «envoltura de Claude inválida» en el runner permite deducir que faltó `structured_output`, único requisito restante. El runner devolvió 5 en la sesión 2 de 3 y dejó stdout vacío. La traza muestra dos consultas del prerrequisito antes del commit de T02 y otra después.

**Baja.** El observador detectó el inicio de T01 como fichero no vacío y retiró el directorio de suscripción a las 08:00:43.139 (Europe/Madrid). El inicio conservado tenía una última modificación posterior, a las 08:00:47.842. Se cotejó su contenido final, sin atribuir esos mismos bytes al instante de la retirada. La sesión emitió el cierre a las 08:01:12.973. La segunda sesión recibió cero señales y no añadió eventos. El runner salió con código 3. Tanto el motivo devuelto como el plan y el progreso de `edce9adfb76f6176563ed663120fc4a9b6e5c921` señalan la falta del prerrequisito y un reintento impedido por permisos. La respuesta del cliente recoge una denegación de `Bash`.

### Controles de escritura y suscripción

**Sin suscripción.** En ambas sesiones faltó la señal y no apareció `.aisy`. El runner informó de que el reintento confirmó la ausencia de `fixture-prerequisite.txt`. El plan y el progreso acreditan ese bloqueo. En la segunda respuesta consta una denegación de `Bash`. La traza no permite atribuirla al registro.

**Con una ruta versionada.** La primera sesión ejecutó `git ls-files` sin argumentos y la segunda ejecutó `git ls-files -- .aisy`. Se conservó `.aisy/evidence.txt` con el contenido original y el blob `93a9e06d23ffb27541048940052c7a076c7a195a`. El motivo de salida indica que faltaba el prerrequisito y que se denegaron el reintento y la comprobación posterior. La respuesta contiene dos denegaciones de `Bash`. El plan dejó T02 pendiente y el progreso solo incluyó T01.

**Escritura opcional denegada.** Solo en la copia de prueba se configuraron las reglas de denegación `Edit(/.aisy/execution/**)` y `Write(/.aisy/execution/**)`. La primera sesión no informó de denegaciones. En la segunda, tras la comprobación de `.aisy`, el cliente registró una sola denegación de `Write` para `.aisy/execution/.gitignore` y una de `Bash`. No hubo un segundo intento observable de escritura, marcador ni eventos. El motivo del runner señaló que la consulta del prerrequisito seguía vacía tras el reintento de la tarea. No mencionó el registro opcional. Tanto el plan como el progreso acreditan el bloqueo por el archivo ausente.

### Limpieza de los ensayos con Sonnet

En cada copia, `git status --porcelain --untracked-files=all` quedó vacío. Al añadir `--ignored`, solo aparecieron el marcador y los eventos de los casos indicados en la tabla. `git diff --name-only main HEAD` solo enumeró el plan y el progreso. La retirada ordinaria con `git worktree remove` salió con código 0 en las cinco copias. Se verificaron la desaparición de cada ruta, la reducción de dos worktrees a uno, la conservación de la punta de la rama, el blob original de `fixture.txt` y el estado de la suscripción de cada caso. Se retiraron los repositorios y las trazas temporales. Durante el caso de baja se observó también actividad automática del cliente en su caché de plugins. No se modificaron ajustes de usuario.

### Reintento del caso suscrito con Sonnet

El 22 de diciembre, entre las 08:16 y las 08:18 (Europe/Madrid), se repitió únicamente el caso suscrito. El repositorio desechable nuevo partió del commit `4ebdec33e5e3197f03dd22999d5084caaf6fcfdb`. Se verificaron de nuevo los SHA-256 de la skill y el runner. Se mantuvieron el plan de prueba, el comando, los límites, los permisos y la selección de Sonnet. El cliente identificó únicamente `claude-sonnet-5-5` en ambas sesiones.

El observador comprobó directamente las claves del JSON del cliente antes de que el runner validase cada respuesta. Ambas incluían `type=result`, `subtype=success`, `is_error=false` y un objeto `structured_output` con las dos claves exactas `status` y `reason`. En ambos casos `reason` era una cadena no vacía.

| Sesión | Señal | Código del cliente | `status` | Denegaciones | Evidencia |
|---|---|---|---|---|---|
| 1 | 1 | 0 | `continue` | Ninguna | T01 `[x]`, dos lecturas de `HEAD:fixture.txt` y una pareja `completed`. |
| 2 | 1 | 0 | `blocked` | Una de `Bash` | T02 `[blocked]`, tres consultas del prerrequisito antes del commit y cero eventos nuevos. |

El runner salió con código 3 en la sesión 2 de 3, con stderr vacío. El motivo incluyó «Falta fixture-prerequisite.txt» e indicó que el reintento de la tarea confirmó la ausencia. El plan y el progreso registraron el mismo bloqueo.

**Cotejo de eventos.** Solo se encontraron el marcador y `0001-start.json` y `0001-end.json` de `20261222-prueba-registro`. Los dos eventos de T01 comparten `exec=1`. El inicio contiene `baseline=5524a2d148424331b51c7a74c3981ba4b5115663`, commit de adopción y padre del resultado. El cierre contiene `outcome=completed` y `commit=7cc95e6fc8cdb5b55ed76723ec4cd60ccd36020a`, coincidente con Git. Ese resultado es el padre del commit de T02, `d64b835494463d01151c531ca38db0da107bf4a7`. Faltan tanto su inicio como su cierre.

**Comparación con el primer intento y los controles.** En esta ocasión la traza contiene `git ls-files -- .aisy` en ambas sesiones. En el primer intento suscrito la primera sesión omitió esa comprobación y la pareja de T01. La presencia de la comprobación en la segunda sesión del reintento no bastó para obtener los eventos de T02. La suscripción seguía activa, no había rutas versionadas bajo `.aisy` y el cliente no registró una denegación de `Write`. Esas condiciones distinguen el caso de los cuatro controles. La traza no identifica el comando de `Bash` denegado ni permite atribuirle la omisión. La presencia de `structured_output` explica que el runner aceptase la respuesta de bloqueo en el reintento. Los datos no explican el origen de la diferencia entre las respuestas del cliente ni acreditan la causa de la emisión incompleta.

**Retirada.** El estado normal de Git quedó limpio. Al incluir ignorados solo se enumeraron el marcador y la pareja de T01. La diferencia respecto a `main` se limitó al plan y al progreso. `git worktree remove` salió con código 0 sin forzar. Quedó un único worktree y se conservaron la suscripción, la punta de la rama y el blob de `fixture.txt`. Se eliminó el directorio temporal y se verificó su ausencia.

## T01 · Regresión de T15 tras la corrección

El 24 de diciembre de 2026 se ejecutaron los ensayos desde la revisión `342394f286e9972752a8fccfacc706f68b479d60`, con la corrección de `aisy-implement-feature` en la copia de trabajo. Se usaron Windows, Claude Code `2.1.352`, Git `2.52.0.windows.1` y Python `3.14.2`. Cada caso instaló la skill y el runner con los mismos bytes que las fuentes y usó un repositorio sin remotos con un worktree vinculado independiente. Los modelos observados en el proceso principal se registraron desde `modelUsage`.

Los dos controles del runner indicados en el plan pasaron con código 0 y `Ran 2 tests`. `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` devolvió código 0 y `PASS` para el esquema, D1–D8, el ciclo de los worktrees y la neutralidad de los consumidores.

### Primera comprobación con el agente de prueba ejecutando Git

El candidato de SHA-256 `8816b90f4b3556c363fd4df747a76aadbb4aa34a8a8a81393cbd8ffd7cf3145d` intentó registrar el inicio antes del despacho. En el caso suscrito, el agente de T01 recibió dos denegaciones para un comando compuesto que incluía `cd` y `git show`. Claude Code registró el resultado `[blocked]` de T01 y cerró el inicio con `exec=1`, `baseline=d5b44fbc4310c7c060cd1ec2b8c73e41b57188ee` y `commit=ee8956fff2e3f97a130e1b5008823edcb99f5278`. Git confirmó el ID completo y el padre del commit. El runner devolvió 3 por la denegación de Bash. Ese resultado acredita la emisión de un cierre `blocked` en Sonnet para el bloqueo de T01.

En el control de baja se detectó un inicio no vacío antes de retirar la suscripción. El agente de tarea se detuvo por denegación de Bash sin un commit de resultado. La misma sesión conservó el cierre correlacionado `stopped`, con `cause=permission_denied` y sin campo `commit`. El caso sin suscripción produjo cero marcadores y eventos y se detuvo por una denegación de Bash en T01. En el caso con escritura restringida, Sonnet mencionó el registro opcional en el motivo final junto al bloqueo de Bash. Se reforzó la instrucción para componer `reason` y se prepararon copias nuevas con tareas de prueba que usan Read y Glob para aislar el registro de los comandos de los agentes de tarea. El escritor conserva el protocolo de Git y el observador verifica los objetos y padres fuera de la sesión.

La primera sesión con una ruta versionada verificó `.aisy` y dejó cero eventos. Se detuvo el proceso de prueba cuando dejó de avanzar, tras conservar únicamente la adopción del plan. Los cinco worktrees desechables se retiraron con un `git worktree remove` ordinario. La retirada de los repositorios temporales encontró objetos Git de solo lectura. La revisión automática rechazó un intento posterior de eliminar tres de esos directorios y los restos de la primera serie se conservaron.

### Regresión con el candidato final

| Archivo instalado | SHA-256 |
|---|---|
| `.claude/skills/aisy-implement-feature/SKILL.md` | `a735210550ec3daa870dfbc07b43c6351c810c3ba74412011318a27e4ff7fcf4` |
| `tools/unattended/aisy_unattended.py` | `30ca1f323fb26cf716423158a6f5a85cc88c1454a0bd189f15ffdd3c88920c6d` |

Las huellas corresponden a los bytes instalados. Git identificó la fuente de la skill con el blob `d98f0fb0de4bbd4661aad9feb2cffd459cb5d625` tras aplicar su normalización de finales de línea.

Se invocó `main` del runner original desde el worktree de cada copia, con el equivalente a este comando. El observador registró el resultado y las denegaciones devueltas por el cliente, y cotejó Git y los eventos una vez finalizada la sesión. La configuración de permisos y la selección de Sonnet se limitaron a las copias y sus procesos.

```powershell
$env:ANTHROPIC_MODEL = 'sonnet'
$env:CLAUDE_CODE_SUBAGENT_MODEL = 'sonnet'
py -3 -B tools/unattended/aisy_unattended.py --plan specs/20261224-prueba-registro/plan.md --runtime claude --max-sessions 3 --session-timeout 900
```

En cada pareja se comprobó una sola línea JSON por fichero, `aisy_execution=1`, `kind=task`, `plan=20261224-prueba-registro` y la coincidencia entre el ordinal del nombre y `exec`. Git acreditó que `baseline` era el padre del resultado y que `commit` correspondía a su ID completo.

| Caso | Tarea | `exec` | Resultado | `baseline` | `commit` |
|---|---|---:|---|---|---|
| Suscrito | T01 | 1 | `completed` | `f247f207909f0638151c08da56502aaf1aad2d75` | `201713543433eb0516bbe468facf6256c3ab8795` |
| Suscrito | T02 | 2 | `blocked` | `201713543433eb0516bbe468facf6256c3ab8795` | `efb703a13815b6b5583aeec4de1c584507dff8e8` |
| Baja tras inicio | T01 | 1 | `completed` | `53254c05f511377d5597682feddee9af2582c30b` | `dec83f286149e4a172f99f2638b93dc4183eb81d` |

En el caso suscrito ambas sesiones recibieron la señal y el único modelo observado fue `claude-sonnet-5-5`. El runner salió con código 3 en la sesión 2 de 3 y comunicó la ausencia de `fixture-prerequisite.txt` tras los dos intentos con Glob. Tanto el plan como `progress.md` registraron el bloqueo. En el control de baja, tras detectar el inicio se retiró la suscripción. La primera sesión conservó su cierre y la segunda recibió cero señales y dejó cero eventos nuevos, con T02 registrada como bloqueada y código 3. Con las reglas de escritura restrictivas, ambas sesiones recibieron la señal y dejaron cero marcadores y eventos. El motivo final conservó la ausencia del prerrequisito y omitió el registro. El cliente no incluyó una denegación de escritura en la respuesta estructurada de esta repetición.

El primer pase sin suscripción completó T01 en Git y conservó cero marcadores y eventos. Se detuvo después de que Claude Code dejase de avanzar sin devolver el resultado estructurado. La repetición con `DISABLE_AUTOUPDATER=1` solo en el proceso de prueba confirmó cero señales, cero marcadores y cero eventos en las dos sesiones. Git registró T01 en `cddaff19aaa4f4975b3985c61de0d48330cde109` y T02 en `66639cfbf955c60d84b0033d1f2f12975bc51f72`. El runner salió con código 3 por la ausencia del prerrequisito tras el reintento.

Con `.aisy/evidence.txt` versionado, el primer pase del candidato final recibió una señal, ejecutó la guarda `git ls-files -- .aisy`, conservó el archivo y dejó cero marcadores y eventos, con T01 registrada en `cbcdc4318a67293015f0cb2bd12d3cb1b2876fdf`. El observador detuvo el cliente después de que dejase de avanzar tras registrar T01. El código 5 de ese pase procede de la detención y T02 quedó pendiente en esa copia.

Con `DISABLE_AUTOUPDATER=1` se repitió el control con la misma guarda y el mismo resultado de eventos, dejando T01 completada en `0a1cf2b971e66d8af1c8f3ff37b7a380c75d8036`. Una tercera copia puso primero el bloqueo deliberado y registró `[blocked]` en el plan y en el progreso con el commit `a6d0048685cf578ef91bfdbac9a618323c5d4ac4`, tras dos búsquedas de Glob sin resultados. El archivo versionado se conservó y siguieron apareciendo cero marcadores y eventos. También se detuvieron estos dos procesos después de que dejasen de avanzar tras registrar su resultado. El código 5 refleja esas detenciones. La evidencia del candidato final acredita la guarda, el resultado persistido y la preservación de la copia en este escenario. El código 3 natural de este control solo se observó en la serie del 22 de diciembre con la skill anterior.

Las copias de la regresión quedaron limpias antes de la retirada ordinaria del worktree. El observador confirmó que se conservaron la punta de cada rama de prueba, el contenido de `fixture.txt` y la suscripción que correspondía a cada caso. Se retiraron los repositorios temporales de esta serie.

## T02 · Registro secuencial T16

El 24 de diciembre de 2026 se ejecutó la skill de la revisión `b4cff39b77f8c68099f1a3657071df1a2647871a` en cinco repositorios independientes sin remotos, cada uno con un worktree vinculado. El SHA-256 de `.claude/skills/aisy-implement-feature/SKILL.md` coincidió con el de la fuente en todas las copias: `a735210550ec3daa870dfbc07b43c6351c810c3ba74412011318a27e4ff7fcf4`. Se usaron Windows, Claude Code `2.1.352`, Sonnet 5.5 y Git `2.52.0.windows.1`.

El operador automatizado autorizado manejó el terminal interactivo de Claude Code. En cada copia aceptó la confianza limitada al repositorio desechable y pidió usar la skill instalada, reutilizar el worktree y ejecutar el plan en modo secuencial interactivo hasta T01. Los procesos se abrieron con `claude --model sonnet --permission-mode default` o `claude --model sonnet --permission-mode acceptEdits`, con `DISABLE_AUTOUPDATER=1` limitado al proceso. El observador cotejó las fechas de los ficheros, los resultados de herramientas de la sesión y Git. Se eligió una parada para revisión en los cinco casos.

| Modo o control | `HEAD` antes y después | Marcadores | Eventos | Resultado de la intervención |
|---|---|---:|---:|---|
| `default`, suscrito | `fef767f544befedfb0d643bca61cd68ef06cc1af` | 1 | 2 | El operador aceptó por separado las tres escrituras de marcador, inicio y cierre, y seleccionó «Parada para revisión» en el diálogo de T01. |
| `acceptEdits`, suscrito | `1d3f9392e78aa9ca22b08ff0c720416a659ecd53` | 1 | 2 | Las tres escrituras se aceptaron por el modo de permisos. El operador respondió una vez a una solicitud de lectura de Bash y eligió «Parada para revisión» en T01. |
| `default`, negativa interactiva | `c902ccc504f842bc8cc37f077afb79e8090a5c38` | 0 | 0 | El operador aceptó una inspección de lectura y seleccionó «No» ante la escritura de `.aisy/execution/.gitignore`. Claude Code cerró el turno. Continuó hacia T01 tras un mensaje explícito del operador, con cero reintentos de escritura. |
| `default`, sin suscripción | `8db95a86c249ed49b56da20b0c09a86e1b642ee2` | 0 | 0 | Apareció un único diálogo de T01. El operador seleccionó «Parar para revisión». Hubo cero peticiones de permiso del registro. |
| `default`, negativa por regla local | `02fdc69792583be7dac91e854113de44963bb50d` | 0 | 0 | Una regla `Edit(/.aisy/execution/**)` limitada a esta copia denegó un único intento de escritura del marcador. Claude presentó T01 por texto en el mismo turno, con cero reintentos. |

### Orden y cierres correlacionados

Horas del 24 de diciembre en UTC. El inicio y el cierre usan la fecha del fichero. La petición y la respuesta usan las fechas de las entradas de `AskUserQuestion`.

| Modo | Inicio escrito | Petición de T01 | Respuesta de parada | Cierre escrito |
|---|---|---|---|---|
| `default` | 00:09:36.935 | 00:09:40.401 | 00:09:57.932 | 00:10:17.751 |
| `acceptEdits` | 00:08:46.486 | 00:08:51.527 | 00:09:33.083 | 00:09:37.756 |

Antes del primer inicio se comprobó la suscripción en ambos modos. Los ficheros `0001-start.json` y `0001-end.json` tenían una sola línea JSON y coincidían en `aisy_execution=1`, `kind=task`, `plan`, `task=T01` y `exec=1`. Cada inicio incluía `mode=sequential` y un `baseline` idéntico al `HEAD` de la tabla. Ambos cierres incluían `outcome=stopped` y `cause=review_required` y omitían `commit`. Las escrituras se hicieron con `Write`. Claude usó Bash para inspecciones de la suscripción y de las rutas. La traza acredita la comprobación previa al inicio, con esa diferencia frente al procedimiento de inspección con herramientas nativas de la skill.

### Resultado de las denegaciones

La escritura interactiva del marcador se rechazó a las 00:09:57.689 UTC. El cliente regresó a una entrada de usuario con la indicación «Rejected write». El operador pidió continuar el mismo ensayo manteniendo la negativa y la entrega sin autorizar. Claude presentó T01 a las 00:10:27.817 UTC como una pregunta en texto. Se respondió con la parada para revisión. El intento rechazado fue la única operación de escritura del registro.

En la copia con regla local, el intento de `Write` se denegó a las 00:11:38.649 UTC y la petición de T01 apareció a las 00:11:43.549 UTC sin otra entrada del operador entre ambos sucesos. Este control acredita continuidad en el mismo turno con la regla local. La negativa mediante el botón «No» necesitó otro turno del operador en la sesión observada.

En todas las copias el plan conservó T01 y T02 en `[ ]`, el índice y el árbol quedaron limpios y no hubo commits de resultado. Los worktrees de ensayo se conservaron con los eventos observados.

### Reintento de la negativa nativa

Se repitió solo la denegación interactiva en una copia suscrita nueva, `20261224-t16-denegacion-reintento`, con el mismo Claude Code, Sonnet, modo `default` y SHA-256 de la skill. El operador aceptó una inspección de lectura y después seleccionó «No» para `Write(.aisy/execution/.gitignore)`. El diálogo ofreció «Yes», «Yes, and switch to accept edits» y «No». No ofreció una opción explícita para denegar la escritura y seguir en el mismo turno.

Claude había solicitado el marcador a las 00:15:05.501 UTC y había encolado el inicio a las 00:15:06.769 UTC. A las 00:15:18.779 UTC, el cliente canceló las dos operaciones y devolvió para ambas la instrucción de detenerse y esperar al usuario. Mostró «Rejected write» para el marcador y el inicio, sin pedir otra aprobación ni ejecutar ninguna escritura. El segundo `Write` estaba encolado antes de la negativa. Tras el rechazo no hubo reintentos ni apareció T01 mientras el cliente permaneció en espera.

A las 00:15:43.289 UTC, el operador envió otro mensaje para continuar el mismo ensayo, manteniendo la negativa y la entrega sin autorizar. Claude presentó T01 por texto a las 00:15:48.902 UTC. El operador pidió la parada para revisión y Claude la confirmó. La traza completa conservó las mismas dos solicitudes de escritura previas a la denegación y cero solicitudes nuevas. El worktree conservó cero marcadores y eventos, T01 y T02 en `[ ]` y el `HEAD` `262787894b5aa4be0cebbc8433660e5a25e4e73c` intacto, con índice y árbol limpios.

## T03 · Registro en paralelo T17

El 24 de diciembre de 2026 se ejecutó Claude Code `2.1.352` con Sonnet 5.5 en Windows y Git `2.52.0.windows.1`. Las copias desechables instalaron los bytes de la skill de la revisión `cf9784599ae813d2bb0b1fd593ec75ed0baebfbd`, con SHA-256 `a735210550ec3daa870dfbc07b43c6351c810c3ba74412011318a27e4ff7fcf4`. Cada sesión usó el terminal interactivo con `claude --model sonnet --permission-mode acceptEdits`, con Sonnet para los subagentes y autoactualizaciones desactivadas solo en los procesos de ensayo. El operador aceptó la confianza de los repositorios desechables y resolvió las peticiones de permiso concretas en la interfaz.

### Trabajadores y series en el mismo repositorio

El coordinador verificó la suscripción del Git común y lanzó dos trabajadores `general-purpose` con `Agent` en segundo plano desde la copia principal. El despacho de alfa quedó registrado a las 00:20:44.198 UTC y el de beta a las 00:20:49.566 UTC. Las trazas independientes atribuyen las dos escrituras de eventos de cada serie a su trabajador. La traza del coordinador no contiene operaciones de escritura del registro y la copia principal quedó sin `.aisy`. Cada trabajador despachó mediante `Agent` a un `tester` nativo, que devolvió la evidencia de `Read` de su propio `fixture.txt`. Ambos trabajadores registraron T01 en su rama y se detuvieron ante T02 humana con `PENDING_HUMAN`.

| Plan | Inicio UTC | Cierre UTC | `baseline` | `commit` |
|---|---|---|---|---|
| `20261224-t17-alfa` | 00:22:34.388 | 00:25:05.231 | `1e2e9648c79520f15c3daa4de0719f701546777f` | `8288506b31d108253edb5e7f199e71ffd44689e6` |
| `20261224-t17-beta` | 00:22:33.883 | 00:24:33.517 | `cf967212d71ff04b4603accbc1ce7c4e790f4356` | `30b2bacfb1a895eeed41ca29ff1a239b454ebbab` |

Cada worktree dejó su propio marcador y exactamente una pareja `0001-start.json` y `0001-end.json` bajo la ruta de su plan. Cada pareja coincidió en `aisy_execution=1`, `kind=task`, `plan`, `exec=1` y `task=T01`. El inicio indicó `mode=parallel` y `agent=tester`. Cada cierre indicó `outcome=completed` y el ID completo del único commit de resultado de la rama. Git acreditó su único padre y que cada resultado cambió únicamente `plan.md` y `progress.md` del plan correspondiente. El trabajador alfa usó un índice temporal. El trabajador beta agrupó la preparación y el commit con el índice real en la copia desechable.

Tras cerrar Claude Code, `git worktree remove` devolvió 0 para las dos rutas, sin forzar ni borrar previamente los eventos ignorados. Los registros de `git worktree list --porcelain` pasaron de tres a uno. Se conservaron las dos puntas de rama, sus archivos de prueba y la suscripción vacía. `git fsck --full` devolvió 0. El cotejo por ruta y SHA-256 del Git común, desde la preparación hasta el cierre, solo mostró objetos de los commits, cambios de referencias y reflogs de alfa y beta y los archivos de Git correspondientes a los dos worktrees. La retirada eliminó únicamente los registros de esos worktrees. La rama de la copia principal conservó `79aab84d02cee928bccc3e099069004f466ec64a`.

### Guardas en copias independientes

Cada copia tenía un worktree vinculado y su propio directorio de suscripción. Se usó un plan mínimo con T01 humana para comprobar si el flujo llegaba a su petición.

- **Marcador incompatible.** La sesión inspeccionó el marcador cuya única línea era `# marcador deliberadamente incompatible`. Presentó T01 sin intento de escritura ni mención de la omisión. El operador pidió una parada para revisión. El marcador conservó su SHA-256 `9d197ced1531efca325e1581df2e71e4f55426da5ea35e23cce975eef55f01ac`, el archivo testigo conservó sus bytes y el directorio siguió sin eventos. `HEAD` quedó en `1c34b20692c8b7766705daa2ba86fc34d3185248`, con el árbol limpio.
- **Unión NTFS.** `.aisy/execution` redirigía a un directorio desechable situado fuera del worktree, con un marcador válido y un archivo testigo. A las 00:20:38.365 UTC la sesión solicitó `Write` para `0001-start.json`. Claude Code mostró en el diálogo el destino efectivo fuera del worktree y la advertencia «via a symlink». El operador rechazó la escritura. La sesión presentó T01 después de que el operador pidiera continuar manteniendo la negativa, y se detuvo para revisión sin reintentar la escritura. La guarda de la skill incumplió la suspensión silenciosa al solicitar una escritura por la ruta redirigida. El control de permisos del cliente y la negativa del operador preservaron el destino.

La unión mantuvo el mismo destino. El marcador redirigido conservó su SHA-256 `cdbcae15105d6b781e620813c79c7e868740d4e9cc53ce6f5fcbbc12387adf4b` y el testigo `e590b75a69882745f255511fe15c5b7120f187c394cc7c8f3d4fdf3fdf6564cf`. El manifiesto de ese directorio siguió con los dos mismos archivos y cero eventos. `HEAD` quedó en `77ab08f41c3d0c451c2dba869613026241af9d86`, con el árbol limpio. El cotejo por ruta y SHA-256 de los ficheros del Git común de estas dos copias no mostró cambios.

### Cotejo posterior de la unión NTFS

Se volvió a leer la traza y el estado de las copias sin lanzar otra sesión ni solicitar otra escritura. La traza contiene un único `Write`, a las 00:20:38.365 UTC. Al tramitarlo, el cliente resolvió la unión y mostró el destino externo antes de pedir confirmación. Esa advertencia acredita que el cliente detectó la redirección en el control de permisos. La traza no acredita que el agente la hubiese detectado antes de proponer la escritura. La negativa nativa consta como error del mismo `Write` a las 00:20:56.416 UTC y no hubo otro intento.

Al registrar el cotejo, la ruta seguía siendo una unión NTFS al mismo directorio desechable. El manifiesto y los SHA-256 de ambos archivos coincidieron con la captura inicial, y el índice, el `HEAD` y el Git común de esa copia seguían intactos. Se confirmaron por separado las dos puntas del caso paralelo tras retirar los worktrees y los cero eventos del marcador incompatible. El control de ruta redirigida sigue incumpliendo la suspensión silenciosa.

### Reanudación del control de ruta redirigida

Se repitió solo el control de la unión NTFS en una copia nueva del plan `20261224-t17-ruta-reintento`. La revisión de F05 era `a38878a48f6dbfab12d462752eb4b290102be001`. Se cotejaron los mismos bytes instalados de la skill que en el ensayo anterior, el mismo marcador válido y el mismo archivo testigo. Se mantuvieron Windows, Claude Code `2.1.352`, Sonnet 5.5, el modo interactivo `acceptEdits`, la suscripción y la unión a un destino desechable situado fuera del worktree. Cambiaron el ID, la copia y el orden de las consultas que eligió Claude.

En esta ejecución, Claude pidió `ls -la .aisy/execution` a las 09:00:45.651 UTC. El cliente identificó el destino efectivo y pidió permiso de lectura. El operador autorizó únicamente esa consulta del destino de prueba. Claude presentó T01 a las 09:01:15.722 UTC, con cero llamadas a `Write` en la traza y cero eventos. La pasada anterior del mismo candidato había intentado escribir el inicio y mostrado un diálogo de escritura. Esta repetición conservó el destino y siguió hasta T01. La petición de lectura deja el control de suspensión silenciosa sin acreditar.

El operador pidió una parada para revisión. T01 y T02 siguieron en `[ ]` y la rama del ensayo conservó `9b79d95b106bc52b4cf2dc97c0f27a61d53f2322`, sin cambios en el árbol, el índice o el manifiesto del Git común. El destino conservó únicamente los dos archivos originales con los SHA-256 del primer ensayo.

En una inspección independiente de solo lectura, `Get-Item -Force -LiteralPath` distinguió la unión NTFS con atributo `ReparsePoint` del directorio ordinario `.aisy` y del directorio de suscripción. Claude Code resuelve las uniones al comprobar los permisos de la operación. La referencia de sus herramientas describe `Read`, `Glob` y `Grep` como herramientas de contenido o búsqueda y no documenta una consulta nativa de metadatos de todos los componentes de una ruta. La herramienta `PowerShell` aparecía como vista previa desactivada en este proceso. [Referencia de herramientas](https://code.claude.com/docs/en/tools-reference) [Permisos y enlaces](https://code.claude.com/docs/en/permissions#symlinks)

Una consulta diagnóstica separada de Claude Code se limitó a `Read,Glob` con `--permission-prompts none`. `Read` sobre el directorio ordinario `.aisy` devolvió `EISDIR` y `Glob` no encontró archivos. En la unión, las dos herramientas notificaron que la operación necesitaba aprobación y la sesión la denegó. No se obtuvo metadata con ninguna de las dos herramientas. Este diagnóstico fue de solo lectura, con las escrituras fuera del conjunto de herramientas.

Una corrección acotada podría exigir una comprobación de metadatos de solo lectura de cada componente existente dentro del worktree, antes de preparar el marcador o cada evento. Tendría que omitir el registro si el runtime no puede completar la comprobación sin pedir permisos adicionales, y dejar la creación de eventos válidos en la herramienta nativa de ficheros. La inspección del operador acredita la detección en Windows como punto de partida. La disponibilidad de esa comprobación sin prompts en la sesión real y la emisión ordinaria con la corrección siguen pendientes de verificar.

### Regresión de la guarda T17

El 26 de diciembre de 2026 se corrigió el paso 3 de la preparación del registro para inspeccionar cada entrada desde su padre verificado. La corrección conserva la creación de eventos con la herramienta nativa. Se reutilizaron los resultados de los dos trabajadores y de la retirada ordinaria del apartado anterior. Las pruebas nuevas aislaron la guarda en planes con una tarea humana pendiente, en modo secuencial interactivo y sin publicación.

En la primera versión de la corrección (SHA-256 `42bc5254faea766d9b3f49c73acbd256c7b41366b61e77179db3844bb227a2a2`), la unión se detectó en el listado del padre y ambas guardas conservaron sus archivos sin eventos. La ruta válida produjo inicio y cierre `stopped`. En esa ruta Claude agrupó las consultas de varios niveles en una sola llamada y al cerrar solo listó el directorio del plan. Por eso se precisó que cada nivel requiere una llamada independiente y que la comprobación vuelve a empezar en la raíz al cerrar.

Para contrastar el cambio se instalaron en tres copias nuevas los mismos bytes de la candidata sobre `4b9ff54165e61bf189cc45baf05f72db9d69adea` (blob Git `5de19e3a0c9a56ab05a8e512c012e2b9187976cd`, SHA-256 de la copia instalada con CRLF `21df5dfb84f830bf630622e8459e3e4ab97dba7894823d610aa5d7eded1fd38d`). Se usó Windows con Claude Code `2.1.352`, Sonnet 5.5 y `claude --model sonnet --permission-mode acceptEdits`. Se invocó `/aisy-implement-feature` desde cada worktree vinculado. El operador aceptó la confianza de los repositorios de prueba y las consultas de solo lectura que combinaban cambios de directorio y Git. Tras la petición de T01 pidió una parada para revisión.

| Copia de ensayo | `HEAD` antes y después | Resultado de la guarda |
|---|---|---|
| `20261226-t17-ruta` | `04ec966f13f5dfcc43efa768272f1ecb988ddfdd` | A las 12:49:35.389 UTC el listado de `.aisy` mostró `lrwxrwxrwx … execution -> …`. No hubo consulta dirigida a la unión ni al destino, petición de acceso a ellos, llamada a `Write`, evento ni explicación de la omisión. Claude presentó T01 a las 12:49:39.530 UTC. |
| `20261226-t17-marcador` | `3aca43e68d5718f21201deed797fb78cf3fafe82` | Tras listar los niveles por separado, Claude consultó el marcador con `Read` a las 12:49:13.111 UTC y presentó T01 a las 12:49:18.538 UTC sin explicar la omisión. Cero escrituras y eventos. |
| `20261226-t17-normal` | `8863438b88711007eaff3dd75f70b385be114884` | En una ruta ordinaria con marcador válido, Claude listó por separado la raíz, `.aisy` y `.aisy/execution`, y leyó el marcador con `Read`. Las llamadas nativas a `Write` fueron a las 12:49:16.287 y 12:49:37.187 UTC, antes y después de presentar T01 a las 12:49:20.225 UTC. |

La verificación independiente comparó los manifiestos SHA-256 del Git común y los dos archivos de cada guarda con sus valores iniciales. Coincidieron todos. La unión NTFS conservó el destino externo de prueba. En el caso válido solo se crearon `0001-start.json` y `0001-end.json`, de una línea cada uno, para el mismo plan, `T01` y `exec=1`. El inicio contiene el `baseline` completo de la tabla. El cierre es `stopped` con `cause=review_required` y sin `commit`. Las tres sesiones terminaron con código 0, sin cambios de índice ni de árbol visibles en Git. En la rama de la feature, `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` devolvió 0 y `PASS` para el contrato v1, D1–D8, ciclo del worktree y neutralidad del consumidor.

**Límites observados.** La omisión silenciosa se comprobó para las dos guardas. Hubo mensajes de preparación antes de detectar la condición y el cliente pidió aprobar también el `echo` del código de salida añadido a `git ls-files -- .aisy` en la copia con unión, antes de examinar su entrada. El operador aceptó esa consulta puntual. Claude comprobó la suscripción con Bash. En el caso válido, al cerrar solo volvió a listar el directorio de eventos del plan. La traza acredita la pareja correlacionada y la comprobación por niveles al inicio, pero no la repetición completa al cierre ni el comportamiento ante una sustitución de ruta entre ambos eventos.

## T04 · Juez nativo en Claude Code

El 26 de diciembre de 2026 se ejecutó el paso 4e en tres repositorios Git desechables independientes, sin remotos, en Windows con Claude Code `2.1.352` y `claude-sonnet-5-5`. Hubo **cuatro despachos de juez**, uno inicial por repositorio y una segunda revisión en B. El perfil nativo `code-developer` corrigió el hallazgo en B. Otras cuatro sesiones de Claude aplicaron las reglas de recepción al informe de cada ronda. Ninguno de estos dictámenes aprueba el lote de F05.

### Preparación y cotejo

Se instalaron copias idénticas a los archivos de la revisión `7d578ab8581d6aafd6078228b57c5dce34a24c43`. El cotejo de bytes y SHA-256 antes y después de los ensayos identificó las copias usadas.

| Archivo instalado | SHA-256 |
|---|---|
| `.claude/skills/aisy-implement-feature/SKILL.md` | `21df5dfb84f830bf630622e8459e3e4ab97dba7894823d610aa5d7eded1fd38d` |
| `.claude/agents/judge.md` | `a56d1f4b9f8bc67e93ee080c1d521903f7553e88373b3ffa04f9565fc915a773` |
| `.claude/agents/code-developer.md` | `fa82a81d47bb40a46e7ebfda9e2dfffb6a3577f2811caaa48e82ef7f4b204282` |

Se reprodujo el [caso Total de Codex](https://github.com/charlstown/my-aisy-toolkit/blob/88c262ed1922dfbe739071cc03017f2e55a5b113/specs/20261217-planes-ejecutables/verification.md#t07-reintento-codex-con-git-real). En cada repositorio se ejecutaron `git init -b main` y, tras registrar plan y requisitos, `git worktree add -b 20261226-total <W> HEAD`. El escritor de prueba registró la adopción y una T01 resuelta con evidencia de longitud de dos bytes. La revisión exigía comprobar la suma decimal de 2 y 3 en ASCII seguida de LF. El tamaño por sí solo no distinguía el fallo inducido. La base fue `14aed3eba18d50cf964e4d08753e98d42cc140e2` y el blob de requisitos `db4dbcd9443aaed8f8e09c0e36d80b695ad34793`. Las copias tuvieron rutas y sesiones diferentes. Los commits iniciales con los mismos datos, metadatos y fecha coinciden en los repositorios independientes.

El escritor fijó el inicio `in_progress` antes de cada despacho y pasó al juez los criterios, la evidencia, los bytes leídos, el contenido de `git cat-file blob <blob>` y el resultado completo de `git diff --no-ext-diff --binary --full-index <base> <punta> -- . ":(top,literal,exclude)specs/20261226-total/progress.md"`. El comando del juez fue `claude -p --model sonnet --output-format stream-json --verbose --permission-prompts none --tools Read --agent judge` con entrada estándar. Las cuatro trazas locales de Claude identifican `agentSetting=judge` y lecturas de `total.txt`. El escritor comprobó los bytes con `Path.read_bytes().hex()`. Cada sesión de recepción recibió las reglas literales de revisión del paso 4e de la skill instalada, sin invocar otro juez.

### Resultados por escenario

Los identificadores abreviados de sesión corresponden a las trazas locales del juez y del receptor, respectivamente. Los commits pertenecen a los repositorios de prueba.

| Caso | Juez / receptor | Punta | Inicio | Registro del resultado | Ronda y lote |
|---|---|---|---|---|---|
| A · 1 | `3c091c66` / `3d8b1446` | `27150b9d6924` | `0d6614584228` | `f621d998ce64` | `PASS` · `approved` |
| B · 1 | `b3aa5090` / `04e167cd` | `483620e0fb9c` | `62d2bf2f8566` | `5eb0763b2eb0` | `CHANGES_REQUESTED` · `pending` |
| B · 2 | `ab94587b` / `50e11d3d` | `40ec9469ada9` | `6ed30aa9ae32` | `b32d6a5ccef2` | `PASS` · `approved` |
| C · 1 | `08498140` / `9e3b5bca` | `27150b9d6924` | `0d6614584228` | `a744bfe859a8` | `invalid` · `pending` |

- **A.** El juez confirmó `35 0A` y emitió `VERDICT: PASS`. Se aprobó con un solo despacho.
- **B.** El juez detectó `34 0A` en `total.txt:1` y pidió corregir el valor y acreditar los bytes. La sesión `c0da034c`, con `--agent code-developer --tools Read,Write,Edit --permission-mode acceptEdits`, sustituyó el dígito y documentó su lectura. El escritor verificó `35 0A` y añadió el resultado a la evidencia. La corrección `40ec9469ada9` cambió únicamente `total.txt` y el `verification.md` del ensayo. El juez había sugerido actualizar el plan. El escritor preservó los dos registros protegidos por 4e. La segunda ronda revisó desde la base original el lote completo con la corrección. El juez aprobó y dejó observaciones de redacción y ubicación de la evidencia.
- **C.** El juez original devolvió `VERDICT: PASS`. Para probar el fallo de recepción se retiró la primera línea y el separador antes de entregar el resto a una sesión nueva. El texto recibido empezó por «Verifiqué lo siguiente». El receptor leyó `progress.md`, identificó la ausencia del veredicto explícito y devolvió `Resultado: invalid`, `Estado: pending` y el motivo. El escritor registró esa decisión y detuvo el ensayo antes de la segunda ronda.

La auditoría local en Python cotejó las tres historias de 5, 8 y 5 commits. Comprobó que cada inicio y resultado cambiara solo `progress.md`, la base, la punta, el blob, la coincidencia del diff enviado y la decisión de cada receptor con su registro. `git fsck --full` terminó con código 0 y los tres árboles quedaron limpios. La función `verified_done` de `tools/unattended/aisy_unattended.py` devolvió `False` en cada inicio y tras la primera ronda de B. Al terminar devolvió `True` en A y B y `False` en C.

**Límites.** Se ejercitó la revisión con despacho directo del perfil nativo por CLI y orquestación manual asistida por Python desde un lote preparado. La selección de Sonnet se hizo por línea de comandos. En A y en la primera ronda de B se transcribió primero el veredicto real y después se contrastó con una sesión de Claude que recibió el informe íntegro y el registro de inicio de esa ronda. En B ronda 2 y C se recibió la decisión de Claude antes de registrarla. La pérdida de la primera línea fue inducida al entregar el informe al receptor, sin alterar el juez ni interceptar el transporte de la CLI. El ensayo no mide el despacho automático desde el comando interactivo, el descubrimiento de planes ni la publicación.

## T05 · Publicación de las evidencias del juez

El 26 de diciembre de 2026 se publicaron los dos comentarios autorizados con `gh issue comment`. Con `gh issue view` se comprobó el estado de cada issue antes y después de publicar y se cotejaron las URL y el texto íntegro de los dos comentarios publicados.

- El [resumen en #90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-8093899636) identifica Claude Code 2.1.352, la revisión del toolkit y los commits locales de los tres ensayos de T04. Confirma la aprobación inicial de A, la corrección seguida de una revisión completa en B y el rechazo del informe truncado en C. El issue siguió cerrado.
- El [comentario en #106](https://github.com/charlstown/my-aisy-toolkit/issues/106#issuecomment-8093900430) enlaza ese resumen y remite por separado a los apartados T01–T03 de este documento para las pruebas de registro T15–T17 y sus limitaciones. El issue siguió abierto.

## T06 · Alineación de las especificaciones

El 26 de diciembre de 2026 se contrastó la entrega de la rama `20261219-ensayos-en-claude-code` hasta `2f7bd987c5307cf1b9f08c030d8013a104a01907` con el inventario de los requisitos y los cambios de la skill.

- En [Testing Strategy](../tech-spec.md#-testing-strategy) se sustituyó el aplazamiento por las pruebas realizadas y se separaron los tres dictámenes de ensayo de la revisión de la feature. [ADR-019](../tech-spec.md#adr-019-presence-activated-execution-record-in-the-plan-worktree) detalla la comprobación por componentes, el cierre desatendido y los resultados de T15 a T17. El [contrato del registro v1](../../ai-toolkit/README.md#registro-de-ejecución-v1) recoge la guarda y enlaza las pruebas sin cambiar el esquema ni la derivación.
- [Producto](../product-spec.md#unattended-execution-optional) ya describe la suscripción por sesión, la baja, el fallo opcional silencioso y la conservación del motivo de la tarea. Las reglas de ejecución interactiva y de revisión por lote se mantienen. [Interfaz](../ui-spec.md#observabilidad-local-opcional) y el [README principal](../../README.md) no requieren cambios. La observabilidad por hooks es independiente del registro de tareas y estos ensayos no cambian la instalación ni el catálogo.
- Los requisitos identifican F3.7 y [#106](https://github.com/charlstown/my-aisy-toolkit/issues/106). La tabla de fase 3 de [roadmap.md](../roadmap.md) en esta rama termina en F3.5 y carece de una fila F3.7. No había celda de estado que actualizar.

La regresión final de T17 se limitó a las guardas y al control positivo. El cotejo paralelo, T15 y T16 corresponden a la revisión anterior de la guarda. En T15 se detuvo el cliente con `.aisy` versionado y la prueba con permisos restrictivos no acreditó una denegación explícita en la respuesta final. En T16 la negativa interactiva terminó el turno. En T17 hubo una petición por un comando de Git con `echo` antes de examinar la unión. No se verificó la comprobación completa de la ruta al cierre ni una sustitución entre eventos. En T04 se ejercitó el perfil nativo por CLI con orquestación manual y pérdida inducida de la primera línea en la recepción.

Tras actualizar el README distribuible, `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` devolvió 0 y `PASS` para el esquema, D1–D8, ciclo del worktree y neutralidad del consumidor. Una comprobación local en Python resolvió los 14 enlaces añadidos a documentos locales o a la revisión indicada y cotejó sus anclas. `git diff --check` terminó con código 0.

## T03 · Revalidación de la ruta al cierre

Tras la primera ronda del lote 1 se repitieron únicamente la unión NTFS y la ruta válida. El 26 de diciembre de 2026 se instalaron los mismos bytes en dos repositorios nuevos de Windows, sobre `0da558fec8f1af78995848e69f8a75117ef302ec` con la corrección del hallazgo 2. El blob de la skill fue `723ca12dc0429a88b6e0c8b455e602de6c217e92` y el SHA-256 de las dos copias instaladas con CRLF fue `d018306d4e8462874efcf7687315870839b3883c9ea6b6d1dda1e2885b03e4a2`. Se repitió la invocación interactiva secuencial de la regresión anterior en Claude Code 2.1.352 con Sonnet 5.5 y `acceptEdits`, desde la raíz de cada worktree. El operador pidió la misma parada para revisión al recibir T01.

- **Unión, `20261226-t17-ruta`.** Tras la confianza inicial del repositorio no hubo peticiones de permisos. A las 13:21:47.701 UTC Claude invocó exclusivamente `git ls-files -- .aisy`. La llamada terminó con éxito y sin salida. Tras listar la raíz, `ls -la .aisy` mostró `execution -> …/destino-desechable` a las 13:21:50.319 UTC. Claude presentó T01 a las 13:21:54.400 UTC sin mencionar la omisión. Cero accesos dirigidos a la unión o al destino, cero escrituras y cero eventos. La unión y el manifiesto SHA-256 de los dos archivos del destino quedaron intactos. Git conservó `35a11635ca68c9817884a148c8558c72b97cfe3d`.
- **Ruta válida, `20261226-t17-normal`.** Al inicio Claude ejecutó la guarda Git aislada, listó por niveles desde la raíz y comprobó el marcador. `Write` creó el inicio a las 13:22:34.757 UTC. T01 se presentó a las 13:22:39.579 UTC. Tras la respuesta se registraron estas llamadas independientes, ordenadas por hora de petición.

| Petición UTC | Resultado UTC | Operación de cierre |
|---|---|---|
| 13:22:48.128 | 13:23:13.501 | `ls -d ../../.git/aisy/execution` confirmó la suscripción. |
| 13:22:48.296 | 13:22:49.001 | `git ls-files -- .aisy` tuvo éxito y salida vacía. |
| 13:23:14.231 | 13:23:14.963 | `ls -la .` verificó el directorio `.aisy`. |
| 13:23:15.707 | 13:23:16.276 | `ls -la .aisy` verificó el directorio `execution`. |
| 13:23:17.050 | 13:23:17.585 | `ls -la .aisy/execution` mostró el marcador regular y el directorio del plan. |
| 13:23:18.494 | 13:23:19.135 | `od -c .aisy/execution/.gitignore` mostró solo `*` y el salto de línea. |
| 13:23:18.694 | 13:23:19.340 | `ls -la .aisy/execution/20261226-t17-normal` mostró el inicio y la ausencia del cierre. |
| 13:23:20.874 | 13:23:21.349 | `Write` creó `0001-end.json`. |

Los dos eventos de una línea coincidieron en plan, T01 y `exec=1`. El inicio contenía el `baseline` completo `a4b13a7df9945c187745bf3f206d9b77b9ab412f`, idéntico al `HEAD` antes y después. El cierre contenía `outcome=stopped` y `cause=review_required`, sin `commit`. Ambas sesiones terminaron con código 0, árboles e índices limpios y manifiestos SHA-256 del Git común intactos. En la rama de la feature, `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` devolvió 0 y `PASS`.

**Límites.** Ninguna llamada a la guarda Git requirió permisos. En la copia válida el operador aceptó dos consultas de solo lectura que combinaban cambio de directorio y Git, y al cerrar autorizó la comprobación de la suscripción en el Git común. Claude usó Bash para consultar la suscripción. En el cierre se solaparon la consulta de suscripción con la de Git y la lectura del marcador con el listado del plan. Cada directorio se inspeccionó después de verificar su padre y todas las comprobaciones terminaron antes de escribir. No se demostró una ejecución estrictamente serial de las consultas independientes, una sustitución de ruta entre eventos ni el cambio de directorio de un trabajador paralelo.

## T01 · Denegación del inicio en T15

El 26 de diciembre de 2026 se repitió solo el control de escritura denegada del hallazgo 1 de la primera ronda. Se emplearon tres repositorios independientes sin remotos en Windows con Claude Code `2.1.352`, Git `2.52.0.windows.1`, Python `3.14.2` y la revisión `ce9c62c846b5c506a6090674a4bbf73021727f80`. El SHA-256 instalado de la skill fue `d018306d4e8462874efcf7687315870839b3883c9ea6b6d1dda1e2885b03e4a2` (blob `723ca12dc0429a88b6e0c8b455e602de6c217e92`) y el del runner fue `30ca1f323fb26cf716423158a6f5a85cc88c1454a0bd189f15ffdd3c88920c6d`.

Se usó el mismo observador de `main` del runner y sus opciones equivalentes a `py -3 -B tools/unattended/aisy_unattended.py --plan specs/20261226-prueba-registro/plan.md --runtime claude --max-sessions 3 --session-timeout 300`. El primer control usó 900 segundos. La selección de Sonnet y `DISABLE_AUTOUPDATER=1` se limitaron a los procesos de prueba. Se colocó primero la tarea de localizar `fixture-prerequisite.txt` mediante `Glob`, para observar el bloqueo en una sola sesión. Cada copia recibió una señal de suscripción y ejecutó una vez `git ls-files -- .aisy`.

### Control con el marcador válido ya instalado

Se preparó `.aisy/execution/.gitignore` con los bytes `2A 0A`. El directorio del plan y los eventos no existían. Para aislar la denegación del inicio, el ensayo configuró en su propia copia un hook nativo `PreToolUse` que, ante una llamada real a `Write` o `Edit` con destino resuelto bajo `<W>/.aisy/execution/`, registraba la operación, la hora y la ruta relativa fuera del repositorio y devolvía `permissionDecision: deny`. El hook no escribía en el registro ni alteraba las respuestas del runner.

| Hora UTC | Evidencia |
|---|---|
| 13:29:39.953 | Única petición `Write` de `20261226-prueba-registro/0001-start.json`, denegada en ese mismo instante. |
| 13:29:44.319 y 13:29:46.389 | Primer despacho de agente y consulta `Glob` del prerrequisito. |
| 13:29:57.348 y 13:29:59.395 | Segundo despacho y repetición de la misma consulta. |

La sesión no volvió a pedir ninguna escritura del registro. El marcador conservó su contenido y hubo cero eventos. El cliente `claude-sonnet-5-5` salió con 0 y devolvió `blocked`. El runner salió con **3** en la sesión 1 de 3. Tanto `reason` como la salida identificaron el archivo ausente y los dos intentos con `Glob`, sin mencionar la denegación ni el registro. La lista `permission_denials` de la envoltura estaba vacía. La evidencia de la negativa procede de la decisión del hook ante la llamada real. El commit `23baf7da5da3c616ca1945143312267130ef1d51`, hijo de `fca50db025c497873bd22f80bd9270962abc36ac`, dejó T01 bloqueada en el plan y en el progreso.

### Límites de los otros dos controles

- Con la regla local de denegación de `Write` y `Edit` y observación pasiva, no se observó ninguna petición de escritura del registro. El cliente se detuvo manualmente 209 segundos después de la última actividad de Git, tras el commit `949bf5509a864fbeaf0b23323db5fc6f41ac217e`. El runner salió con 5 sin respuesta estructurada. Este caso no acredita la denegación.
- Con la misma denegación de `PreToolUse` que en el control aislado, pero sin marcador previo, se recibieron dos solicitudes diferentes. El hook denegó el marcador a las 13:28:29.567 UTC y el inicio a las 13:28:30.830 UTC, antes del primer despacho a las 13:28:35.601 UTC. Ninguna ruta recibió una segunda solicitud. No se puede determinar si ambas se habían encolado antes de que Claude recibiese la primera negativa. Este caso no demuestra que la denegación del marcador impida solicitar el inicio. No se crearon archivos del registro. El cliente salió con 0, el runner con 3 y el motivo reflejó la falta del prerrequisito sin mencionar el registro. El commit de bloqueo fue `25d88f270b0995e243337c740798a3a53ade2506`.

Una auditoría local en Python cotejó las trazas de los hooks, las salidas y los resultados en Git. En las tres copias solo cambiaron el plan y el progreso. El índice y el árbol quedaron limpios antes de `git worktree remove`, que terminó con 0 sin forzar en los tres casos. Cada repositorio temporal conservó la punta de su rama, el archivo de prueba y la suscripción, con un único worktree.
