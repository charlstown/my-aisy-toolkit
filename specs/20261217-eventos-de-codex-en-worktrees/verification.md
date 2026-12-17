# Verificación

## T01 · Actualización de la copia efectiva de Codex

**Resultado.** En un repositorio desechable, `$aisy-setup-ai` con el perfil `default` sustituyó la copia antigua. Una nueva sesión interactiva de Codex cargó la copia del proyecto con el protocolo de registro.

El ensayo del 17 de diciembre de 2026 usó Windows PowerShell 5.1.26100.10248, Git 2.52.0.windows.1, Codex CLI 0.178.0 autenticado y Herdr 0.9.5. Se creó un repositorio independiente con `git init` bajo `%TEMP%\aisy-t01-dd42e342\repo`. `HOME`, `USERPROFILE` y `CODEX_HOME` apuntaron al entorno desechable. Se copió el lanzador global instalado al HOME de ensayo, donde Codex lo resolvió como `home\.codex\skills\aisy-setup-ai\SKILL.md`. El SHA-256 del lanzador era `02399A47C9819A012D5AECBE401D5A3FABC07AD2D210AB2CB9811583058EB8D7`.

1. Se extrajeron los bytes del archivo histórico con `git cat-file blob 3091534aa817b5b715e4c77afee727d4abad4391:ai-toolkit/skills/implement-feature/SKILL.md` y se escribieron en `.agents/skills/aisy-implement-feature/SKILL.md`. Como referencia independiente, se descargó [el artefacto de main](https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/skills/implement-feature/SKILL.md) con `Invoke-WebRequest -UseBasicParsing -OutFile`. `git ls-remote origin refs/heads/main` devolvió `ae483a8b2ee74924b12f0088f9b2addf6bcfac5c`. `git hash-object --no-filters` sobre el archivo descargado dio el blob de esa revisión, `3d0c788da873d3a8f2aaf9596913ed7328b64032`.
2. Se invocó `$aisy-implement-feature` en el panel desechable `w6:p1` para inspeccionar la copia resuelta. El bloque nativo `<skill>` del registro de sesión `01a284e2-75e1-7043-aa0c-ea4abfc6b486` apuntó a `repo\.agents\skills\aisy-implement-feature\SKILL.md` y su contenido carecía de `.aisy/execution`.
3. En el mismo panel se invocó `$aisy-setup-ai` y se eligió `1 · default` tras mostrar los perfiles. El lanzador usó `curl.exe` y reportó 18 archivos creados, 1 actualizado y 0 fallos. El recuento independiente del repositorio dio 13 skills, incluidas las utilidades, y 6 agentes. El lanzador reportó que descartó Node.js por un error de validación del certificado TLS. Sus hashes de los bytes de origen y del destino fueron iguales.
4. Después de la sustitución se inició Codex en el panel desechable `w6:p2` con `herdr agent start t01-after --kind codex --pane w6:p2 --timeout 15000 -- -s read-only -a never`. La respuesta a `$aisy-implement-feature` citó la sección «Preparar el registro de ejecución opcional». El bloque nativo `<skill>` de la nueva sesión `01a284e5-4b55-7163-9514-440c9b7cec45` identificó la misma ruta del proyecto y adjuntó el contenido que incluye `.aisy/execution`.

`Get-FileHash -Algorithm SHA256` sobre la referencia descargada y el destino:

| Momento | Origen de main | Copia del proyecto |
|---|---|---|
| Antes | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` | `78B40B77DA6E53E1C735577C2566BF1452B7BE7A52929CD0302D14B72CA418E0` |
| Después | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` |

El ensayo se limitó al perfil `default` y a la carga de la skill con el lanzador instalado. La emisión de eventos y su atribución corresponden a las verificaciones posteriores del plan.

## T03 · Consulta local de identidad del escritor

**Resultado.** En Windows con Python 3.14.2 y Git 2.52.0.windows.1, la consulta devolvió solo `{"pane_id":"writer","terminal_id":"terminal-writer"}` para el escritor activo en el checkout principal. El mismo snapshot contenía un coordinador activo en ese checkout y otro agente activo en el worktree del plan.

El ensayo ejecutó `main()` de [verify-writer-identity.py](../../tools/verify-writer-identity.py) desde un worktree vinculado desechable bajo `%TEMP%\aisy-t03-*`. Git resolvió directorios comunes reales mediante `git rev-parse --path-format=absolute --git-common-dir`, con un HOME temporal. Un fixture de `subprocess.check_output` sustituyó solo a Herdr y comprobó una llamada exacta a `fixture-herdr api snapshot` por consulta con panel indicado, y cero llamadas si faltaba `HERDR_PANE_ID`. El caso positivo también pasó con `foreground_cwd` como ruta del panel.

