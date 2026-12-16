---
aisy_plan: 1
id: 20261215-exponer-la-ejecucion-de-tareas
title: 'Exponer la ejecución de tareas de planes entre worktrees'
requirements: specs/20261215-exponer-la-ejecucion-de-tareas/requirements.md
issue: 86
roadmap: F2.2
branch: 20261215-exponer-la-ejecucion-de-tareas
depends_on: []
---

# Plan · Exponer la ejecución de tareas de planes entre worktrees

La fuente de verdad es [requirements.md](requirements.md). El artefacto principal es `ai-toolkit/skills/implement-feature/SKILL.md` (instrucciones para el LLM), junto con `tools/unattended/aisy_unattended.py` y `ai-toolkit/README.md`. Las copias instaladas en `.claude/skills/` y `.agents/skills/` no se editan.

## Decisión de cobertura

| Grupo | Evidencia existente | Decisión | Falta / riesgo |
|---|---|---|---|
| Contrato: esquema, nombres, versionado, lectura tolerante y reglas de derivación (FR-002, 004, 007, 012, 014) | Ninguna | New: script de contrato `.github/scripts/verify-execution-record.ps1` con fixtures en repos desechables | Validar ejemplos y reglas sin copiar el README ni sus constantes |
| Invisible sin suscripción, autoignorado, guarda de `.aisy` versionado, exención de 5c y retirada del worktree (FR-008, 012, 013, SC-003) | Comprobación manual previa con Git 2.52 | New: mismo script | Cualquier otro ignorado debe seguir reteniendo el worktree |
| Activación en desatendido por el runner (FR-008) | `SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter` | Extend | Línea presente y ausente, decidida en cada sesión |
| Emisión del LLM en 4a-bis, 4b, 4d y paradas; fallo silencioso; paralelo y desatendido (FR-001, 005, 010, 011) | Ninguna automatizable | Manual en sesión real por runtime, en `verification.md` | Permisos de Claude Code `default`/`acceptEdits`; Codex `workspace-write` |
| Neutralidad nominal (FR-015) | Ninguna | New: grep en el script de contrato, ejecutado por `verify.yml` | — |
| Resto de reglas de diseño de FR-015, FR-001 y FR-003 | — | Review (@judge) | Que los prompts de subagente y judge no cambien |
| Compatibilidad v1 y protocolo existente (FR-009) | Flujo actual de la skill y suite completa del runner | Reuse: suite del runner completa y sesión real sin suscripción | Regresión en recuperación o en 5c |
| Estilo editorial | — | Review (@judge) | — |

## Alcance de validación

- Reglas del contrato (D1–D8 y campos): un caso representativo por regla y por campo en el script de contrato, sin combinaciones cartesianas. El script prueba el comportamiento real de Git (autoignorado, `git status`, exclusión literal de 5c, `git worktree remove`) y la derivabilidad de cada regla con los comandos documentados; no compara texto del README.
- Runner: solo se extiende el test existente; la suite completa se ejecuta con `py -3 -m unittest discover -s tools/unattended -p "test_*.py"` (no está en `verify.yml`).
- Sesiones reales: cubren solo el cableado (que el escritor emite en los puntos correctos, permisos, fallo silencioso, paralelo, desatendido); no vuelven a probar las reglas de derivación.
- Regresión acotada: script y unittest tras los lotes 2 y 3; una ejecución final integrada con todos los checks de `verify.yml`.

## Notas

- Reglas de derivación de referencia (las fija el ADR-019): D1 cerrada por el primer cierre de (`plan`, `exec`); D2 cerrada por commit de resultado del `Txx` posterior a la base; D3 superada por un inicio posterior del mismo plan; D4 obsoleta si el worktree no existe o no tiene la rama del plan; D5 obsoleta si su HEAD difiere de la base; D6 obsoleta si la tarea ya está `[x]` o `[-]`; D7 "iniciada, sin confirmar" y "posiblemente interrumpida" pasado el tiempo máximo del consumidor; D8 conflicto incierto con dos ejecuciones abiertas del mismo plan.
- El prompt del runner ya se construye dentro de `session()`, que se llama una vez por sesión: la comprobación de la suscripción va ahí.
- Codex desatendido no está soportado por el runner; FR-010 exige Codex CLI en sesión interactiva.
- Versionado: no hay fichero de versión; el tag lo calcula el título de la PR (`feature:`). `CHANGELOG.md` no se mantiene desde 1.0.0 y `catalog.yaml` no cambia porque las rutas de la skill se conservan.
- Evidencias de sesión real en `verification.md` de esta carpeta.

