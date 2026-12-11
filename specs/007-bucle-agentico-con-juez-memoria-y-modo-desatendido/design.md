# Diseño 007 · Memoria y revisión persistente de lotes

[Requisitos](requirements.md) · [Plan](plan.md) · Tarea T01

## Decisiones de integración

El escritor único de 005 conserva `plan.md` como fuente de verdad de estados y evidencia de tarea. Añade `progress.md` en la carpeta de la feature y versiona sus resultados en la rama declarada. Las variantes nativas de `judge` ya devuelven un veredicto y hallazgos con ubicación, problema y corrección. La limpieza de 006 ya obtiene una referencia verificable de entrega antes de auditar. El registro nuevo conecta esas interfaces.

| Decisión | Motivo |
|---|---|
| Una entrada actual por tarea y un registro por lote en `progress.md` | El siguiente agente puede identificar trabajo anterior por `Txx`. Git conserva las versiones anteriores sin mantener dos estados editables para una tarea. |
| Declarar `Batch review: required` en el preámbulo del plan | La obligación sigue siendo verificable si falta `progress.md`. El frontmatter v1 y la gramática de tareas conservan su forma. |
| Fijar cada revisión a commits de base y punta y a los requisitos revisados | La reanudación y la limpieza pueden identificar el diff exacto. Un veredicto sin referencia podría aplicarse a cambios distintos. |
| Versionar el inicio y resultado de cada ronda | Una interrupción del proceso o un cambio de runtime no reinicia el límite ni convierte una respuesta perdida en un `PASS`. |

