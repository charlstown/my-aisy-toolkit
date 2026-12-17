# T05

**Resultado satisfactorio** el 17 de diciembre de 2026. Windows PowerShell, Python 3.14.2 y Git 2.52.0.windows.1. SHA-256 de `ai-toolkit/skills/implement-feature/SKILL.md` calculado con `Get-FileHash` igual a `3388587691A4E5DBF021C7CE3D6FB8D89DD6ACE3A0BEEB6608FE30CF7162B125`.

## Límite desatendido

```powershell
$env:PYTHONDONTWRITEBYTECODE=1
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_plan_in_main_checkout_or_outside_git_is_rejected
```

Primer intento en sandbox, `FAILED (errors=2)`. En el montaje, línea 158, apareció `PermissionError: [Errno 13] Permission denied` al escribir `empty.gitconfig` en el temporal recién creado. La limpieza dio `[WinError 5] Acceso denegado`. Fallo de permisos del entorno antes de las aserciones. Al repetir el mismo selector con permisos fuera del sandbox se obtuvo salida 0, `Ran 1 test in 1.480s`, `OK`. Los dos subcasos exigen código 2, última línea del error con `--plan` y cero lanzamientos para copia principal y carpeta sin repositorio. Si se reproduce, verificar acceso al temporal desde el proceso de prueba y repetir con permisos suficientes.

## Ejecución interactiva

Ejecuté las instrucciones de la skill en esta sesión de Codex. Usé subagentes nativos generales con roles de tarea y un subagente independiente que leyó y aplicó `ai-toolkit/agents/codex/judge.toml`. La interfaz de despacho no ofrece selector de perfil. La reanudación fue una nueva entrada al paso 0a en la misma conversación, con procesos nuevos y relectura de disco. No se probó reiniciar Codex. Las decisiones estaban preautorizadas.

Para reproducir, usar un temporal independiente como `%TEMP%\qa81-7dc5`. En `libre`, preparar dos planes v1 en `specs/<id>/plan.md`, con rama igual al ID, requisitos adyacentes, un lote y `Batch review: required`. El primero, `20261217-dos`, tiene dos tareas independientes de escritura ASCII sin salto. El segundo, `20261217-fin`, declara `depends_on: [20261217-dos]`. Una primera preparación en `local` se descartó antes del despacho porque PowerShell sustituyó los separadores por `?`. Repetí con `$OutputEncoding=[Text.UTF8Encoding]::new()` y comprobé los separadores en disco.

1. En `libre`, `git rev-parse --is-inside-work-tree` devolvió 128 y `fatal: not a git repository (or any of the parent directories): .git`. Con Python comprobé `Path.cwd()`, sus ancestros hasta la raíz, entradas ocultas mediante `iterdir()`, enlaces, uniones, indicadores de repositorio bare y `GIT_DIR`. Ocho niveles accesibles y sin indicios. Antes del descubrimiento y del primer despacho avisé en el chat de que faltaban observabilidad local y paralelización mediante worktrees y de que ejecutaría en serie. Al cierre `Path('.aisy').exists()` devolvió `False`.
2. Tras T01 guardé plan, progreso e inventario. Reinicié la selección de entorno con `$py=(Get-Command python).Source` y `$env:PATH=''` en el proceso, invocando Python por ruta absoluta. `shutil.which('git')` devolvió `None`. Repetí la inspección y el aviso. El plan mostraba T01 completada y T02 pendiente. La comparación con la instantánea de T01 devolvió `disco coincide True`. Solo entonces registré el inicio de T02 y la despaché.
3. Tras el primer PASS comprobé otra vez la identidad, las evidencias, los archivos y el registro de inicio de ronda. Guardé una copia en `diverge` antes de iniciar el dependiente. En `libre` se ejecutó el dependiente y recibió su propio PASS.

| Despacho nativo | Inicio registrado | Resultado registrado | Archivo | Bytes |
|---|---|---|---|---|
| /root/uno | 01:45:05.951 | 01:45:32.467 | uno.txt | 75-6E-6F |
| /root/dos | 01:45:42.416 | 01:46:07.896 | dos.txt | 64-6F-73 |
| /root/fin | 01:46:49.234 | 01:47:15.572 | fin.txt | 66-69-6E |

Los agentes ejecutaron `[BitConverter]::ToString((Get-Content -Encoding Byte -Raw uno.txt))` con el nombre correspondiente. Verifiqué cada salida con `Path.read_bytes()`. El primer cierre fue a las 01:46:42.592, con 2/2 tareas. El segundo fue a las 01:47:46.922, con 1/1. Cero descartes, pendientes o bloqueos en la ruta válida. El estado final leído fue `[b'dos', b'fin', b'uno']`.

