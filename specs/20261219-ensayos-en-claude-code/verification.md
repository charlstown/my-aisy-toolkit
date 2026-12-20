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