El escritor añade la marca por primera vez al adoptar un plan v1 para ejecución bajo 007, antes del primer despacho y después de importar o recuperar su copia conforme a 005. Registra la marca mediante el protocolo de árbol validado de 005, con una modificación circunscrita al preámbulo. El modo desatendido sustituye ese protocolo en todos sus commits por el de [Commit desatendido](#commit-desatendido). Un plan anterior que solo se consulta, finaliza o limpia sin haber sido adoptado conserva su comportamiento. Una ejecución reanudada bajo 007 debe reconstruir las bases de los lotes anteriores a partir de resultados verificables de 005. Si falta esa evidencia, el escritor deja el plan pendiente de revisión antes de despachar. Las ediciones posteriores conservan la marca. Si desaparece pero consta en la rama o hay un registro 007 del mismo plan, se considera una inconsistencia pendiente de revisión.

## Registro `progress.md`

La cabecera identifica el `id` v1. Bajo `## Tareas`, cada `### Txx` recoge el resultado de ese ID y un resumen breve de los cambios o el bloqueo. Los vínculos de evidencia apuntan al bloque de `plan.md` o al artefacto correspondiente. El primer resultado crea el archivo. Si el primer paso que se necesita registrar es una revisión, se puede inicializar para ese registro. Cada resultado de tarea se versiona en el mismo commit que su bloque de plan y sus cambios, con el conjunto de rutas validado conforme a 005. Antes de despachar la siguiente tarea, el escritor entrega la versión vigente de `progress.md` y la ruta de requisitos junto con el contexto mínimo de 005. En el primer despacho puede comunicar que todavía no hay progreso.

Bajo `## Lotes`, cada `### Lote N` identifica el lote por el número de la cabecera v1 y la secuencia de IDs `Txx` que contiene. Incluye la base Git que se fijó al empezar y el ciclo de revisión actual. Cada llamada registra número de ronda, punta candidata, blob de requisitos y resultado. Los estados de ronda son `in_progress`, `PASS`, `CHANGES_REQUESTED` e `invalid`. Un bloqueo indica su motivo y, cuando se puede atribuir, la tarea responsable. El registro conserva el orden de las rondas. Su identidad no depende del título del lote.

Ejemplo de estructura. Las referencias entre ángulos representan los IDs completos de objetos Git:

```markdown
# Progreso

Plan: 20261210-ejemplo

## Tareas

### T01

Estado: x
Resumen: Se verificó el registro en un repositorio de prueba.
Evidencia: verification.md

## Lotes

### Lote 1

Tareas: T01
Base: <commit>
Ciclo: 1
Estado: approved

#### Ronda 1

Punta: <commit>
Requisitos: <blob>
Resultado: PASS
```

El resumen de tareas es memoria para el despacho. Si discrepa de `plan.md`, prevalece el estado de `plan.md` y el escritor reconcilia el registro con los resultados versionados antes de avanzar. Solo el escritor actualiza `progress.md`, el plan y Git. Un estado `approved` sin una ronda válida que lo acredite deja el lote pendiente.

## Diff y veredicto

1. Fijar la base del primer lote antes de su primer resultado. Para cada lote siguiente, partir de la última punta aprobada si lo único añadido desde entonces son registros de revisión. Cualquier cambio fuera del registro que pertenezca al lote siguiente debe quedar incluido en el diff de ese lote. Al reanudar, reutilizar la base persistida o reconstruirla a partir del historial verificable de 005, sin tomar el `HEAD` actual como base por defecto.
2. Al resolver todas las tareas identificadas del lote, fijar la punta candidata en los cambios comprometidos de la rama y obtener el blob de `requirements.md` de esa punta. Confirmar que la base es antecesora de la punta y que el worktree no contiene cambios sin atribuir. Presentar al juez nativo el diff completo base-punta, excluyendo solo la ruta literal de `progress.md`, y los requisitos de esa misma revisión. Esto incluye los archivos de implementación y evita que registrar la ronda cambie el objeto revisado. Un lote sin cambios de implementación sigue sujeto a revisión si contiene tareas identificadas.
3. Versionar la ronda `in_progress` antes de llamar al juez. Evaluar la línea explícita `VERDICT: PASS` o `VERDICT: CHANGES_REQUESTED` del contrato nativo. Una respuesta contradictoria, incompleta o inutilizable se registra como `invalid`. Registrar el resultado sobre el mismo conjunto de referencias. Si hay un cambio ajeno al registro entre la entrada del juez y el guardado del veredicto, conservar la copia y volver a revisar el diff vigente dentro del límite.
4. `PASS` permite avanzar solo cuando quedó versionado y coincide con el diff, los requisitos y los IDs del lote. Un lote posterior puede cambiar los mismos archivos si su propia revisión cubre esas modificaciones. Cambiar retrospectivamente el diff aprobado, sus requisitos en esa punta o la composición del lote invalida la aprobación afectada. Los cambios posteriores fuera de los intervalos revisados requieren aprobación.
5. Con `CHANGES_REQUESTED`, dirigir cada hallazgo a la tarea y al agente responsables cuando haya evidencia suficiente. La corrección se registra en la misma rama y la siguiente ronda revisa el intervalo completo desde la misma base. Un fallo de invocación usa una ronda, igual que un resultado inválido. Cada ciclo tiene como máximo dos intentos iniciados. En modo desatendido, si el intento de corrección deja el worktree sin cambios y da un motivo concreto, el escritor versiona `Corrección: sin cambios. <reason>` bajo ese hallazgo en `progress.md`. Así las sesiones posteriores no lo vuelven a despachar, y la siguiente ronda empieza cuando cada hallazgo tiene su commit de corrección o esa nota. La nota no aprueba el lote.

## Reanudación y bloqueo

Antes de despachar se resuelve cualquier resultado de tarea pendiente de commit conforme a 005. Si el lote ya está listo para revisar o mantiene un bloqueo de lote, se retoma la revisión de ese lote antes de pasar al siguiente. Un intento `in_progress` que se encuentra tras una interrupción cuenta como consumido. Solo se recupera como `PASS` si hay un resultado verificable para su revisión exacta y el escritor puede registrarlo conforme al protocolo de 005. Si no se puede recuperar, se registra como inválido y se usa la ronda restante, si existe.

Al agotarse las dos rondas, un hallazgo atribuible a una tarea se registra en su bloque como `[blocked]` con `Reason` conforme a 004 y 005. La evidencia anterior permanece en el historial. Un hallazgo de lote o la falta de un veredicto utilizable se registra como bloqueo del lote en `progress.md`, y las tareas conservan sus estados y evidencia. El escritor detiene el plan y conserva el worktree en ambos casos. Reabrir un lote que agotó las rondas requiere una corrección identificable o autorización explícita para un nuevo intento tras resolver un fallo transitorio. La reanudación registra un ciclo nuevo conservando el anterior en Git. El modo desatendido devuelve `blocked` cuando hace falta esa intervención.

## Publicación y limpieza

El orquestador aplica la misma comprobación en modo secuencial, paralelo o desatendido. Antes de publicar o devolver `done`, comprueba que las tareas estén resueltas y cada lote no vacío sujeto al juez tenga un `PASS` vigente, versionado y verificable. Un commit de registro puede ser posterior a la punta revisada. Para aceptarlo, comprobar que el intervalo que lo separa de la punta y que no pertenezca a otro lote solo cambia `progress.md`.

`aisy-clean-feature` obtiene `plan.md` y `progress.md` de la misma revisión de entrega verificada en el paso 2 de 006, preferentemente la punta comprobada de la PR. Si no existe esa PR usa la punta de feature acreditada por el flujo de commits de 006. La comparación se hace con la copia de entrega de la rama declarada, sin depender de que aún exista su worktree o su rama local. Para planes marcados, el gate se verifica antes de alinear specs o realizar operaciones de cierre. Por cada lote no vacío, comprueba los `Txx`, el último `PASS` vigente, la base y punta reproducibles, el blob de requisitos revisado y que no haya bloqueos ni cambios de entrega fuera de los intervalos aprobados. La secuencia de lotes y sus referencias deben poder comprobarse en el historial de la entrega.

Si falta el registro o una referencia, hay una aprobación caducada, un bloqueo o una revisión que no se puede verificar, se aplaza la limpieza de la feature. El informe indica el lote y la evidencia faltante, y sigue con las demás features elegibles. La auditoría y los controles de integración de 006 siguen siendo obligatorios antes de cerrar el issue, actualizar el roadmap o retirar la carpeta.

## Verificación prevista

- En un worktree desechable, comprobar que la tarea siguiente recibe el progreso del commit anterior sin escribir directamente en el registro.
- Suspender una llamada al juez después de registrar su inicio y reanudar. Confirmar que se conserva la base, se contabiliza la ronda y se llega a un bloqueo al agotar dos intentos.
- Verificar dos lotes aprobados que modifican el mismo archivo en intervalos distintos. Comprobar que un cambio de entrega posterior al último `PASS` aplaza la publicación y la limpieza.
- Con todas las tareas resueltas, comparar un plan marcado con `progress.md` ausente y un plan anterior sin marca. Comprobar que solo el plan marcado queda pendiente por este gate.

## Ejecutor externo y transporte (T05)

Se elige **Python 3 y `subprocess`** para el ejecutor separado: permite argumentos sin shell, validación JSON estricta, límites de tiempo y pruebas con procesos simulados en Windows y Unix, sin añadir dependencias al instalador. Se descartan PowerShell por su menor portabilidad y un script de shell por la variabilidad de quoting y herramientas. La elección del ejecutor no implica elegir un único runtime: se mantienen adaptadores Claude y Codex.

Cada sesión recibe por stdin un prompt completo, incluyendo la ruta absoluta validada de `plan.md` dentro del worktree, la instrucción de procesar como máximo una tarea y el contrato de resultado. La ruta viaja como dato en el prompt, no como código de shell. Lanzar desde el worktree con lista de argumentos, stdin cerrado tras el prompt y sin heredarlo de una terminal, con un límite temporal por sesión. No registrar credenciales ni volcar la envoltura completa del runtime, ni depender de stdout de herramientas para extraer el veredicto. El runner no fija modelo.

### Contrato de resultado

Ambos adaptadores usan el mismo esquema:

```json
{"type":"object","properties":{"status":{"type":"string","enum":["continue","done","blocked"]},"reason":{"type":"string"}},"required":["status","reason"],"additionalProperties":false}
```

Aunque el runtime aplique el esquema, el runner vuelve a validar el objeto extraído. Debe ser un objeto JSON sin claves duplicadas, con exactamente `status` y `reason`. `status` debe pertenecer a la enumeración y `reason` debe ser un string, no vacío tras recortar si `status` es `blocked`. `done` solo se acepta si supera además la comprobación persistida de la interfaz del runner. Cualquier otra salida es un resultado inválido.

### Codex CLI 0.175.0

Ejecutar desde el worktree con argumentos equivalentes a `codex exec -c 'approval_policy="never"' --ephemeral -s workspace-write -C <worktree> --output-schema <schema.json> -o <resultado.json> -`, escribiendo el prompt por stdin. La ayuda describe `-` como entrada de instrucciones, `--output-schema` y `-o` como archivo del último mensaje; usar un archivo nuevo por sesión, comprobar código de salida y analizar estrictamente su contenido, no el log ni un objeto encontrado por búsqueda. `approval_policy="never"` se comprobó en la cabecera de ejecución. La prueba inocua con sandbox `read-only` y esquema devolvió código 0 y `{"status":"blocked","reason":"prueba"}` en el archivo final. Una prueba adicional confirmó `approval: never`. La opción global `-a never` anterior a `exec` apareció como `approval: on-request` en este entorno; no confiar en ella. `workspace-write` es necesario para la implementación real; accesos o aprobaciones denegadas terminan en bloqueo, no habilitan permisos peligrosos. Esta invocación no permite hacer commits en un worktree vinculado, así que Codex no está soportado en modo desatendido (ver [Requisitos y limitaciones](#requisitos-y-limitaciones)).

### Claude Code 2.1.345

Comando de sesión, lanzado con el worktree como directorio de trabajo y el prompt por stdin:

```text
claude -p --permission-prompts none --permission-mode acceptEdits --output-format json --json-schema <esquema> --no-session-persistence
```

El esquema viaja en línea como un único elemento de la lista de argumentos. La ayuda no documenta otra forma de pasarlo. `-p` termina sin interacción y, sin un prompt posicional, lee el prompt de stdin. `--permission-prompts none` deniega lo que requeriría respuesta y retira las herramientas que preguntan a una persona. `json` emite un único resultado. `--no-session-persistence` equivale al `--ephemeral` de Codex. `--permission-mode acceptEdits` permite editar dentro del worktree sin preguntar y es el análogo de `workspace-write`. T08 confirmó que permite editar en el worktree. No basta para los comandos Bash del commit, que requieren las reglas de [Commit desatendido](#commit-desatendido). No usar `--dangerously-skip-permissions`, `bypassPermissions` ni `--bare`. Este último exige `ANTHROPIC_API_KEY`, ignora el login de suscripción y omite `CLAUDE.md`.

Prueba confirmada el 2026-12-10 en un repo Git temporal. Se lanzó con Python `subprocess.run`, una lista de argumentos, `claude.exe` resuelto con `shutil.which`, el prompt por stdin y un límite de 120 s. No se pasó `--permission-mode`, y `--model haiku` se usó solo para abaratar la prueba. Terminó con código 0 en 7,7 s y stderr vacío. Stdout contenía un único objeto JSON en una línea con `type: "result"`, `subtype: "success"`, `is_error: false`, `terminal_reason: "completed"`, `permission_denials: []`, `structured_output: {"status":"blocked","reason":"prueba"}` y `result` con ese mismo objeto serializado como texto. El repo quedó sin cambios.

La extracción acepta la salida solo si el código es 0, todo stdout se analiza como un objeto JSON, `type` es `"result"`, `subtype` es `"success"`, `is_error` es `false` y `structured_output` existe y supera el contrato de resultado. No se lee `result` ni se busca JSON en texto. Según la [documentación de `claude -p`](https://code.claude.com/docs/en/headless), si la sesión termina sin salida estructurada válida falta `structured_output`, y los fallos internos se informan en stdout con un código distinto de 0. Un intento anterior con 2.1.341 terminó con código 1, `is_error: true` y `api_error_status: 429` por cuota agotada. Es un fallo de sesión.

### Commit desatendido

En T08, las sesiones de Claude denegaron los comandos del protocolo de árbol validado, que usa `GIT_INDEX_FILE`, aun con `Bash(git *)` permitido. Se decidió simplificar el commit sin ampliar permisos. El modo interactivo conserva el protocolo de 005. El texto normativo está en «Unattended commits» de la skill `implement-feature`. El segundo recorrido de T08 lo ejercitó con Claude en dos sesiones reales ([verification.md](verification.md)), en una máquina cuya configuración de usuario ya permitía `Bash(git *)`: no se probó que basten las dos reglas mínimas.

- Cada comando Git es literal y va solo en su llamada, con el worktree como directorio actual: sin `-C`, variables de entorno, `$VAR`, `$(...)`, `&&`, pipes, redirecciones ni heredocs. Solo las lecturas del origen en el checkout principal durante la importación conservan `-C`. El asunto es una línea entre comillas dobles, sin `$`, backticks ni comillas dobles.
- Antes de preparar: verificar rama y `HEAD` base, que no haya conflictos y que `git diff --cached --name-only --no-renames` esté vacío. En una recuperación, o tras el `git rm` de una importación, solo se admiten rutas aprobadas cuyo contenido preparado coincida con el aprobado. Ante cambios ajenos preparados se aborta sin tocar nada.
- Preparar con `git add -A -- <rutas aprobadas>`, exigir que el índice liste exactamente ese conjunto y que `git diff --name-only` no muestre diferencias en esas rutas.
- Commitear con `git commit -m "<subject>"`, sin pathspec ni `--no-verify`. Después, verificar rama, asunto, padre único, rutas y contenido del commit y worktree limpio.
- Ante una discrepancia o una denegación se conserva el estado y la sesión termina `blocked`, sin reintentar con otra forma del comando.

**Garantía reducida.** El índice temporal de 005 fija el árbol que se commitea. Aquí `git commit` registra lo que contenga el índice real en ese momento: un cambio preparado por otro proceso entre la última verificación y el commit queda incluido y solo se detecta a posteriori.

**Permisos necesarios.** El usuario configura en Claude Code las reglas allow `Bash(git add *)` y `Bash(git commit *)`. Ni la skill ni el runner crean o editan configuración. Cualquier otro comando que ejecute una tarea o un paso y que la sesión no permita ya, como pruebas, builds o `git rm`, necesita su propia regla.

### Requisitos y limitaciones

- `claude` o `codex` en `PATH`, autenticados con su login habitual. En Windows ambos se resolvieron como `.exe`. Se rechaza un lanzador `.cmd` o `.bat`, porque `cmd.exe` reinterpretaría el esquema y los argumentos.
- Python 3 con solo la biblioteca estándar. En esta máquina, `python` y `py` resuelven a 3.14.2, y `python3` es el alias de Microsoft Store y falla. En Unix suele ser `python3`.
- `-p` y `codex exec` omiten el diálogo de confianza y cargan hooks, `CLAUDE.md`, skills y la configuración del usuario y del proyecto. Solo se ejecutan en repos confiables. Esa configuración es un requisito del entorno y una posible fuente de fallo.
- Las reglas de permiso para Bash, como `Bash(git add *)`, `Bash(git commit *)` o las de las pruebas del proyecto, las aporta la configuración del usuario y el runner no las amplía. Una denegación debe acabar en `blocked`, sin interacción.
- **Codex no está soportado en modo desatendido.** En un worktree vinculado, el gitdir está en `<repo>/.git/worktrees/<nombre>`, fuera del worktree, y T08 verificó que con `workspace-write` Codex no puede crear allí `index.lock`. No se amplía el sandbox. El runner mantiene el adaptador y avisa por stderr.
- Con Claude, T08 observó commits de tarea creados con el protocolo de [Commit desatendido](#commit-desatendido), el `PASS` del juez y `done` en un lote de dos tareas.
- Que la sesión no sea interactiva no garantiza que complete la tarea ni que respete el límite de una tarea. El prompt fija ese límite. T08 observó una tarea por sesión en dos sesiones de Claude, lo que no lo garantiza en general. Ante una solicitud humana, un fallo, el límite o un contrato inválido, el runner termina y conserva el worktree.
- Al vencer el límite temporal hay que terminar el árbol de procesos de la sesión. `subprocess.run(timeout=...)` solo termina al hijo directo.

### Interfaz del runner (T06 y T07)

El runner vive en `tools/unattended/aisy_unattended.py` y sus pruebas en `tools/unattended/test_aisy_unattended.py`. Al quedar fuera de `ai-toolkit/` y de `catalog.yaml`, `setup-ai` no lo copia y el ADR de cero runtimes del instalador se mantiene (FR-007 y Assumptions). Se descartan `ai-toolkit/`, que es el árbol distribuible, y `.github/scripts/`, que pertenece a la CI.

```text
python tools/unattended/aisy_unattended.py --plan <ruta a plan.md> --runtime claude|codex --max-sessions <N> [--session-timeout <segundos>]
```

- `--plan` se resuelve a una ruta absoluta existente llamada `plan.md`, bajo `specs/<carpeta>/` en la raíz de un worktree Git vinculado, es decir, con `--git-dir` distinto de `--git-common-dir`.
- `--runtime` debe ser exactamente `claude` o `codex`, con su ejecutable en `PATH`. Con `codex`, el runner avisa por stderr de que no está soportado, sin cambiar los códigos de salida.
- `--max-sessions` es un entero decimal ≥ 1. `--session-timeout` es un entero ≥ 1, con 3600 por defecto.
- Si falta una opción obligatoria, se repite una opción o un valor es inválido, el error nombra el argumento antes de lanzar ninguna sesión.
- El runner cuenta cada sesión iniciada y continúa solo tras un `continue` aceptado y mientras quede margen. Ante `done`, exige un worktree limpio y comprueba en las versiones de `HEAD` de `plan.md` y `progress.md` que todas las tareas están completadas. Si el plan declara `Batch review: required`, cada `### Lote N` con tareas debe estar `approved` y su última ronda debe ser `PASS`. Si no puede comprobarlo, el resultado es inválido. El gate completo del diff sigue en las skills.
- Códigos de salida:
  - `0`: `done` aceptado.
  - `2`: invocación inválida, sin sesiones ni cambios.
  - `3`: se recibió `blocked`.
  - `4`: se agotó el máximo tras un `continue`.
  - `5`: fallo de sesión o resultado inválido, por un código distinto de 0, un timeout, una envoltura o un esquema inválidos o un `done` sin verificar.
  - `1`: error interno inesperado.
  - `130`: interrumpido con Ctrl+C. Se termina el árbol de procesos de la sesión en curso y se conserva el worktree.
- Al terminar imprime una línea con el motivo, las sesiones usadas frente al máximo y `reason` si existe. Al agotar el máximo es el del último `continue`. Los caracteres que la codificación de la salida no admite se sustituyen, sin alterar el código de salida.
- Las pruebas usan `unittest`: `python -m unittest discover -s tools/unattended -p "test_*.py"`. En Windows también sirve `py -3`. Sustituyen el lanzamiento del runtime por un mock o por `[sys.executable, <falso>.py]`, sin añadir una opción pública.
