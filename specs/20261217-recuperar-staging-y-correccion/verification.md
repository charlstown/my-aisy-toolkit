# T01 · Reintento interactivo de staging

Ensayo manual del protocolo con Git 2.52.0.windows.1 y Python 3.14.2 en repositorios desechables bajo `%TEMP%`. Se usó un plan mínimo con T01. El guion temporal simuló al escritor en dos procesos (`python check.py first` y `python check.py resume`). No se ejecutó una sesión completa del orquestador.

## T01 · Reversión de progress.md entre sesiones

Ejecuté `python -` con dos procesos que simularon al escritor en un repositorio desechable de %TEMP% con Git real. El ensayo terminó con código 0. No se ejecutó el orquestador completo.

1. En la rama `sample`, el primer proceso guardó en `.git/pending.json` la aprobación de T01, el índice previo y el intento. El comando `git --literal-pathspecs -C <W> add -A -- plan.md progress.md` salió con 128. Un filtro de limpieza obligatorio de prueba recibió WinError 32 al intentar abrir un temporal para escritura exclusiva. Se guardó el diagnóstico y se retiró el filtro de prueba.
2. Entre procesos, repuse solo los bytes de `git show HEAD:progress.md`. El estado era ` M plan.md`. Al reanudar, coincidieron rama, base, índice previo y blob del plan. Había un solo intento de staging y ninguno de commit. El blob de progreso era `3ead881cfaa59e21a892201da7096e2a587a67e3`, igual al de HEAD y distinto del aprobado `25fe778f31ac63f0711cdd99e7ac802fd35ca2ea`.
3. El segundo proceso registró `REVIEW progress.md reverted` sin reconstruir la entrada, repetir el staging ni crear un commit. Antes y después de la decisión coincidieron las huellas SHA-256 de los archivos y del índice, además de las salidas de `git status --porcelain=v1 -uall`, `git ls-files --stage -z`, `git diff --raw --no-abbrev` y `git log --format="%H %P %T %s"`.

## T01 · Reanudación tras rechazo de pre-commit

En un repositorio desechable de `%TEMP%`, dos procesos de Python simularon al escritor con Git real y una tarea mínima. El aislamiento inicial impidió crear el repositorio (WinError 5). Con acceso autorizado a TEMP, el ensayo terminó con código 0.

El primer proceso preparó el plan y su entrada de progreso. Guardó atómicamente el intento en curso en `.git/pending.json` con el árbol validado `4cd40fc2012b325cd946422d33ce390bee23d1c1` y el asunto. Con índice temporal, `git commit -m "chore: 20261217-demo T01 demo"` devolvió 1. El hook contó una ejecución e imprimió `QA_reject`. Se persistieron el fallo, el código y el diagnóstico.

El segundo proceso leyó el registro y consultó `git log --format="%H %P %T %s" <base>..HEAD`. No había commits posteriores a `e02bd78a876e0379a968399ff5ae27baecefaa47`. Aunque `git write-tree` coincidía con el árbol aprobado, la decisión fue `REVIEW QA_reject children=0 index=approved`. Sin otro add ni commit, el contador siguió en uno. Coincidieron antes y después el estado porcelain, las entradas del índice, el diff sin preparar, el historial y las huellas SHA-256 de ambos archivos y del registro.

## Primer fallo y reanudación

En `%TEMP%\57e0a9bf-1d98-48ca-a7e0-9be327cedab4\sample` (W), el comando autorizado fue idéntico en ambos intentos.

```text
git --literal-pathspecs -C <W> add -A -- plan.md progress.md old z.txt
```

1. Se guardaron la aprobación, el índice previo y cada intento antes de invocar Git, y después su desenlace, por sustitución atómica de `.git/attempt.json`.
2. Git devolvió 128 y `fatal: z.txt: clean filter 'io' failed`. El filtro obligatorio intentó abrir para escritura un archivo temporal que el primer proceso mantenía abierto. Windows devolvió `WinError 32`. El bloqueo se liberó al cerrar el archivo. Esta inyección se produjo en el filtro, sin determinar la causa del incidente #88.
3. Tras el fallo y al releer el registro en el segundo proceso coincidieron rama, base, comando y estado aprobado. Se compararon `git status --porcelain=v1 -uall`, `git ls-files --stage`, `git diff --raw --no-abbrev`, SHA-256 de los archivos y `git log --format="%H %P %T %s"`.
4. El segundo intento salió con 0. Se contrastaron las cuatro rutas, blobs, modos y baja de `old` con el árbol de `git write-tree`. Se preparó un índice temporal con `git read-tree` y se confirmó ese árbol con el hook `pre-commit` activo. El hook se ejecutó una vez.
5. Se verificó un único commit nuevo en `sample`, con padre único, árbol y asunto esperados. El índice real produjo el mismo árbol, las huellas se conservaron y tanto el estado como el diff quedaron vacíos. Se retiró el registro tras verificarlo.