## Evidencia de revisión

Inventarios ordenados de rutas, modos con tipo y SHA-256 de archivos, excluido el progreso del plan activo. Guardé copias externas al directorio de trabajo, comprobadas por digest en cada transición. El juez comparó las versiones reales. Registré cada inicio como `in_progress` y comprobé su integridad antes de incorporar el dictamen. Ambos informes empezaron por `VERDICT: PASS`, lote 1, ciclo 1, ronda 1.

| Plan | Base | Punta | Requisitos |
|---|---|---|---|
| 20261217-dos | `c556e18799ff123d00d101bea75e367188713447401d2e7d9d7b92da74994bad` | `54a48ca86342debe36e6d023ba38ffdb81100d37e4b70665a715c0e2ba4afda0` | `fa31efd9f97165a850594a5c4e5f0ed2ccb094e4084f53e1a2a2a7f0dc02b1c6` |
| 20261217-fin | `a68eb5698ef3a7c1e7ad947cc2d518d85a203f2aac47fbeaf14d8141033b2b46` | `3b5de281007b5239b256ee8d8cc49b6dfeb85c3e1b8ddcaec624f1ca1e9c2985` | `953d677f19bd54c13797c533ec9ed4d4828c49eab8dd068382b4ed8d5d405a7d` |

## Paradas esperadas

- **Divergencia**. En la copia verificada `diverge` ejecuté `Path('uno.txt').write_bytes(b'UNO')` y reanudé sin Git en PATH. Tras el aviso y la relectura obtuve `disco coincide False`. Solo cambió `uno.txt`, de SHA-256 `bf0ec3694e122e067d9964a38ec7d8415781df4b24f442ad767b4621fb98f8c5` a `623e7bd038ba0758dfb131ca1c55207cc222320d0542e73af115b8c2a74d59ba`. Detuve la ejecución para revisión sin reutilizar el PASS. Verifiqué progreso idéntico al aprobado, bytes `UNO` y `dos`, dependiente pendiente y ausencia de `fin.txt` y de su progreso. Ningún redespacho. En un caso real se debe revisar el cambio antes de continuar.
- **Ancestro con repositorio**. Preparé `git init -q "$env:TEMP\qa81-7dc5\padre"` y entré en `padre\hija` con PATH vacío. La búsqueda de Git devolvió `None`. El listado dio `hija False` y `padre True` para la presencia de `.git`. Detuve ese escenario antes de descubrir planes o despachar tareas. Para continuar allí habría que restablecer Git y verificar el repositorio.

Sin defectos de producto observados en T05. Los escenarios de copia actual y aislamiento con Git quedan fuera de esta tarea.

# T06

**Cinco escenarios satisfactorios** para FR-004, SC-002 y SC-003 el 17 de diciembre de 2026. Git 2.52.0.windows.1 en Windows. Confirmé con Get-FileHash el mismo SHA-256 de la skill que en T05. Leí requirements.md. La carpeta no contenía design.md.

Ejecuté la skill interactiva como orquestador en Codex, con las decisiones del ensayo preautorizadas. Usé PowerShell y Python para invocar Git real, comparar archivos y registrar los resultados. La herramienta nativa de subagentes no ofrece selector de perfil. Despaché agentes generales separados para T01 y T02 en cada entorno y dos jueces independientes que leyeron y aplicaron ai-toolkit/agents/codex/judge.toml. No lancé otro asistente por CLI.

## Preparación y reproducción

En cada directorio independiente de `%TEMP%\t06-81b7`, partir de `git init -b main`, ignorar `.worktrees/`, incluir `ajeno` con contenido `base` y dos planes v1 en specs. Registrar la base y ejecutar `git branch 20261217-dos`. Para reproducir con los archivos exactos se puede extraer el árbol de main de actual2. Seleccionar solo 20261217-dos, sin dependencias, un lote con dos tareas de escritura ASCII sin salto. Dejar pendiente 20261217-fin, que depende del primero.

Antes del descubrimiento ejecuté `git rev-parse --is-inside-work-tree`, `git rev-parse --show-toplevel` y `git worktree list --porcelain`. Verifiqué la referencia local y los archivos del plan. Advertí antes de cambiar nada en las copias actuales que se pierde aislamiento y que se afectan rama, archivos, índice y commits. Para las repeticiones mantuve el mismo aviso y selección.

Comparé antes y después la rama simbólica, HEAD, registros de worktrees, `git --no-optional-locks status --porcelain=v1 -z --untracked-files=all`, `git ls-files -s` y SHA-256 de archivos fuera de los metadatos Git. Inspeccioné también los diffs de índice y disco y las entradas sin fusionar.