Batch review: required

## Lote 1 · Decisión y contrato publicado

- [x] T01 · @architect · Redactar el ADR-019 en la tech-spec: Añadir a specs/tech-spec.md el ADR-019 "Presence-activated execution record in the plan worktree": dato separado frente a estado en curso, suscripción en el git-common-dir, ubicación y formato en el worktree, ciclo de vida, D1–D8, valores enumerados de `cause`, asignación de `exec` sin que la skill lea el registro para decidir, y reglas de FR-015 numeradas R1..Rn.
  - Check: El ADR resuelve cada decisión abierta de FR-002, 004, 005, 012 y 014 sin texto libre en el esquema.
  - Evidence: git diff --check: código 0; el único cambio de la tarea fue el ADR-019 en specs/tech-spec.md.
- [x] T02 · @code-developer · Publicar el contrato en el README del toolkit: Añadir a ai-toolkit/README.md la sección del registro de ejecución según el ADR-019: clave `aisy_execution: 1`, campos de start y end con ejemplos JSON, ubicación, suscripción, comandos de descubrimiento, puntos de emisión, casos sin evento, D1–D8, deduplicación por (`plan`, `exec`), cruce con la JSONL projection por (`plan`, `Txx`), privacidad, lectura tolerante y reglas R1..Rn.
  - Check: Reutiliza Reading precedence y JSONL projection por enlace, sin una segunda regla de precedencia, y no nombra a ningún consumidor concreto.
  - Evidence: git diff --check: código 0; ambos ejemplos JSON se decodificaron con ConvertFrom-Json y coincidieron en su identidad.

## Lote 2 · Emisión en implement-feature y activación en el runner

- [x] T03 · @code-developer · Comprobar la suscripción y crear el marcador: En ai-toolkit/skills/implement-feature/SKILL.md, definir cómo el escritor comprueba `<git-common-dir>/aisy/execution/` antes de cada escritura, crea `<W>/.aisy/execution/.gitignore` con `*` antes de cualquier otro fichero, desactiva el registro si `git ls-files -- .aisy` devuelve algo o el marcador difiere, y aplica fallo silencioso sin reintento para el resto de la sesión, solo con la herramienta nativa de ficheros.
  - Evidence: git diff --check: código 0; solo cambió la skill distribuible y el índice previo estaba limpio.
- [x] T04 · @code-developer · Emitir inicio y cierre en los puntos exactos: En la misma skill, emitir `NNNN-start.json` justo antes de 4b (y en 4a-bis para `@human` secuencial) y `NNNN-end.json` tras el commit verificado de 4d (`completed` o `blocked` con `commit`) o `stopped` con `cause` al parar tras un inicio. Sin eventos en reintentos, recuperación, 4e, `[-]`, adopción, import ni finalización. Ficheros inmutables, sin marcas de tiempo ni texto libre.
  - Check: Los prompts de 4a, del judge en 4e y las comprobaciones de 4a, 4c y 4d no cambian.
  - Evidence: git diff --check: código 0; la comparación con HEAD confirmó 4a, 4c y 4e intactos y conservó las comprobaciones de 4d.
- [x] T05 · @code-developer · Cablear paralelo, desatendido, permisos y 5c: Añadir al Worker prompt la línea `Registro de ejecución` con el resultado de la comprobación del coordinador, que no emite; en "Unattended mode" leer la línea del runner y excluir las escrituras del registro de la regla "a required permission is denied"; sin eventos `@human` en paralelo o desatendido; en 5c eximir solo `":(top,literal,exclude).aisy/execution"` de la comprobación de ignorados.
  - Evidence: git diff --check: código 0; la prueba en Git desechable detectó los demás ignorados y las rutas versionadas bajo el registro.