```text
199feafb83793fded7ab6b85782fc070847b5a82 eb62c53f5985ee79a89be77868c703841a0487be 15a684aff9c05e70bac1205c67234742e356634d fix: 20261217-sample T01 sample
```

## Controles de parada

En otra copia, tras el mismo fallo, se inyectó en el índice para `z.txt` el blob de `HEAD:old`. El cotejo rechazó la versión con un solo intento registrado. Las mediciones antes y después del rechazo fueron idénticas. En una segunda configuración del índice, el cotejo aceptó el blob y modo aprobados de `z.txt` junto con la baja de `old`. Solo se comprobó la admisibilidad de ese índice parcial.

Un ensayo preliminar quedó en curso al fallar la decodificación del diagnóstico y se conservó sin reintentar. La denegación del entorno, el segundo fallo y la salida desatendida se revisaron en las instrucciones, sin reproducirlos en Git. No hubo despachos ni rondas de juez en estos ensayos de T01.

# T02 · Recuperación de una corrección

Ejecuté un guion temporal con `python -` y Git 2.52.0.windows.1 en siete repositorios independientes con copias enlazadas bajo `%TEMP%\T02-sb4xi7wf`. Salió con código 0. El primer intento de preparar el entorno había fallado con WinError 5 antes de iniciar Git.

El guion simuló al escritor y la reanudación releyendo en el mismo proceso un JSON sustituido atómicamente en el directorio de `git rev-parse --absolute-git-dir`. Usó un plan mínimo, un inicio de ronda confirmado y un informe confirmado con dos hallazgos sobre `x`. La aprobación del primero modificaba `x` y eliminaba `old`. El comando autorizado fue `git --literal-pathspecs -C <W> add -A -- x old`.

| Interrupción | Resultado al reanudar | Commit verificado |
|---|---|---|
| Antes del staging | Un add y un commit | `879e4d05b7a5f794b61728cd2cda9d9092aed607` |
| Índice aprobado | Cero add adicionales y un commit | `38bce1720437bfe677fa491104acd444f93ba06d` |
| Commit creado con intento aún abierto | Historial y estado idénticos, sin duplicado | `42e982d93935e320858421fe211bef7c30648d0b` |

En cada éxito se compararon el informe y su blob, la rama, el árbol de `git write-tree`, las dos rutas, el blob y modo de `x` y la baja de `old`. Se usó un índice temporal para el commit. El historial mostró un único hijo de la base con asunto `fix: 20261217-sample batch 1 cycle 1 round 1 finding 1` y un único inicio de ronda. Las huellas de los archivos coincidieron con la aprobación, incluidos plan y progreso. El índice real produjo el árbol confirmado y el estado quedó limpio antes de retirar el registro.

## Paradas y límites

Se conservó el registro en los cuatro casos siguientes. El guion comparó antes y después de cada decisión `git status --porcelain=v1 -uall`, `git ls-files --stage`, `git diff --raw --no-abbrev`, SHA-256 de los archivos y `git log --format="%H %P %T %s"` sin detectar cambios.

- Faltaba el ordinal entre los dos hallazgos.
- Un hook real `pre-commit` imprimió `stopped` y salió con 1.
- Se simuló un intento en curso sin commit en el historial.
- Se inyectaron dos intentos fallidos en el registro. No se lanzó un tercero.

El guion no despachó agentes ni juez. La prioridad de recuperación, la ausencia de nuevos despachos y el mantenimiento del protocolo desatendido se revisaron en la skill. No se ejecutó el orquestador completo ni una revisión posterior.

# T03 · Reintento y seis paradas

El 17 de diciembre de 2026 comprobé manualmente los pasos 2b y 4d con Git 2.52.0.windows.1 y Python 3.14.2. Los siete recorridos válidos cumplieron las expectativas. El guion temporal representó las decisiones del escritor interactivo en procesos independientes. Git, los índices, el hook y el bloqueo de Windows fueron reales. La denegación de lanzamiento fue una política de prueba. No ejecuté el orquestador completo ni reproduje la causa original de #88.

## Reproducción

Usé repositorios independientes en `%TEMP%\qaT03-a6rmuqdv`. En `final` ejecuté lo siguiente.

```text
python qa.py first ok denylaunch generic persistent conflict edit wrong
python qa.py resume ok denylaunch
```