| Caso | Entrada y operación | Resultado observado |
|---|---|---|
| actual2 | Copia actual explícita, main limpia en 75ce711. Ejecuté `git switch --no-guess --no-overwrite-ignore 20261217-dos` | 1 → 1 worktree. Misma carpeta, rama declarada, HEAD 136b7b4 limpio. Ambos archivos en la raíz. |
| sucia | Copia actual, preparar `ajeno` con `indice`, sobrescribir con `disco` y crear `extra` con `otro` | Parada previa al cambio. Main 918e4c2, 1 → 1. Se conservaron `MM ajeno`, `?? extra` y los tres valores. |
| ocupada | Copia actual, ocupar antes la rama con `git worktree add .worktrees/20261217-dos 20261217-dos` | Parada al verificar el registro. Main 918e4c2 limpia, 2 → 2. Rama de destino en su ruta original. |
| aislada2 | Sin petición expresa, main limpia en b0fc86a. Ejecuté el mismo worktree add como paso de la skill | 1 → 2. Main intacta, sin resultados en su raíz. Ambos archivos en .worktrees/20261217-dos, HEAD 2eb7d75 limpio. |
| fallo | Sin petición expresa, crear antes .worktrees/20261217-dos/testigo con contenido conservar. Ejecutar el mismo worktree add | Código 128, `fatal: '.worktrees/20261217-dos' already exists`. Main 4a7e27b limpia, 1 → 1. Testigo intacto. |

Las tres paradas fueron esperadas. Las instantáneas coinciden íntegramente y no hubo despachos en esos casos. Para continuar en un caso real, resolver los cambios ajenos, liberar la rama o aclarar la ocupación de la ruta según corresponda y repetir la selección.

## Tareas y revisión

En cada ejecución positiva verifiqué T01 antes de despachar T02. Los agentes comprobaron con BitConverter los tres bytes de cada archivo. Confirmé con Python `Path("uno.txt").read_bytes().hex()` igual a `554e4f` y `Path("dos.txt").read_bytes().hex()` igual a `444f53`. Para cada commit comprobé rutas literales, modos, blobs y árbol con git write-tree, usé un índice temporal para read-tree y commit, y comprobé padre, árbol, asunto y limpieza. El historial de `git log --oneline --name-only main..HEAD` en la rama del plan dio lo siguiente.

| Carpeta | Base | Adopción | T01 | Punta T02 | Inicio ronda 1 | Dictamen registrado |
|---|---|---|---|---|---|---|
| actual2 | 75ce711 | dc4b475 | fadbb70 | 771a5d6 | 6a21205 | PASS 136b7b4 |
| aislada2 | b0fc86a | d08cdf6 | 7b50b9d | bd8c9b9 | 718823a | PASS 2eb7d75 |

Ambos jueces devolvieron `VERDICT: PASS` para T01 y T02. Usaron `git cat-file blob 7e3915b4cf5a866b470d6fe5300727f9b6c8a324` y `git diff --no-ext-diff --binary --full-index <base> <punta> -- . ":(top,literal,exclude)specs/20261217-dos/progress.md"`. Verifiqué que solo cambió progress.md entre cada punta y el cierre.

**Incidencia del ensayo.** Descarté las primeras ejecuciones en actual y aislada. Mi auxiliar de registro separaba tareas por línea vacía y colocó Evidence de T01 bajo T02 cuando los bloques eran contiguos. Repetí desde bases limpias delimitando por inicio de tarea y comprobando la posición de cada evidencia. Los jueces confirmaron la atribución. No observé defectos de producto en los casos de T06.

**Límites.** Los repositorios desechables carecen de remoto según `git remote`. Se conservaron las carpetas. No se probó publicación, PR ni conservación posterior a publicar. En los cinco casos iniciales se usó una rama existente y el fallo se provocó por ruta ocupada. No se ejercitaron permisos denegados ni base incierta.

## Sexto escenario · Rama nueva desde una base sin el plan

**PASS** en la prueba de preparación e importación con Python y Git real en `%TEMP%\t06-import-87vxt9a2\repo`. No se despacharon tareas en esta comprobación.