El escritor ausente, el panel duplicado, el terminal vacío o ausente, el agente ausente o inactivo, el clon ajeno, el snapshot malformado y los fallos de Herdr devolvieron código 1 con stdout y stderr vacíos. Ningún repositorio de ensayo adquirió un directorio `.aisy`. La compilación de Python y `git diff --check` pasaron.

La atribución presupone que Codex invoca la consulta desde la sesión del escritor. El README deja la integración desactivada para un trabajador paralelo que comparte el terminal del coordinador o hereda su ID de panel, ya que el snapshot por sí solo atribuiría esa actividad al terminal del coordinador. Esta prueba usó snapshots de fixture. La observación de actividad real y del tablero corresponde a T07 y T08.

## T05 · Validación de la identidad en los ejemplos publicados

El ensayo ejecutó `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` sobre una copia desechable del candidato con HOME temporal y base `207a3e3bf3b2be4babf9fc100b97a149c242a048`. El SHA-256 del verificador fue `C7C569F38EA35F668EC63C2BC3116F1E8AD7E48B8DF2751184FCB04193661EA2`. Para la ejecución con UTF-8, el lanzador de ensayo configuró `[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)` antes de invocar el verificador.

| Variante | Código de salida | Resultado |
|---|---|---|
| Candidato con ejemplos publicados, consola UTF-8 | 0 | PASS de los ejemplos, el esquema v1, la derivación D1–D8, el ciclo del worktree y la independencia del consumidor. |
| Inicio publicado con solo `pane_id` | 1 | `Invalid published fixture 0001-start.json` |
| Inicio publicado con solo `terminal_id` | 1 | `Invalid published fixture 0001-start.json` |
| Inicio publicado sin `writer` | 1 | `Published start must show the writer identity` |
| Cierre publicado con `writer` | 1 | `Invalid published fixture 0001-end.json` |
| Inicio publicado con otros valores para ambos identificadores | 0 | PASS de la comprobación completa. |
| Candidato y verificador de la línea base, consola con codificación predeterminada | 1 en ambos | `D2 missing close not reconcilable from a task commit` |

La comprobación completa incluye los inicios históricos sin `writer` y la compatibilidad con campos desconocidos. Las variantes del ejemplo usan identidades de prueba. La atribución mediante Herdr y Tasker se verifica en T07 y T08.

## T06 · Contrato v1 y matriz de instalación

Ambos verificadores terminaron con código 0 el 17 de diciembre de 2026 en Windows PowerShell 5.1.26100.10248 y Git 2.52.0.windows.1. Se ejecutaron en un clon local independiente bajo `%TEMP%\aisy-t06-f14e72f1\repo`, con HEAD separado en `38df620459cfad617b9e524e322ea494673c421f` y HOME y temporales bajo la misma carpeta desechable. El clon quedó limpio.

