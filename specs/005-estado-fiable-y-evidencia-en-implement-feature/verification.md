# Verificación 005/T08 · Persistencia y reanudación

Fecha 2026-12-10 · Primera revisión en `1c5168f` · Retest de D1 **PASS** · **COMPLETED** en el alcance disponible

## Resultados

| Recorrido | Evidencia y resultado |
|---|---|
| Importación normal | En un repositorio Git desechable, el plan declaró `feature/persist-fixture` aunque la carpeta se llamaba `historical-fixture`. Tras crear el worktree heredando la carpeta, la copia del árbol principal tenía un archivo modificado, un archivo sin seguimiento con espacios, un archivo borrado y un ignorado. La selección mediante `ls-files -z -co --exclude-standard` menos `ls-files -z -d` y la comparación por `hash-object --path` dieron los tres archivos correctos. Los blobs de `HEAD` tras importar coincidieron con el origen en el caso sin cambios concurrentes. |
| Copia divergente y escritor | Un segundo worktree tenía una copia sin el commit de importación y contenido divergente. `git diff --no-index --stat` devolvió 1. Se conservaron sus archivos y los hashes y el estado del origen. La revisión de la skill confirmó que la ruta secuencial tiene un escritor y que en la ruta paralela el coordinador se limita a recopilar resultados. |
| Informe insuficiente | Un informe sintético con `STATUS: COMPLETED` y sin evidencia deja pendiente T01 y el índice intacto. Un informe corregido con un resultado identificable reutiliza el archivo que ya se había escrito para la tarea. Los escenarios aplican a mano las reglas de la skill. |
| Fallo y reanudación | Un hook local en el repositorio desechable, con el intérprete Python del equipo, emitió `AISY005_HOOK_ACTIVE` y terminó con salida 1, sin mover `HEAD`. La prueba del bucle también reprodujo un rechazo Git por identidad vacía (128) y verificó que el índice binario, el resultado y el `HEAD` previo se mantenían. Tras corregir el motivo, un commit confirmó el resultado de T01 sin repetir el trabajo ni editar de nuevo su bloque. |
| Orden y confirmación | `git show HEAD:<ruta>/plan.md` y `git log -2 --format=%s` mostraron commits separados para T01 y T02. El oráculo ignoró la casilla de duda y encontró T02 `[blocked]` al reanudar, con su motivo. El segundo resultado solo se registró después de aportar una confirmación humana hipotética para el fixture. |
| Conservación del worktree | `git status --porcelain=v1 --ignored --untracked-files=all` detectó un archivo ignorado. Con un archivo sin seguimiento, `git worktree remove` sin `--force` devolvió 128 y dejó el directorio, el archivo y la rama registrados. |
| Higiene | `git diff --check f3da28b..HEAD` y `git diff --check` devolvieron 0. |

## D1 · El commit de importación puede incluir bytes que no se validaron

Step 2b comprueba el contenido copiado, lo prepara con `git add -A -- <P>` y ejecuta `git commit -m "<mensaje>" -- <P>`. El pathspec al final hace que Git tome el contenido actual de los archivos del worktree al hacer el commit.

En un worktree desechable, se preparó el blob `0e2fc7941a2966df8d2ca853b887317d30f6f9e4` de `requirements.md`. Después del stage se cambió la copia de trabajo sin volver a prepararla. El commit con pathspec devolvió 0 y registró el blob nuevo `59b2e0d22339796e739c38d41319f674e7bede61`. La verificación posterior de `HEAD` reveló la diferencia después de haber registrado el contenido ajeno.

La corrección propuesta es comprobar que el índice solo tiene cambios del plan y que su árbol para el plan coincide con la instantánea, y confirmar el índice con `git commit -m "<mensaje>"`. Si hay archivos preparados ajenos o una diferencia inesperada, detenerse y conservar ambos árboles. En la variante sin pathspec, el commit registró exactamente el blob preparado `d822e8449f290f3747ad7b10473d4d51509c00f7` y conservó la edición posterior como cambio sin preparar.

### Retest D1

