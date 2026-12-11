# Verificación · T08

Plan 004, tarea T08. Los recorridos son simulaciones guiadas por el texto de las skills, ejecutadas con un oráculo en Python y un repositorio Git desechable. No son ejecuciones reales de Claude Code ni de Codex.

## Entorno y límites

- Versiones: git 2.52.0.windows.1, Python 3.14.2, Windows PowerShell 5.1.26100.10248, `claude` 2.1.341 (Claude Code), `codex-cli` 0.175.0. Los dos CLI solo se invocaron con `--version`; no se lanzó ninguna sesión.
- Oráculo y fixtures (fuera del repo): `C:\Users\carlo\AppData\Local\Temp\claude\s\714356139349\scratchpad\t08\` (`oracle.py`, `run_a.py` a `run_d.py`, `repo/`). Implementa la gramática del README (frontmatter, regex de lote, tarea y sublínea, reglas de estado, unicidad, `Txx` fuera de lote, límites), la completitud de `clean-feature`, la proyección JSONL y las reglas de ID del paso 3 de `specify-feature`.
- No se pudo ejecutar de verdad: el `planner` nativo (no existe en `ai-toolkit/agents/`), las preguntas interactivas (autorización, confirmaciones), la edición real hecha por el modelo siguiendo `clarify`, y ningún recorrido en Codex. Las comprobaciones sobre texto de skills son búsquedas literales, no pruebas de comportamiento del modelo.
- Interpretaciones del oráculo donde el contrato no es explícito: el preámbulo son los caracteres entre el frontmatter y el primer lote; un `##` que no es lote cierra el lote vigente (un `Txx` bajo `## Dudas` cuenta como fuera de lote); una línea en blanco corta la contigüidad de las sublíneas.

## Creación con colisión y referencias

Comando: `python -I run_b.py` (secciones S1 y S2). Resultado: PASS.

