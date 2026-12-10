# Diseño 005 · Protocolo de persistencia de implement-feature

[Requisitos](requirements.md) · [Plan](plan.md) · Tarea T01

Este documento define cómo `aisy-implement-feature` selecciona, importa, escribe, confirma, reanuda y finaliza un plan. Aplica el contrato de 004 sin redefinirlo. Ese contrato fija la gramática, los estados, las sublíneas, las dudas, la precedencia de lectura y la migración, y está en [README v1](../../ai-toolkit/README.md#feature-identity-and-plan-format-v1) y en el [diseño 004](../004-contrato-de-identificadores-y-formato-de-plan-v1/design.md). T02–T07 lo trasladan a `ai-toolkit/skills/implement-feature/SKILL.md` sin depender de un agente concreto. Notación: `<R>` es la raíz del árbol principal, `<W>` el worktree de la rama declarada, `<P>` la carpeta del plan (`specs/<carpeta>`) e `{id}` el `id` del frontmatter.

## Punto de partida

| Comportamiento actual de la skill | Requisito | Se sustituye por |
|---|---|---|
| Cuenta `- [ ]`, incluidas las dudas, y no detecta `[blocked]` | FR-006 | Solo líneas de tarea con `Txx`. Pendientes: `[ ]` y `[blocked]` (hueco 2 de 004) |
| Rama `{prefix}/{slug}` derivada de la carpeta | FR-007 | `branch` del frontmatter v1 (hueco 3 de 004) |
| Dependencias inferidas de rutas y referencias | FR-007 | `depends_on` |
| `[x]` ante una declaración textual de completitud | FR-005 | `[x]` solo con `Evidence` válida (hueco 1 de 004) |
| Escriben estado el coordinador paralelo y su worker | FR-002 | Escritor único por modalidad |
| `git add -A` y commit al cerrar cada lote | FR-003 | Commit por resultado sobre una línea base limpia |
| Primeras 40 líneas del plan como contexto | FR-008 | Frontmatter, cabecera y bloque de la tarea |
| `--force`, retirada con bloqueos, cierre del issue y PR contra `dev` | FR-004, FR-009 | Retirada condicionada, `Refs #N` y convención del repositorio |
| Respaldo con `git checkout -b` en el árbol principal | FR-001 | Se elimina (D6) |

## Decisiones

| # | Decisión | Descartado | Por qué |
|---|---|---|---|
| D1 | Escritor único: el orquestador en modo secuencial y el worker de cada plan en paralelo. El coordinador paralelo solo lee y resume. El agente de tarea no escribe `plan.md` ni registra en Git. | Que el coordinador vuelva a copiar el estado. Que el agente marque su casilla. | Con un solo escritor por plan no hay sobrescrituras ni estados sin evidencia. |
| D2 | El primer despacho exige un `<W>` limpio. El escritor identifica los cambios atribuibles a la tarea respecto del `HEAD` inicial y prepara únicamente sus rutas aprobadas. | Confiar solo en la lista de archivos declarada por el agente. `git stash` de cambios ajenos. | El worktree ejecuta una tarea cada vez. La revisión de rutas, blobs y modos detecta cambios ajenos antes del commit. |
| D3 | Un commit por cada resultado `[x]` o `[blocked]`, con el bloque del plan y el trabajo de la tarea: `{tipo}: {id} {Txx} {título}`. | Commit por lote (actual). | Un bloqueo posterior no arrastra trabajo ya resuelto (SC-001). |
| D4 | La importación registra la instantánea del origen por rutas y hashes de blob. La importación, el resultado y la reanudación confirman el árbol Git validado desde un índice temporal, con hooks activos y comprobación posterior de padre, árbol, índice real y archivos. | Confirmar con pathspec, releer el worktree o confiar en el índice real durante el commit. Comparar solo bytes para validar la importación. | Los filtros de Git pueden normalizar el salto de línea sin cambiar el blob. El índice temporal separa el conjunto validado de archivos preparados concurrentemente en el índice real. |
| D5 | Solo se ejecutan planes v1 válidos. Un v0 con pendientes se lista como "requiere migración" y se remite a `{invoke aisy-clarify}`. Un plan con `aisy_plan` > 1 se omite con aviso. | Ejecutar un v0 en modo heredado. Migrar dentro de `implement-feature`. | 004 trata v0 como solo lectura y asigna la migración autorizada a `aisy-clarify` (paso 1m). |
| D6 | Sin soporte de worktree, se informa y se detiene la ejecución. | Respaldo actual con `git checkout -b`. | Ejecutar en `<R>` rompe la congelación del origen y mezcla cambios ajenos. |
| D7 | Retirar con `git -C <R> worktree remove <W>` sin `--force`, solo con el plan completo, limpio, publicado y con PR. | Retirar siempre. Retirar desde el propio `<W>`. | Ejecutado desde dentro, Windows falla con `Permission denied` (salida 255) después de vaciar el contenido y dar de baja el worktree (comprobado). |
| D8 | La PR usa los prefijos y la rama de integración documentados por el repositorio, o la rama por defecto, y cita `Refs #{issue}`. | `Closes #N`. Vincular la PR al issue en la barra lateral. | GitHub cierra el issue al integrar en la rama por defecto una PR o un commit con `close`, `fix` o `resolve` (y sus variantes), o una PR vinculada ([docs](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue)). |
| D9 | En paralelo, el worker no pregunta. Ante una tarea `@human` o un caso que requiera decisión, se detiene sin escribir y lo indica en su resumen. | Que el coordinador decida y escriba. | Preserva D1. La persona resuelve y relanza. |

## Roles

| Rol | Escribe | Nunca |
|---|---|---|
| Orquestador secuencial | Crea los worktrees desde `<R>` e importa. Escribe los bloques de `plan.md` en `<W>` y hace commit, push, PR y retirada | Escribir en `<R>/<P>`. Descartar cambios (`restore`, `reset`, `clean`, `stash`). Usar `--force` o `--no-verify` |
| Coordinador paralelo | Selección, dependencias, creación de worktrees y resumen global (lee `<W>` solo para consultar) | Escribir un plan. Hacer commit, push o PR |
| Worker paralelo, uno por plan | Lo mismo que el orquestador secuencial, solo en su `<W>` | Preguntar a la persona. Tocar otro worktree |
| Agente de tarea | Archivos de su tarea en `<W>`, incluidos artefactos de `<P>` como `verification.md` | Escribir el `plan.md` del plan. Ejecutar `git add`, `git commit` o `git push`. Gestionar worktrees o modificar `<R>` |

El prompt del worker reproduce literalmente la sección del protocolo de la skill para que ambas rutas compartan una única fuente. Incluye además si su importación es nueva (worktree creado en esta ejecución) o debe verificarse. Resumen del worker: `FINAL_STATUS: COMPLETED | BLOCKED | NEEDS_REVIEW | PENDING_HUMAN`, tareas con estado y commit, PR o motivo, y worktree retirado o conservado.

## Selección, rama y dependencias (T02)

El descubrimiento aplica la precedencia de lectura de 004 y clasifica cada copia efectiva. Un v1 válido con al menos un `Txx` en `[ ]` o `[blocked]` es seleccionable. El último resultado sin confirmar se ofrece para recuperación, incluso si ya tiene `[x]` en la copia de trabajo. Un plan completo confirmado en su rama, con worktree limpio si ya existe y entrega aún sin verificar, se ofrece solo para finalizar. La descripción incluye las pendientes, las bloqueadas, la ruta, el origen (`worktree`, `branch` o `main`) y el tipo de continuación cuando proceda. Un v1 inválido se notifica y no se ofrece. Un v0 se trata según D5. Su `Feature Branch:` solo sirve para localizar la copia que se cita. Las dudas no cuentan como tareas.

| Observable para la rama `branch` | Acción |
|---|---|
| `git -C <R> worktree list --porcelain` muestra `branch refs/heads/<branch>` en un worktree distinto de `<R>` | Reutilizar la ruta de su línea `worktree` |
| La rama está activa en `<R>` | Detenerse y pedir que `<R>` cambie de rama |
| `git -C <R> show-ref --verify --quiet refs/heads/<branch>` sale con 0 | `git -C <R> worktree add <R>/.worktrees/<carpeta> <branch>` |
| El mismo comando sale con 1 | `git -C <R> worktree add -b <branch> <R>/.worktrees/<carpeta> HEAD`, anunciar la base e importar |
| `worktree add` falla (por ejemplo, ruta existente: salida 128) | Detenerse sin tocar la ruta |

`depends_on` se evalúa por ID contra las copias efectivas descubiertas. La evaluación se repite antes de comenzar cada plan:

| Estado de la dependencia | Efecto en el plan que depende de ella |
|---|---|
| En un ciclo | No empieza ningún plan del ciclo ni los que dependan de ellos |
| Ausente: ningún v1 con ese `id` | No empieza; se informa |
| Con alguna `[blocked]`, detenida o no iniciable en esta ejecución | No empieza, aunque esté seleccionada |
| Completa según 004 (al menos una tarea y solo `[x]` o `[-]`) y confirmada en la copia efectiva | Puede empezar |
| Parece completa, pero su último resultado sigue sin confirmar | Espera si se seleccionó la recuperación. En caso contrario, se informa del bloqueo. |
| Pendiente y seleccionada | Se ejecuta después y se reevalúa cuando aquella termina |
| Pendiente y no seleccionada | No empieza y se sugiere añadirla a la selección |

Los demás planes continúan. Compartir rutas ya no constituye una dependencia: solo justifica avisar de riesgo de conflicto al elegir el modo paralelo.

## Importación (T03)

El conjunto de origen `O` sale de `git -C <R> ls-files -z -co --exclude-standard -- <P>` menos los borrados locales de `git -C <R> ls-files -z -d -- <P>`. La igualdad exige las mismas rutas y blobs, con los filtros de Git aplicados por `hash-object --path=<f>` al archivo de trabajo. Se compara la instantánea del origen al iniciar y terminar para detectar cambios sin escribir en `<R>`.

El escritor verifica el índice antes de copiar o preparar. Se detiene si encuentra conflictos, rutas preparadas ajenas a `<P>` o blobs o borrados ya preparados que difieren de la instantánea. Solo copia las rutas del origen y aplica `git rm` a archivos heredados en una rama nueva que el origen eliminó. Después de `git add -A -- <P>`, obtiene el árbol con `write-tree` y valida su diferencia completa respecto de la base y los blobs de `<P>`. Confirma ese árbol con el asunto `chore: {id} import <folder>`, siguiendo D4, o reutiliza el estado si el árbol ya coincide con el de la base.

El protocolo de D4 materializa el árbol verificado con `read-tree` en un índice temporal. Mantiene los hooks, confirma sin pathspec y compara el padre y el árbol del commit con los valores aprobados. También vuelve a comprobar el índice real y la copia de trabajo. Una diferencia concurrente o un fallo detiene la ejecución y conserva los archivos, el índice real y cualquier commit ya creado.

Los estados de importación se aplican en orden. Un commit del protocolo tiene el asunto de importación o de registro de tarea para el ID del plan en el historial de `<P>`.

| Estado | Observable | Acción |
|---|---|---|
| Registrada | El plan y los requisitos coinciden en identidad y rama en el worktree y en `HEAD`. La procedencia se acredita por commit del protocolo, coincidencia de la copia confirmada con el origen o commit de rama verificado al descubrir el plan. | Reutilizar `<W>`. Si el origen falta o difiere, informar y continuar con la reanudación. |
| Importación pendiente | El origen está completo y el worktree de una rama recién creada tiene la carpeta heredada intacta, o la carpeta falta tanto en el worktree como en `HEAD`. | Importar tras verificar el índice. |
| Copiada sin registrar | El origen y el worktree están completos y coinciden, hay cambios para registrar y la identidad de cualquier plan en `HEAD` es compatible. | Crear el commit de importación tras verificar el índice. |
| No acreditable | La copia está incompleta, presenta otra identidad o su procedencia sigue sin acreditarse. | Detenerse sin escribir. Conservar ambas copias y mostrar la diferencia o el archivo faltante. |

`git diff --no-index` sale con 0 si las carpetas son iguales y con 1 si difieren. También compara archivos ignorados, así que solo sirve para informar. Un `symbolic-ref` con salida 1 (`HEAD` desacoplado o rebase en curso) detiene el plan.

## Ciclo de una tarea (T04, T05)

Antes de cada despacho se comprueba que `git -C <W> symbolic-ref --short HEAD` sea `branch` y que `git -C <W> status --porcelain=v1 --untracked-files=all` esté vacío. La tarea debe ser el primer `[ ]` o `[blocked]` del `plan.md` de `<W>`.

El agente recibe el frontmatter, la cabecera (desde el frontmatter hasta el primer lote), el encabezado del lote y el bloque de su tarea, incluido el `Reason` de un bloqueo previo. También recibe la ruta absoluta `<W>/{requirements}`, el directorio `<W>` y el contrato de informe, pero ninguna otra tarea. Una tarea `@human` no se despacha: sus pasos se presentan a la persona.

```text
STATUS: COMPLETED | BLOCKED: <motivo>
EVIDENCE: <comando y su código de salida o resultado> | [texto](<archivo de la carpeta del plan>#ancla)
```

El escritor valida la forma de la evidencia sin volver a ejecutarla. Acepta las tres formas del README de 004:

- Comando identificable con su código de salida o un resultado explícito.
- Enlace relativo a un archivo existente en `<W>/<P>`.
- Solo en `@human`, la confirmación de la persona en la sesión, nunca la de un agente: `Evidence: Confirmado por {persona o rol} el {AAAA-MM-DD}: {paso}.`

Un informe es insuficiente si falta un `STATUS:` válido o el `EVIDENCE:`, si solo aporta prosa, si el enlace está fuera de `<P>` o no existe, o si incluye una confirmación humana en una tarea que no es `@human`.

| Resultado del intento | Con el reintento disponible | Con el reintento agotado |
|---|---|---|
| `COMPLETED` con evidencia válida | `[x]` con `Evidence` | Igual |
| Informe insuficiente | Reintento para completar el informe: se indica qué falta y que el trabajo sigue en `<W>` sin confirmar, para verificarlo sin repetirlo | `[blocked]` con `Reason: informe sin evidencia verificable` |
| `BLOCKED: <motivo>` | Reintento de la tarea con el motivo | `[blocked]` con `Reason: <motivo>` |
| `git -C <W> diff --quiet HEAD -- <P>/plan.md` sale con 1 tras el agente | Ambiguo: detenerse sin commit y pedir revisión | Igual |
| `@human` confirmada o aplazada | `[x]` con la confirmación o `[blocked]` con `Reason: pendiente de acción humana` | Igual |

Hay un solo reintento por tarea y ejecución, compartido entre bloqueo e informe insuficiente. La edición del bloque solo cambia la casilla y sus sublíneas, y conserva `Check`. `[x]` añade `Evidence` y retira un `Reason` previo. `[blocked]` crea o sustituye su `Reason`. Cada sublínea tiene como máximo 300 caracteres; el detalle va a un artefacto de `<P>` enlazado. El plan se revalida con el paso 5a de `aisy-plan-feature`. `git -C <W> diff --unified=0 HEAD -- <P>/plan.md` solo puede mostrar ese bloque.

El escritor prepara solo las rutas literales aprobadas y valida el árbol completo respecto del `HEAD` inicial, incluidos el bloque, los modos y los blobs. El resultado se confirma con D4 y el asunto `{tipo}: {id} {Txx} {título}`. `{título}` es el nombre de la tarea anterior a `:`. `{tipo}` es un prefijo de la convención del repositorio acorde al cambio, o `chore` si solo registra estado. El mensaje no incluye `#N`. Antes de avanzar, el escritor revisa el resultado en el commit y comprueba que `status --porcelain` esté vacío. Un fallo o un resultado `[blocked]` detiene el plan y conserva el worktree.

## Reanudación (T06)

Cada plan sigue este orden: importación, resultado pendiente de commit y, por último, el primer `[ ]` o `[blocked]` del `plan.md` de `<W>` según el orden del archivo.

| Caso | Observable | Acción |
|---|---|---|
| Resultado ya registrado | `status --porcelain` vacío. `git -C <W> log -1 -F --grep="{id} {Txx} " -- <P>/plan.md` localiza el commit y `git -C <W> show HEAD:<P>/plan.md` muestra el estado final | Continuar |
| Coherente pendiente de commit | Hay cambios. `diff -U0 HEAD -- <P>/plan.md` solo modifica el bloque del primer pendiente de `HEAD`, el bloque tiene `Evidence` válida o `Reason` y el plan valida | Reintentar el mismo commit sin despachar la tarea |
| Trabajo sin resultado | Hay cambios, pero `plan.md` es igual a `HEAD` | Ambiguo |
| Ambiguo | Cualquier otro caso: varios bloques o la cabecera modificados, `[x]` sin evidencia válida, conflictos (`UU`) o `HEAD` desacoplado | Detenerse y pedir revisión |

Un resultado coherente pendiente vuelve a pasar por la validación del árbol y el protocolo D4 con el mismo bloque, sin reenviar la tarea. Para una revisión se muestran `git -C <W> status --short` y el diff del plan. La persona reconcilia el estado antes de relanzar. El worker paralelo comunica la necesidad de revisión. Un `[blocked]` se reanuda con su `Reason` como contexto. Si es `@human`, se presentan de nuevo sus pasos.

## Finalización (T07)

| Situación de `<W>` | PR | Worktree |
|---|---|---|
| Plan completo según 004, `status --porcelain` vacío, push correcto y `git -C <W> rev-list --count @{u}..HEAD` igual a 0 | Crear, o reutilizar la de `gh pr list --head <branch>` | Retirar |
| `[blocked]` o pendientes, revisión o `@human` pendientes, o dependencia detenida | No | Conservar e informar la ruta y el motivo |
| Fallo de commit, push o PR | Ninguna o la existente | Conservar |
| `git worktree remove` rechaza la retirada (salida 128 con cambios o archivos sin seguimiento) | Sin cambios | Conservar y mostrar el mensaje de Git |

Título de la PR: `{prefijo}: {title}`. El prefijo pertenece a la convención vigente; en este repositorio es `release`, `feature`, `fix` o `chore`, y lo valida `pr-title-check.yml`. La base se elige según D8. El cuerpo incluye los lotes, la ruta del plan y `Refs #{issue}` si `issue` no es `null`. No se usan palabras de cierre, `gh issue close` ni `gh issue comment`, ni se busca `> GitHub: #N`: `aisy-clean-feature` cierra el issue. Antes de retirar se listan los ignorados con `git -C <W> status --porcelain --ignored`, porque Git los borra sin `--force` (comprobado). La rama no se borra.

Si un plan completo y limpio aún carece de publicación y PR verificadas, el siguiente arranque puede seleccionarlo solo para finalizar en su rama existente. El modo se comunica al worker. Antes de importar, recuperar o publicar, el escritor acredita de solo lectura el commit completo seleccionado, la rama y la limpieza del worktree. Si coinciden, pasa directamente a la entrega. Si hay cambios, conserva el worktree y se detiene.

## Reparto y verificación

| Tarea | Secciones |
|---|---|
| T02 | Selección, rama y dependencias. D5 y D6 |
| T03 | Importación |
| T04 | Roles, despacho y prompt del worker con la sección compartida |
| T05 | Contrato de informe, evaluación, edición del bloque y commit |
| T06 | Reanudación |
| T07 | Finalización |

T04 y T05 modifican el mismo paso 4 y el prompt del worker, por lo que se aplican en serie. Para T08: los hooks son comunes a todos los worktrees (`git rev-parse --git-path hooks` apunta al `.git` común), por lo que el hook que fuerza el fallo afecta a todos los worktrees del repositorio desechable.

Comprobado con git 2.52.0.windows.1 y `core.autocrlf=true` en un repositorio desechable: `ls-files -co --exclude-standard` y `-d`, `show-ref --verify --quiet` (0/1), `cat-file -e HEAD:<ruta>` (0/128), la igualdad por `hash-object` frente a `rev-parse HEAD:<ruta>` tras copiar con LF, `diff --cached --quiet` (1 con cambios) y `log -F --grep` por ID. Además: un commit rechazado por un hook `pre-commit` (salida 1) conserva el índice, `diff -U0 HEAD` muestra solo el bloque y el reintento confirma sin repetir el trabajo. `worktree remove` sin `--force` rechaza la retirada con cambios o archivos sin seguimiento (128) y borra los ignorados (0). `worktree add` falla con la rama activa en `<R>` o con una ruta existente (128), y con `-b` sobre una rama existente (255). `rev-list --count @{u}..HEAD` da 0 tras el push y 128 sin upstream. No se probaron `gh pr create` ni la base por defecto, porque no hay un remoto autorizado.

## Riesgos y cuestiones abiertas

1. Subagentes anidados. El worker paralelo despacha agentes de tarea. La documentación de Claude Code indica que un subagente no puede lanzar otros, aunque hay informes de cambios recientes. En Codex no se ha comprobado. D1 se mantiene igual, pero T04 y T09 deben verificarlo en ejecución real.
2. Evidencia validada por su forma. Un comando o resultado inventado pasaría el filtro. La revisión de T10 y los enlaces a `verification.md` lo mitigan.
3. La procedencia por asunto identifica el commit de protocolo junto con la identidad y los requisitos válidos de la copia confirmada. La comprobación de padre y árbol sigue siendo obligatoria al registrar resultados nuevos.
4. Planes ejecutados con la versión anterior (commits por lote sin `{id}`) piden una revisión en la primera reanudación.
5. 005 es un v0 cuya carpeta no está registrada en su worktree y ya no existe en `<R>`. Con la nueva skill sería "no acreditable" y además requiere migración, como indica la cabecera del plan.
6. La gramática 5a no prohíbe `Check` en `[x]`, así que se conserva. Si T08 o T10 interpretan lo contrario, se retirará al marcar `[x]`.
7. Una rama nueva parte de `HEAD` de `<R>`. No se detectan dependencias completas pero aún no integradas en esa base; se dejan fuera de 005.