La política de denegación de Python permaneció activa durante el resto del primer proceso. Solo conté los dos primeros casos de ese directorio. Para aislar los otros cinco ejecuté estos comandos en `stops` con los mismos guiones y sin instalar esa política. Los tres procesos salieron con 0.

```text
python qa.py first generic persistent conflict edit wrong
python qa.py resume generic persistent conflict edit wrong
python qa.py reopen generic persistent conflict edit wrong
```

Para repetir en copias nuevas, ejecutar `first ok denylaunch` dejando la denegación en último lugar. Partir de la rama limpia `sample` con un plan mínimo de T01, `x`, `old` y la regla `z filter=io` en `.gitattributes`. Marcar T01 con evidencia, crear el progreso, cambiar `x` a `ok`, eliminar `old` y crear `z`. Guardar aprobación, rama, base, índice, directorio y argumentos en `.git/pending.json` mediante sustitución atómica, también antes y después de cada intento. Usar W como ruta absoluta de cada copia.

```text
git --literal-pathspecs -C <W> add -A -- plan.md progress.md old x z
```

El filtro obligatorio de limpieza de `z` intentó abrir para escritura con CreateFile un temporal mantenido abierto por el proceso padre. Windows devolvió `WinError 32` y Git salió con 128 y `fatal: z: clean filter 'io' failed`. Al cerrar el temporal se liberó el bloqueo. Git dejó el índice intacto. Para el caso parcial inyecté después únicamente el blob aprobado de `x` con `git update-index --cacheinfo 100644 <blob> x`.

## Resultado aprobado

En `final/ok` coincidieron el comando guardado, rama, base, huellas, blobs e índice parcial. El segundo proceso repitió los mismos argumentos y Git salió con 0. Comparé el árbol completo de `git write-tree` con la aprobación, las cinco rutas del diff contra la base, los modos 100644, la baja de `old` y ambos documentos preparados. Usé `GIT_INDEX_FILE` temporal para `git read-tree <árbol>` y `git commit -m "<asunto>"`. El hook pre-commit dejó una marca. Verifiqué un único hijo de la base, su árbol y asunto, la rama, el índice real, las huellas y el estado y diff vacíos antes de retirar el registro. El historial mostró lo siguiente.

```text
ae7540b7694c4ec2e2dfcee8d63ea26ee4a8311f 33c2c7ed62b50aef9cb27ba4e03a1389a022acc5 a6f3d552dd2aecd987709dd73105eb31a29ecdf1 fix: 20261217-sample T01 sample
```

## Paradas

En cada caso comparé al detectar el problema, al salir y al reabrir la rama, SHA-256 de cada archivo de trabajo y las salidas de `git status --porcelain=v1 -uall`, `git ls-files --stage -z`, `git diff --raw --no-abbrev` y `git log --format="%H %P %T %s"`. Las seis comparaciones conservaron el estado, incluida la anomalía inyectada, y el registro terminal. Ningún caso añadió commits.

| Caso | Variación y diagnóstico observado | Lanzamientos de add | Acción para revisión humana |
|---|---|---:|---|
| denylaunch | Un hook de auditoría de Python impidió crear el proceso con `QA policy denied launch` | 0 | Revisar autorización |
| generic | El filtro emitió solo `Permission denied` como causa, Git salió con 128 | 1 | Identificar la causa antes de actuar |
| persistent | Repetí el bloqueo al reanudar, dos salidas 128 con WinError 32. Al reabrir se imprimió `persistent segundo fallo 2 unchanged` | 2 | Investigar el bloqueo sin tercer intento |
| conflict | Inyecté etapas 2 y 3 de x mediante update-index --index-info. Se informó `conflicto` | 1 | Resolver el conflicto y validar |
| edit | Cambié x a concurrent tras el fallo. Se informó `cambio concurrente` | 1 | Conciliar la edición |
| wrong | Preparé en x el blob de HEAD:old conservando x aprobado en disco. Se informó `indice divergente` | 1 | Revisar la versión preparada |

Los ensayos preliminares se descartaron por restricciones de escritura en TEMP, diagnóstico genérico de open, comprobación de ruta del guion, codificación de consola, comparación incorrecta de argumentos de Windows y una aserción que omitía las dos altas tras el staging. Se ajustó solo el entorno de prueba y se usaron copias nuevas. No se detectó un defecto de producto en estos recorridos. La prueba manual no acredita que un agente autónomo tome las mismas decisiones.

# T04 · Continuidad de la corrección y límite desatendido