- Mismo título y fecha tres veces: `20261210-contrato-de-plan`, `-2`, `-3`.
- Límite de 40: el slug largo se recorta a 31 y sin guion final; dos títulos con el mismo prefijo recortado dan `…-personaliz` (40) y `…-personal-2` (40); sufijo `-10` recorta el slug a 28; título vacío da `feature`; un ID de rama o plan ocupado fuerza `-2`.
- Carpeta, `Feature Branch:` e ID coinciden; `Source Issue:` y `Roadmap Item:` van en ese orden y se omiten cuando no hay referencia.
- Coincidencia por `Roadmap Item:` o por issue canónico reutiliza la feature existente; referencias a features distintas se detectan. La comprobación de "ambigüedad" de la primera variante era débil; la segunda variante (referencias a dos features distintos) sí es discriminante.
- Frontmatter del plan derivado (paso 1 de `plan-feature`): `issue: 42`, `roadmap: F1.2`, `branch` e `id` iguales a los de la carpeta; sin issue ni roadmap da `null`; un `#99` en prosa no es identidad; ante un plan previo discrepante prevalecen los requisitos.
- Limitación: los acentos del título (`Instalación`) no están definidos en el paso 3; el oráculo transliteró a `instalacion`. Ver [Defectos y observaciones](#defectos-y-observaciones).

## Rechazo de entrada mal formada

Comando: `python -I run_a.py`. Resultado: PASS (28 de 28).

- El plan canónico del README valida sin errores. `[X]` se normaliza a `[x]`.
- 25 mutaciones del canónico se rechazan: tarea sin `·`, `T4`, estado `[~]`, descripción sin `: `, `[x]` sin `Evidence`, `[blocked]` y `[-]` sin `Reason`, `Txx` duplicado, `Txx` antes del primer lote y bajo `## Dudas`, preámbulo de 8.129 caracteres, tarea `T100` y 100 tareas, lotes saltados, `Evidence` repetida, `Evidence` en `[ ]`, `id` inválido o de más de 40, contador en el frontmatter, campo ausente, `roadmap` inválido, descripción de 501, nombre de 81, `Reason` de 301, y falta de frontmatter.
- Una duda (`- [ ] Doubt: ...`) no cuenta como tarea.

## Proyección JSONL y plan canónico

Comando: `python -I run_a.py` (el bloque `jsonl` se extrae del README). Resultado: PASS.

- Las 5 líneas JSONL del README coinciden byte a byte con las derivadas del plan canónico (`total=4`, `done=1`, `dropped=1`, `blocked=1`, `pending=1`, `complete=false`). El ejemplo cumple su propia gramática.

## Preservación al regenerar con plan-feature

Comando: `python -I run_b.py` (sección S5). Resultado: PASS.

- v1 con progreso o v0 con casilla marcada: se conserva y se remite a `aisy-clarify`; `aisy_plan: 2` se omite con aviso; un v1 solo con `[ ]` es regenerable.
- Hash SHA-256 (12 primeros caracteres) antes y después idéntico para los tres planes (`3cb596e6a9eb`, `5c31b65d3a2e`, `39c39da16620`).
- El texto de `ai-toolkit/skills/plan-feature/SKILL.md` líneas 45 y 46 exige conservar y remitir a `aisy-clarify` en ambos casos.
- Limitación: el hash comprueba el modelo de decisión del oráculo, no que un modelo real obedezca el texto.

## Edición protegida con clarify

Comando: `python -I run_b.py` (sección S3). Resultado: PASS.

- Plan de estados mezclados (`[x]`, `[blocked]`, `[ ]`, `[-]`, una duda) en un commit previo. Edición simulada según 1p: aclarar la `[blocked]` T02 sin cambiar su estado ni su `Reason`, añadir T06 (máximo T05 más uno) y una duda `- [ ] Doubt:` bajo `## Dudas`.
- `git diff --stat`: 1 archivo, 3 inserciones, 1 borrado. El diff no toca `id`, ningún otro `Txx` ni el bloque `[x]` con su `Evidence`.
- El comprobador de invariantes detecta en pruebas negativas: desbloqueo sin petición, `Evidence` alterada, renumeración y alta con ID que no es máximo más uno. Acepta la baja `[-]` con `Reason` y el desbloqueo explícitos.
- Caso `T99`: un plan de 99 tareas valida; añadir `T100` lo invalida. `ai-toolkit/skills/clarify/SKILL.md` línea 135 exige avisar del límite antes de añadir, proponer otro plan con `depends_on` y no tocar los IDs existentes.

## Migración de un plan v0

Comando: `python -I run_b.py` (sección S4) y `python -I run_d.py`. Resultado: PASS para el fixture sintético; hallazgo con los planes reales (ver [Defectos y observaciones](#defectos-y-observaciones)).

- Sin autorización: no se escribe nada (`git status --porcelain` vacío).
- Con autorización y evidencia faltante en la `[x]`: se detiene, se declara la migración no terminada y el v0 queda intacto.
- Un cambio concurrente entre lectura y reemplazo se detecta y se conserva el v0.
- Con la evidencia aportada: el v1 valida; `id` `20261105-demo-plan` (fecha de creación de los requisitos); la ruta histórica `specs/001-demo/` y la rama `001-demo` se conservan; `issue` 9 y `roadmap` F1.1 derivados; estados, orden, agentes y descripciones iguales; `T01` a `T03` por orden de lectura; `Evidence` conservada.
- Con los planes reales 001 y 003 (`git show 15af53f:...`) se convirtieron las casillas con IDs y evidencia ficticia: 5 de 8 y 7 de 9 descripciones superan los 500 caracteres (máximo 1.193), por lo que el v1 no valida.

## Condición de cierre

Comando: `python -I run_c.py`. Resultado: PASS.

- Plan vacío (solo una duda): incompleto (vacío). Con una `[blocked]`: incompleto (bloqueado). Con `[x]`, `[-]`, `[X]` y una duda sin `Txx`: completo (3 tareas, 2 hechas, 1 retirada). Con una `[ ]`: incompleto (pendiente). `aisy_plan: 2`: omitido. v0: cada casilla cuenta como tarea.
- En el filtro simulado solo el plan completo es elegible y las carpetas incompletas quedan intactas (`git status` limpio).
- `ai-toolkit/skills/clean-feature/SKILL.md` líneas 38 y 40 coinciden con la regla. No se ejercitaron los pasos 2 a 8 de la skill (cierre del issue, borrado de carpeta), solo el filtro del paso 0.

## Precedencia de lectura

Comando: `python -I run_c.py` (usa `git worktree add`, `git worktree list --porcelain`, `git show feature/x:specs/20261220-prec/plan.md`). Resultado: PASS.

- Tres copias distintas del mismo plan: main (1 hecha), commit de la rama (2) y worktree de la rama con cambios sin confirmar (3). Gana el worktree de la rama declarada (3).
- Sin el worktree gana `git show <rama>:<ruta>` (2); sin la rama gana main (1). Ningún resultado suma estados de varias copias.
- Con la copia preferida inválida (`T09 [x] sin Evidence`) el oráculo la reporta y no recurre a otra copia.
- `clarify` (paso 0) exige la copia del worktree de la rama para escribir y limita `git show` a consulta.

## Enlaces y artefactos del tester

Comando: búsqueda literal en los dos tester y `run_c.py` para el enlace de evidencia. Resultado: PASS.

- `ai-toolkit/agents/claude/tester.md` (línea 24) y `ai-toolkit/agents/codex/tester.toml` (línea 17) reconocen `design.md` y `verification.md`, indican `verification.md#anchor` y piden no inventar evidencia.
- Una `Evidence` con ancla existente en `verification.md` se resuelve; una inexistente se detecta. El `Evidence` del plan 004 actual es texto sin enlaces Markdown, por lo que no hay enlaces que resolver en él.

## Checks de distribución

Comandos, desde el worktree. Resultado: PASS.

- `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1`: `OK: 14 catalog skills use aisy-prefixed destinations, launchers, and public commands.` (salida 0).
- `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1`: `OK: 55 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils.` (salida 0).

## Defectos y observaciones

1. Migración de planes v0 reales (defecto, severidad media). `ai-toolkit/skills/clarify/SKILL.md` línea 122 (paso 3 de 1m) manda conservar la descripción y la línea 124 (paso 5) exige validar con 5a, que limita la descripción a 500 caracteres. Los planes históricos 001 y 003 tienen 5 de 8 y 7 de 9 descripciones por encima de ese límite, de modo que la migración no puede terminar sin acordar un recorte o mover el detalle a `design.md`, y la skill no dice qué hacer. Reproducir: `python -I run_d.py` en el scratchpad. Acción sugerida: añadir en 1m una regla (preguntar y trasladar el exceso a `design.md` con enlace, sin perder estado ni evidencia) y reflejarlo en `design.md`.
2. Acentos en el slug (ambigüedad, severidad baja). `ai-toolkit/skills/specify-feature/SKILL.md` línea 89 no dice si `ó` se transliterará a `o` o se tratará como puntuación (`instalaci-n`). Con títulos en español el ID puede variar entre ejecuciones.
3. Interpretación de la gramática (ambigüedad, severidad baja). El README no define dónde termina el preámbulo ni si un `Txx` bajo un `##` que no es lote (por ejemplo `## Dudas`) está "dentro de un lote". El oráculo asumió que un `##` no lote cierra el lote.
4. Cobertura no ejecutada: el flujo real de `aisy-specify-feature` y `aisy-plan-feature` con un planner nativo, el flujo de `clean-feature` más allá del paso 0, y los recorridos en Codex quedan sin verificar.

### Resolución tras T08

- D1: el paso 3 de 1m en `clarify` y el paso 3 de la migración en `design.md` trasladan a `design.md` el texto conservado que supera los límites v1. La línea queda resumida con un enlace y la reescritura se muestra en la propuesta autorizada.
- D2: el paso 3 de `specify-feature` translitera las letras no ASCII a su base ASCII antes de normalizar el slug (`ó` → `o`, `ñ` → `n`).
- D3: el paso 5a de `plan-feature` y la gramática del README fijan que el preámbulo va del frontmatter al primer lote y que cualquier otro encabezado `## ` cierra el lote en curso. Coincide con lo que asumió el oráculo.
- Estas correcciones son de texto y no se volvieron a ejecutar con el oráculo.

### Resolución tras la revisión T09

- La primera revisión del juez pidió cambios bloqueantes, aplicados en `4877cd1`:
  - El paso 0 de `clarify` distingue tres casos de copia de trabajo: worktree de la rama, rama aún inexistente y rama sin worktree. La afirmación anterior de que `clarify` exige siempre el worktree de la rama ya no aplica.
  - `plan-feature` propone un ID v1 válido para carpetas numeradas y valida la forma de `id`, `issue`, `roadmap` y `depends_on`.
  - Excepción de 1m en las restricciones de `clarify`.
  - Tres formas de evidencia de FR-006.
  - Semántica de los campos JSONL.
- La segunda revisión dio PASS. Reparseó los JSONL y las regex y ejecutó los dos checks de distribución. Las notas no bloqueantes posteriores se aplicaron como ajustes de redacción y no se volvieron a revisar.
- Los números de línea citados en las secciones anteriores se refieren a la revisión de T08 y pueden haberse desplazado.

### Verificación posterior a `f3da28b`

- `python -I -` con PyYAML 6.0.3 leyó el frontmatter del ejemplo publicado y volvió a leerlo con nueve títulos escritos según la regla de comillas simples. Conservó el tipo de cadena y el valor exacto para `true`, `2026-12-10`, `null`, `0x2a`, `Fix login # later`, y títulos con apóstrofos, comillas dobles, barras invertidas o espacios repetidos. Los primeros cinco casos cambiaron de valor o tipo al omitir las comillas.
- `verify-aisy-prefix.ps1` y `git diff --check` terminaron con salida 0.
- La comprobación ejercitó el parser YAML y el ejemplo publicado. La ejecución de las skills con Claude Code y Codex queda sin verificar para este ajuste.