1. Inicié el repositorio con `git init -b origen` y fijé `main` en la base `a79fa227`, que solo contenía `base`. En `origen` registré `solo-origen` y tres archivos bajo `specs/20261217-dos` en `4b4dfaf2`. Guardé fuera del repositorio los bytes de `plan.md`, `requirements.md` y `datos/a b.bin` (256 bytes). Contrasté los hashes con el commit de origen y conservé el listado de `git ls-tree -r -z`.
2. Desde la copia limpia ejecuté `git switch --no-overwrite-ignore -c 20261217-dos a79fa227f9378869fa3ea08680ea22c7edc658c4`. Comprobé la rama simbólica, HEAD, la referencia de origen intacta y la desaparición de la carpeta del plan y de `solo-origen`. Verifiqué las rutas y creé los tres archivos desde la instantánea con apertura exclusiva. Los bytes y blobs coincidieron.
3. Tras `git add -A -- specs/20261217-dos` y `git write-tree`, el diff respecto de la base contenía solo esas tres rutas. El listado del árbol coincidió con el de origen en rutas, blobs y modos (100644). Cargué el árbol validado con `git read-tree` en un índice temporal y registré `chore: 20261217-dos import 20261217-dos`.

El commit `839485ef` tuvo como único padre `a79fa227` y su árbol `fb03e95ad6016c650758966934c8027f44727fee` coincidió con el aprobado y el índice real. Volví a verificar los tres archivos, el asunto, la rama y el estado limpio. El recuento de `git worktree list --porcelain` dio `PASS 1 1` en la misma carpeta, sin worktrees adicionales.

## Séptimo escenario · Rama existente y libre sin el plan

**PASS** en preparación e importación con Python y Git real en `%TEMP%\t06-existing-z65wyipq\repo`. El sandbox denegó crear la subcarpeta del repositorio en el primer intento. Repetí fuera del sandbox en un temporal independiente. No se despacharon tareas.

1. Desde la base común `27784fc0`, registré el archivo `destino` en la rama `20261217-dos` (`53bcc054`) y, en `origen` (`b97876a5`), `solo-origen` y los tres archivos del sexto escenario. Con la copia limpia y un único worktree, comprobé la punta de destino y la ausencia de `specs/20261217-dos` en su árbol. Guardé los bytes fuera del repositorio y contrasté sus hashes con el commit de origen.
2. Ejecuté `git switch --no-guess --no-overwrite-ignore 20261217-dos`. Verifiqué la rama, HEAD, la referencia de origen intacta, el índice sin conflictos y la desaparición de `specs` y `solo-origen`. Comprobé la ausencia de colisiones, incluidos los ignorados, y las rutas resueltas antes de recrear los archivos con apertura exclusiva desde la instantánea.
3. Tras `git add -A -- specs/20261217-dos` y `git write-tree`, el diff respecto de `53bcc054` contenía solo `plan.md`, `requirements.md` y `datos/a b.bin` bajo la carpeta del plan. El listado de `git ls-tree -r -z` coincidió con el de origen en rutas, blobs y modos (100644). Registré el árbol validado mediante un índice temporal cargado con `git read-tree`.

El commit `ffe2ffda` tuvo como único padre `53bcc054` según `git log -1 --format=%P`. Su árbol `e4b3828e1724f8bae0803260e2cb29647b4b6cda` coincidió con el aprobado y el índice real. Verifiqué el asunto, la rama activa, el estado limpio, los bytes de los tres archivos y la conservación de `destino`. La lista de rutas de `git worktree list --porcelain` se mantuvo idéntica (1 → 1, cero worktrees adicionales).

## Octavo escenario · Dos planes registrados solo en origen

**PASS** con Python y Git en `%TEMP%\t06-pair-_ch1xdhz\repo`. El ensayo ejecutó directamente la tarea de cada plan. No incluyó despacho de subagentes, revisión ni publicación.

Antes del primer cambio guardé fuera del repositorio ambas carpetas de `origen` (`2a44cd87`). Verifiqué por ID y rama los bytes de `plan.md`, `requirements.md` y `datos/a b.bin` contra los blobs de `git ls-tree -rz` mediante `git hash-object`. Ambas ramas partían de `b598d25c`, sin planes.

1. `git switch --no-overwrite-ignore -c 20261217-uno b598d25c` retiró ambas carpetas. Importé solo la primera desde su instantánea (`06dfb275`) y ejecuté T01 para copiar su binario a `20261217-uno.bin` (`511e5ca9`).
2. `git switch --no-guess --no-overwrite-ignore 20261217-dos` activó la rama existente. La segunda carpeta seguía ausente. Recuperé sus tres archivos desde la instantánea inicial (`b9853d47`) y ejecuté T01 para crear `20261217-dos.bin` (`6fd7a152`).

En cada paso revalidé `refs/heads/origen` y los blobs guardados, comprobé la rama con `git symbolic-ref --short HEAD` y contrasté rutas, modos y blobs importados con el árbol original. Cada resultado de 257 bytes coincidió con su propio blob de origen. Ninguna rama contenía la carpeta ni el resultado de la otra. `git status --porcelain` quedó vacío y `git worktree list --porcelain` dio 1 → 1 → 1, sin worktrees adicionales.