- [x] T06 · @code-developer · Activar el registro desde el runner: En tools/unattended/aisy_unattended.py, dentro de `session()`, resolver `git -C <root> rev-parse --path-format=absolute --git-common-dir` en cada sesión y añadir al prompt la línea `Registro de ejecución: activado` solo si existe `aisy/execution/` como directorio. Si Git falla o no existe, no hay línea ni aviso, y los códigos de salida y el status no cambian.
  - Evidence: py -3 -B -m unittest discover -s tools/unattended -p test_*.py: 38 pruebas OK; git diff --check: código 0.

## Lote 3 · Pruebas automatizadas

- [x] T07 · @test-developer · Extender el test de sesiones del runner: Ampliar `SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter` en tools/unattended/test_aisy_unattended.py para cada runtime: sin suscripción la línea `Registro de ejecución: activado` no aparece; si el directorio se crea entre la primera y la segunda sesión, solo la segunda la recibe. Sin suites nuevas ni constantes copiadas del prompt.
  - Evidence: py -3 -B -m unittest -v test_aisy_unattended.SessionLimitTests.test_each_session_receives_the_plan_through_its_runtime_adapter: OK para ambos adaptadores.
- [x] T08 · @test-developer · Escribir el script de contrato del registro: Crear .github/scripts/verify-execution-record.ps1 (PowerShell 5.1, estilo de verify-observability.ps1) con repos desechables: fixtures de esquema (un caso por campo, campo desconocido ignorado, fichero incompleto no visible), D1–D8 con un caso cada una, dos planes concurrentes, autoignorado y guarda de `.aisy` versionado, exención de 5c limitada, retirada sin `--force` y grep de neutralidad nominal.
  - Check: Valida los ejemplos JSON publicados contra el esquema sin comparar texto del README; otro fichero ignorado sigue impidiendo la retirada.
  - Evidence: powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1: código 0, PASS para esquema, D1–D8, ciclo del worktree y neutralidad.
- [x] T09 · @code-developer · Añadir el script de contrato a verify.yml: Añadir a .github/workflows/verify.yml, en el job Windows, un paso que ejecute `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1`, conservando los tres pasos existentes.
  - Evidence: git diff --check: código 0; Test-Path de verify-execution-record.ps1 verdadero; diff añade solo un paso en el job Windows.