El 17 de diciembre de 2026 verifiqué los pasos 2b, 4 y 4e de implement-feature con Python 3.14.2 y Git 2.52.0.windows.1. Los seis escenarios manuales dieron el resultado previsto. Usé procesos independientes para representar sesiones del escritor y Git real en seis repositorios de %TEMP%\qaT04-ugml02c2. El guion temporal tomó las decisiones de la skill. Los cortes fueron puntos de salida controlados. No ejecuté el orquestador ni despaché agentes o juez. El historial acredita una sola ronda por repositorio. La ausencia de nuevos encargos se comprobó en el recorrido manual y en las instrucciones, sin medir un runtime autónomo.

## Reproducción de los cortes

Ejecuté en TEMP estos tres procesos, todos con salida 0. Para repetir desde cero se necesitan directorios nuevos y ajustar la comprobación de la raíz temporal del guion.

```text
python qa.py cut
python -u qa.py resume
python -u qa.py reopen
```

En la rama `20261217-sample` preparé un plan con T01 resuelta, una ronda iniciada y un veredicto confirmado CHANGES_REQUESTED con dos hallazgos sobre x. Para el primero cambié x de `sample` a `sample a` y eliminé old. Guardé la aprobación y los intentos mediante sustitución atómica de `.git/pending.json`. Al reanudar cotejé la rama, la base, la punta, el blob de requisitos, el inicio, el informe y su blob, lote, ciclo, ronda, ordinal y texto del hallazgo. El comando autorizado fue `git --literal-pathspecs -C <W> add -A -- x old`.

| Corte | add al reanudar | commit al reanudar | Único commit de corrección |
|---|---:|---:|---|
| pre, antes de preparar | 1 | 1 | `12104af52b915b47a95a779d27feb895cf38760e` |
| staged, índice completo | 0 | 1 | `df59ce61d81ee0f9da2abcefa6795d9d6595fd6c` |
| post, commit creado e intento abierto | 0 | 0 | `71f4b6cbbd1d27fd5774e5f86167ef4f5e500a90` |

Verifiqué con `git write-tree`, `git diff --name-status <base> <árbol>` y `git ls-tree` la baja de old y el blob de x con modo 100644 como únicos cambios. Para confirmar usé GIT_INDEX_FILE temporal con `git read-tree <árbol>` y `git commit -m "<asunto>"`. En cada éxito comprobé una ejecución de pre-commit, padre único igual al veredicto, árbol igual al índice real y asunto `fix: 20261217-sample batch 1 cycle 1 round 1 finding 1`. Plan y progreso quedaron intactos, con estado y diff limpios. Solo entonces retiré el registro. En post el resto de la instantánea quedó idéntico.

## Paradas para revisión

En resume y reopen los tres casos emitieron `REVIEW unchanged`. Comparé el registro, la traza del hook, la rama, SHA-256 de los archivos y las salidas de `git status --porcelain=v1 -uall`, `git ls-files --stage -z`, `git diff --raw --no-abbrev` y `git log --format="%H %P %T %s"` con el corte. No hubo cambios ni nuevos intentos.

| Caso | Causa inducida y resultado | Acción humana recomendada |
|---|---|---|
| ambiguous | Retiré ordinal, texto y asunto del registro. Dos hallazgos afectaban a x. No se preparó nada. | Reconstruir la atribución con el informe original. |
| hook | pre-commit imprimió `QA_reject` y salió con 1. Git devolvió 1 y conservó el índice preparado. | Revisar el rechazo antes de autorizar otra operación. |
| uncertain | Dejé un intento en curso con árbol y asunto, sin hijo del veredicto. | Aclarar el resultado del intento en el historial antes de continuar. |

## Selector desatendido

Desde la raíz del proyecto ejecuté el selector y lo repetí con `-v`.

```text
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_blocked_exits_3_reports_reason_and_stops
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_blocked_exits_3_reports_reason_and_stops -v
test_blocked_exits_3_reports_reason_and_stops (test_aisy_unattended.ValidFinalResultTests.test_blocked_exits_3_reports_reason_and_stops) ... ok
Ran 1 test in 1.740s
OK
```

El primer intento con `-v` bajo aislamiento falló en setUp al escribir empty.gitconfig con `PermissionError: [Errno 13] Permission denied` y en limpieza con `WinError 5`. Fue un problema de acceso a TEMP previo a las aserciones. Con acceso autorizado a TEMP pasaron ambas ejecuciones (1,534 s y 1,740 s). El método recorre claude y codex con respuestas simuladas y comprueba código 3 del ejecutor, un solo lanzamiento y el motivo visible `falta una decision humana`.