En una consola con terminal, se activó la página de códigos 65001 mediante `chcp.com 65001` y se fijaron `[Console]::InputEncoding` y `[Console]::OutputEncoding` a `[Text.UTF8Encoding]::new($false)`. Ese ajuste de entorno evita el fallo D2 observado en T05 tanto en el candidato como en la línea base con la codificación predeterminada. Se ejecutaron estos comandos desde la raíz del clon:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1
```

| Verificador | Salida | Resultado observado |
|---|---:|---|
| Registro | 0 | `PASS: execution record v1 examples, schema, derivation D1-D8, worktree lifecycle and consumer neutrality`. Incluye inicios v1 históricos y campos desconocidos. |
| Matriz | 0 | `OK: 59 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils; instructions source and installer steps verified.` El total incluye 56 copias simuladas con SHA-256 de origen y destino coincidentes y tres comprobaciones del lanzador. |

El SHA-256 de los verificadores en el clon fue `4BD13CB60A534F33FB4C834A87F27186969717F6AA2829099296B5B7ABE0FFC8` para el registro y `632B1410169FD5619E390B54DAD7AD8F67D030F1189E25CB0F5ECBA64101E8B3` para la matriz. `git rev-parse` devolvió el mismo blob `801db1e0944e628b2e0de10646fa6c42df1ff3e7` para `setup-ai.md` en la base de T01 (`f8edc008b0f82da6801bb20148bf5f7b0544e3d1`) y en el candidato. Los ensayos condicionados a un cambio del instalador quedan fuera de esta ejecución. La actualización interactiva del perfil `default` quedó registrada en T01.

## T07 · Tarea real entre el checkout principal y el worktree

**Resultado.** Codex CLI 0.178.0 ejecutó T01 en modo secuencial. El mismo tablero de Tasker mostró T01 bajo `IN PROGRESS 1` («En progreso») antes de liberar la tarea y bajo `COMPLETED 1` con `1/2 · 50%` después del commit y el cierre. La prueba se hizo el 17 de diciembre de 2026 con Herdr 0.9.5, Git 2.52.0.windows.1 y Python 3.14.2.

- El clon independiente y su worktree estaban bajo `%TEMP%\aisy-t07-c9d90e90`, en `repo` y `worktree`. `git rev-parse --path-format=absolute --git-common-dir` resolvió `repo/.git` desde los dos directorios. La comprobación de tipo sobre `repo/.git/aisy/execution` devolvió `True` y la sesión escritora comprobó la suscripción antes de escribir.
- `Get-FileHash -Algorithm SHA256` devolvió `41284A19C6DE26F0867715E84DB264092611EE84D25AA118EAF8FCE2AF6427D2` para el candidato en `f2d2782e581c236de2a4b70fdf5defe9947737d8` y para las dos copias `.agents/skills/aisy-implement-feature/SKILL.md`. El bloque nativo `<skill>` de la nueva sesión `01a285af-7b35-7770-8f26-a4f1276b7ab1` identificó la copia de `repo`. La sesión usó HOME temporal y autenticación de la sesión disponible sin copiar su token de refresco. Un primer arranque quedó en `Setting up sandbox...`. El arranque que completó la prueba usó `--no-daemon --no-alt-screen -s danger-full-access -a never` en el panel desechable.
- Se abrió el ejecutable real `C:/Users/carlo/AppData/Local/aisy-tasker/builds/0.7.0-fc3602c-f61f84f/target/release/aisy-tasker.EXE` y se eligió el checkout principal en **Projects**. El proceso `4640` y el panel `w1:p2`, terminal `term_662da2ea3f1e72`, seguían siendo los mismos tras el cierre. Tanto el tablero como el escritor permanecieron en `repo`.
- El escritor ejecutó `python tools/verify-writer-identity.py` desde `worktree` y obtuvo salida 0 con `{"pane_id":"w1:p3","terminal_id":"term_662da355bd5823"}`. Ese par coincide con `writer` y con el único panel en estado `working` del snapshot real de Herdr. El escritor creó el marcador y los eventos con `apply_patch`, según el registro nativo de la sesión.

El controlador leyó el tablero con `herdr pane read w1:p2 --source visible` y el estado de Herdr con `herdr api snapshot` en el servidor desechable `t07-c9d90e90`. Guardó la captura en curso a las 20:27:34.729 UTC y después creó `release.txt` a las 20:27:34.733 UTC. El trabajador copió su línea inocua a `fixture-result.txt`. Tasker también mostró el resultado mientras el plan actualizado estaba todavía sin confirmar en el worktree. La captura posterior al commit y al cierre se guardó a las 20:28:36.735 UTC, con el tablero aún abierto.

Los eventos observados en `worktree/.aisy/execution/20261217-t07-fixture/` fueron:

```json
{"aisy_execution":1,"kind":"task","plan":"20261217-t07-fixture","exec":1,"task":"T01","event":"start","baseline":"7a97734806188a981625b973bf55a7542bc518a0","agent":"worker","mode":"sequential","writer":{"pane_id":"w1:p3","terminal_id":"term_662da355bd5823"}}
{"aisy_execution":1,"kind":"task","plan":"20261217-t07-fixture","exec":1,"task":"T01","event":"end","outcome":"completed","commit":"dbd4d670b2ee9c8f0194afdf78ac18ef59d5cb83"}
```

| Comprobación desde el worktree | Resultado |
|---|---|
| `git rev-parse HEAD HEAD^` | `dbd4d670b2ee9c8f0194afdf78ac18ef59d5cb83` seguido por `7a97734806188a981625b973bf55a7542bc518a0`. La segunda revisión coincide con HEAD antes de empezar. |
| `git show dbd4d670b2ee9c8f0194afdf78ac18ef59d5cb83:specs/20261217-t07-fixture/plan.md` | `[x] T01` con evidencia. `[ ] T02` sigue pendiente. |
| `git show dbd4d670b2ee9c8f0194afdf78ac18ef59d5cb83:fixture-result.txt` | `T07 verified`. |
| `git ls-files -- .aisy` | Salida vacía y código 0. |
| `git check-ignore -v -- .aisy/execution/.gitignore .aisy/execution/20261217-t07-fixture/0001-start.json .aisy/execution/20261217-t07-fixture/0001-end.json` | Código 0. Las tres rutas coinciden con la regla `*` en `.aisy/execution/.gitignore:1`. |
| `git status --porcelain=v1` | Salida vacía en el worktree. En el checkout principal HEAD siguió en `7a97734` y la única entrada sin seguimiento fue la caché local `Microsoft/Windows/PowerShell/ModuleAnalysisCache`. |

Los artefactos de la sesión están en el directorio desechable. `board-during.txt` y `board-after.txt` contienen las dos lecturas del mismo tablero. `herdr-during.json` y `herdr-after.json` contienen los snapshots. `start-observed.json` conserva el inicio capturado antes de liberar la tarea. El registro nativo está en `home/.codex/sessions/2026/12/17/rollout-2026-12-17T21-26-40-01a285af-7b35-7770-8f26-a4f1276b7ab1.jsonl`.