- [x] T10 · @tester · Ejecutar el script de contrato y la suite del runner: Ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` y `py -3 -m unittest discover -s tools/unattended -p "test_*.py"`; informar fallos con su reproducción. Si algo falla, devolverlo al lote para corregir antes de seguir.
  - Evidence: verify-execution-record.ps1 en PowerShell 5.1: código 0; py -3 -B -m unittest discover -s tools/unattended -p test_*.py: 38 pruebas OK; worktree limpio.

## Lote 4 · Specs alineadas

- [x] T11 · @code-developer · Enmendar los ADR-013 a ADR-017: En specs/tech-spec.md, añadir a ADR-013 que el escritor emite el registro, a ADR-014 la exención de `.aisy/execution` en 5c, a ADR-015 la separación entre `progress.md` y el registro, a ADR-016 la línea de activación del runner y a ADR-017 la excepción de permisos denegados del registro, enlazando al ADR-019.
  - Evidence: git diff --check: código 0; la comparación por secciones confirmó cinco ADR modificados y un enlace al ADR-019 en cada uno.
- [x] T12 · @code-developer · Actualizar Testing Strategy y Known Limitations: En specs/tech-spec.md, añadir a Testing Strategy el script de contrato, la extensión del unittest del runner y la verificación por runtime; añadir a Known Limitations worktrees fuera del directorio de la sesión, repos que versionan `.aisy/`, mtime poco fiable, correcciones de lote no observables y ausencia de Git o worktrees.
  - Evidence: git diff --check: código 0; el diff solo modifica Testing Strategy y Known Limitations de specs/tech-spec.md.
- [x] T13 · @code-developer · Relacionar suscripción y observabilidad en la product-spec: En specs/product-spec.md, sección "Local observability (optional)", explicar que la suscripción `aisy/execution/` comparte el subárea `aisy/` del directorio Git común, es independiente de la observabilidad y de Windows, y que crearla o borrarla activa o desactiva el registro sin cambiar skills ni ajustes.
  - Evidence: git diff --check: código 0; el diff solo añade un párrafo en Local observability (optional) de specs/product-spec.md.

## Lote 5 · Verificación en sesión real y revisión final

- [x] T14 · @tester · Preparar el repo desechable de verificación: Crear fuera de los worktrees reales un repo desechable con un plan v1 de tres tareas (una que se completa, una que se bloquea y una `@human`), instalar la skill desde ai-toolkit/ de esta rama y abrir verification.md con versiones de Git, Claude Code y Codex CLI y el procedimiento para las sesiones de las tareas T16 a T18.
  - Evidence: [verification.md](verification.md)
- [-] T15 · @tester · Verificar Claude Code desatendido con el runner: En el repo de T14, ejecutar `py -3 tools/unattended/aisy_unattended.py --plan <plan> --runtime claude --max-sessions 4` sin y con suscripción y con `.aisy` versionado. Comprobar ficheros start y end, `exec`, `commit` igual al del resultado, `git status` vacío, códigos de salida idénticos y retirada del worktree. Registrar en verification.md.
  - Reason: Verificación en Claude aplazada para esta primera entrega por decisión del responsable. Seguimiento en [issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90).
- [-] T16 · @human · Verificar Claude Code interactivo en secuencial: En el repo de T14, ejecutar la skill en modo `default` y en `acceptEdits` con suscripción, incluida la tarea `@human` y una parada para revisión (`stopped`); denegar una escritura del registro y confirmar que la sesión sigue igual; repetir sin suscripción sin preguntas ni permisos nuevos. Anotar resultados en verification.md.
  - Reason: Verificación en Claude aplazada para esta primera entrega por decisión del responsable. Seguimiento en [issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90).
- [-] T17 · @human · Verificar modo paralelo con dos planes: En Claude Code interactivo, ejecutar dos planes a la vez en worktrees distintos con suscripción; confirmar que cada worker emite en su worktree, que el coordinador no emite y que las dos ejecuciones se identifican por separado. Anotar resultados en verification.md.
  - Reason: Verificación en Claude aplazada para esta primera entrega por decisión del responsable. Seguimiento en [issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90).
- [x] T18 · @human · Verificar Codex CLI en workspace-write: En el repo de T14, ejecutar la skill en Codex CLI interactivo con `workspace-write`, con y sin suscripción; confirmar que el registro se crea con la herramienta nativa, que nada se escribe bajo el directorio Git y anotar versión y limitaciones en verification.md.
  - Evidence: [Verificación interactiva con Codex](verification.md#t18--sesiones-interactivas-de-codex): inicio nativo con suscripción, ausencia de eventos sin ella y Git común intacto. No se verificó el cierre.
- [x] T19 · @tester · Ejecución final integrada: Una sola vez tras todos los cambios, ejecutar los cuatro scripts de `verify.yml` (observability, install matrix, aisy prefix y execution record) y `py -3 -m unittest discover -s tools/unattended -p "test_*.py"`; registrar resultados en verification.md.
  - Evidence: [Ejecución final integrada](verification.md#t19--ejecución-final-integrada): los cuatro scripts de verify.yml y las 38 pruebas del runner terminaron con código 0.
- [x] T20 · @judge · Revisión final independiente: Revisar el diff completo con criterios: neutralidad nominal en ai-toolkit/ y catalog.yaml, reglas R1..Rn de FR-015, FR-001 (prompts de subagente y judge intactos), FR-003 (gramática v1 sin cambios), FR-014 (sin texto libre), solo la fuente ai-toolkit/skills editada, verification.md completo según FR-010 y estilo editorial sin rayas largas.
  - Check: Veredicto PASS o CHANGES_REQUESTED con hallazgos accionables.
  - Evidence: VERDICT: PASS del juez independiente sobre el diff completo y la salvedad del README. git diff --check 014ba1a --: código 0; el script de contrato volvió a pasar.