La corrección comprueba el índice real y traslada el árbol validado a un índice temporal con `GIT_INDEX_FILE` local al proceso. El commit prescinde de pathspec. Repetí los cambios concurrentes con Git real en un segundo repositorio desechable y un worktree vinculado:

- Si un archivo ajeno ya estaba preparado, el preflight por rutas lo detectó. El fixture conservó el índice y el commit previo.
- Si el índice real cambió antes de la última comparación, `git write-tree` devolvió un árbol distinto al validado. La prueba conservó `HEAD` y el índice temporal.
- Si se prepararon cambios al plan y a un archivo ajeno después de la última comparación, el commit desde el índice temporal solo registró el árbol validado `494e5f80e47ce460c7d029544aa23cc948c48435` y el padre esperado. El hook normal emitió su marcador. El índice real conservó el árbol concurrente `835c31b8654f078fa1dec3b1106c2cd3bfae32b8` y ambos archivos de trabajo mantuvieron sus bytes. La regla posterior al commit exige detener el despacho en ese estado.

La lectura de Step 2b confirmó que las instrucciones cubren la separación de índices, las comprobaciones de padre y árbol, la conservación de los cambios y la retirada del índice temporal. `git diff --check` devolvió 0 tras el retest.

## Verificación 005/T09 · Dependencias, despacho y entrega

Revisión de la skill con los cambios de T08 integrados en `ecd6763`. **COMPLETED** en el alcance disponible.

| Recorrido | Evidencia y resultado |
|---|---|
| Dependencias | Los fixtures v1 incluyeron una referencia ausente, una dependencia en `[blocked]`, un ciclo de dos planes, un dependiente adicional del ciclo y un plan independiente. El oráculo dejó en espera a los afectados y habilitó el independiente. Para un requisito con todas sus casillas completadas solo en disco, `git show HEAD:<ruta>/plan.md` aún mostró T01 pendiente y `git diff --quiet HEAD -- <ruta>` devolvió 1. El resultado sin commit queda fuera de las dependencias completas. |
| Rama y contexto | `git worktree add`, `symbolic-ref` y `worktree list --porcelain` confirmaron `feature/qa-deliverable` como rama del plan guardado en `specs/20261210-independent/`. El oráculo extrajo el encabezado v1, el preámbulo, el lote y T02 con su `Reason`. Excluyó los bloques T01 y T03. La ruta absoluta de requisitos quedó dentro del worktree asignado. |
| Publicación Git | Un repositorio bare en la misma carpeta temporal fue el único remoto del fixture. `git push --set-upstream fixture-only refs/heads/feature/qa-deliverable:refs/heads/feature/qa-deliverable` devolvió 0. `rev-list --count "@{u}..HEAD"` devolvió 0 y `ls-remote --exit-code` mostró exactamente el SHA de `HEAD`. La rama `main` del bare no se movió. |
| Contrato de PR | La lectura de Step 5b confirmó destino y ramas explícitas, cuerpo con `Refs #42` para el issue sintético, inspección de `closingIssuesReferences` y ausencia de comandos de cierre. El parser local de `gh 2.92.0` reconoció los campos JSON usados al listar una PR. La prueba no abrió ni modificó PRs o issues. |

La tabla de Step 1 ordena la espera por una dependencia seleccionada e incompleta antes del caso `[blocked]`. Si se seleccionó la dependencia bloqueada para reanudarla, ambas filas pueden aplicar inicialmente. La espera y la relectura mantienen al dependiente sin iniciar hasta que se acredite la finalización. Queda para T10 hacer explícita la precedencia del bloqueo en la tabla. `git diff --check` devolvió 0.

## Límites

Se ejecutaron comandos Git reales en repositorios y worktrees desechables. La selección, el contexto, el contrato de informes y la confirmación humana se aplicaron mediante un oráculo explícito sobre fixtures. La publicación se comprobó contra un remoto Git local exclusivamente. Sigue sin verificarse en una sesión integral de Claude Code o Codex el despacho anidado, ni la apertura de una PR en un repositorio remoto autorizado y el estado posterior de su issue de prueba.
