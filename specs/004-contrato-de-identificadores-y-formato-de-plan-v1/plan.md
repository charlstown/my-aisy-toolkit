# Plan 004 · Contrato de identificadores y formato de plan v1

Rama: `004-contrato-de-identificadores-y-formato-de-plan-v1`
Depende de: ninguna feature

Los requisitos están en [requirements.md](requirements.md). El objetivo es que las skills compartan la identidad de cada feature y puedan leer, validar y editar el mismo estado Markdown. El JSONL se documenta como una proyección para lectores externos.

El plan usa el formato vigente mientras se construye v1. Los `Txx` son referencias estables para las tareas del tablero y para una futura migración. Al iniciar, actualizar la base del worktree existente con `main` y la limpieza de la PR #71, preservando los archivos locales. Si queda trabajo después de adoptar v1, migrar la copia del plan en su rama activa con autorización. Conservar su ruta histórica, los `Txx`, estados y evidencia, y asignar un ID v1 canónico. La coincidencia entre carpeta e ID se exige al crear carpetas nuevas. Las dependencias v1 apuntan al ID resultante de la migración.

## Decisiones de cobertura

| Resultado | Evidencia actual | Decisión | Riesgo cubierto |
|---|---|---|---|
| FR-001–FR-004 y SC-001. Identidad, vínculos y generación | `specify-feature` asigna prefijos numéricos y `plan-feature` genera las tareas sin ID. `.github/scripts/verify-aisy-prefix.ps1` comprueba invocaciones públicas con prefijo y `verify-aisy-install-matrix.ps1` comprueba destinos `aisy-*`, hashes y conservación de las skills anteriores. | Manual en las skills y reutilizar CI para distribución. | Colisiones, referencias ausentes o discrepantes, e identidad incoherente entre artefactos. |
| FR-005–FR-010, SC-002 y SC-003. Gramática, migración y cierre | Los planes históricos 001 y 003 tienen casillas sin IDs en la revisión de partida de la rama. El paso 5a de `plan-feature` revisa la cobertura. La detección vigente de `clean-feature` admite planes bloqueados cuando no encuentra pendientes ordinarias. | Manual en worktrees desechables. | Aceptar una estructura inválida, perder evidencia al regenerar o migrar, editar la copia errónea y cerrar una feature bloqueada. |
| FR-007, FR-011 y FR-012–FR-013, SC-004. Evidencia y proyección | Las dos variantes de `tester` piden reportar evidencia. Los planes históricos muestran `verification.md` y uno contiene `design.md`. El pipeline actual no ejecuta un lector de planes. | Manual para enlaces y artefactos. Revisión de ejemplos JSONL. | Preámbulo demasiado largo, evidencia que no se puede seguir y conteos o precedencia inconsistentes. |

## Lote 1 · Identidad y gramática compartidas

- [x] @architect · T01 Fijar la transición de planes: concretar la precedencia de requisitos, identidad de ramas activas y conversión autorizada de planes v0. Usar los casos 001 y 003 de Git para verificar las diferencias de estructura y fijar un ejemplo canónico de v1 para las skills consumidoras.
  - Evidence: design.md documenta el contrato y la migración. Casos 001/003 leídos desde 15af53f y verificado el ejemplo Markdown y JSONL.
- [x] @code-developer · T02 Asignar IDs y vínculos estables: actualizar `specify-feature` y las reglas de identidad de `roadmap` para aplicar fecha, slug y primer sufijo libre sin exceder 40 caracteres, reservar IDs de ítems y preservar `Source Issue:` y `Roadmap Item:` en requisitos según su orden y procedencia.
  - Evidence: `specify-feature` asigna `YYYYMMDD-slug` con sufijo libre y escribe `Roadmap Item:`. `roadmap` fija IDs `^[FP]\d+\.\d+$` estables y reservados. `verify-aisy-prefix.ps1` OK.
- [x] @code-developer · T03 Generar y validar el plan v1: actualizar `plan-feature` para emitir frontmatter, lotes y tareas pendientes con IDs. Aplicar precedencia de requisitos, vínculos `null`, estados, sublíneas y límites en el paso 5a. Mover el exceso de preámbulo a `design.md` y remitir a `clarify` si hay progreso que proteger.
  - Evidence: `plan-feature` deriva el frontmatter v1 de los requisitos, emite `Txx` y valida gramática y límites en 5a. Regex del contrato comprobadas y `verify-aisy-prefix.ps1` OK.

## Lote 2 · Transición, edición y conservación de evidencia

- [x] @code-developer · T04 Incorporar la migración explícita: mantener la lectura v0 de mejor esfuerzo y omitir con aviso versiones posteriores a v1. Para continuar un v0 pendiente, pedir autorización, conservar la copia activa y sus estados, recuperar la evidencia faltante y validar el plan convertido antes de sustituirlo.
  - Evidence: `clarify` clasifica planes v0/v1/>1 y añade el paso 1m con los cinco pasos de migración de design.md. `plan-feature` remite a él. `verify-aisy-prefix.ps1` OK.
- [x] @code-developer · T05 Proteger el progreso al aclarar: actualizar `clarify` para anunciar y editar la copia activa, preservar IDs y bloques completados, controlar descartes y desbloqueos explícitos, excluir dudas del progreso y derivar altas al siguiente ID o a otro plan al llegar a `T99`.
  - Evidence: `clarify` añade el paso 1p de edición protegida y la selección de copia común con 1m. Revisado contra FR-009 y `verify-aisy-prefix.ps1` OK.
- [x] @code-developer · T06 Evaluar completitud sin cerrar bloqueados: actualizar el filtro inicial de `clean-feature` para exigir al menos una tarea identificada y solo estados `[x]` o `[-]`. Mantener carpeta, issue y roadmap de los planes pendientes o bloqueados y conservar los demás criterios de cierre.
  - Evidence: El paso 0 de `clean-feature` exige al menos una tarea y solo `[x]`/`[-]`, y omite los planes vacíos, pendientes, bloqueados o con versión mayor que 1. Un v0 cuenta cada casilla como tarea. `verify-aisy-prefix.ps1` OK.
- [x] @code-developer · T07 Documentar evidencia, gramática y JSONL: actualizar `AGENTS.md`, `ai-toolkit/README.md` y las variantes nativas de `tester`. Definir `design.md` y `verification.md` opcionales, ejemplos con enlaces, precedencia worktree/rama/main y los campos y conteos derivados de ambos registros JSONL.
  - Evidence: `AGENTS.md` resume el contrato de IDs. README publica la gramática v1, la precedencia y el JSONL, con regex y conteos comprobados. Ambos tester reconocen `verification.md`. Las dos verificaciones de CI dan OK.

## Lote 3 · Verificación y revisión

- [x] @tester · T08 Ejercitar las skills de formato y edición: comprobar creación con colisión y referencias, rechazo de entrada mal formada, preservación del progreso al regenerar, migrar y aclarar, condición de cierre y evidencia enlazada. Registrar comandos, versiones y resultados en `verification.md` si la revisión requiere conservarlos.
  - Evidence: [verification.md](verification.md). Todos los escenarios simulados dan PASS con oráculo y repo desechable. Defectos D1–D3 reportados. Sin ejecuciones reales de Claude Code ni de Codex.
- [x] @judge · T09 Revisar coherencia de los contratos: cotejar alcance, gramática y resultados contra los requisitos y las rutas de consumo. Verificar los ejemplos JSONL y confirmar que las variantes de tester, los enlaces y los perfiles se mantienen coherentes.
  - Evidence: El juez dio PASS en el segundo intento, tras aplicar sus cambios en `4877cd1`. JSONL y regex reparseados, y checks de distribución OK. Ver [verification.md](verification.md#resolución-tras-la-revisión-t09).

## Alcance de validación

En un repositorio Git desechable y con un planner nativo disponible, recorrer `aisy-specify-feature` y `aisy-plan-feature` con dos features que compartan fecha y slug y con referencias verificables. Comparar la carpeta, requisitos y frontmatter. Probar una tarea mal formada y un plan con progreso, y observar que el primero no queda validado y el segundo no se sobrescribe. Usar el preámbulo largo del mismo recorrido para comprobar la derivación a `design.md`. El ajuste general de descubrimiento y del sustituto de planner se aborda en 008.

Probar `aisy-clarify` en la copia activa de un plan con estados mezclados. Usar `git diff` para comprobar los bloques protegidos y la asignación del siguiente ID. En otro plan v0, comprobar que sin autorización o con evidencia faltante no se confirma la migración. Contrastar la migración autorizada y revisar elegibilidad de limpieza de un plan vacío, uno bloqueado y uno completo con una duda no contabilizable. Ejercitar el flujo de limpieza únicamente en el repositorio de prueba y mantener las confirmaciones que exige.

Verificar la precedencia de lectura con `git worktree list --porcelain` y `git show <rama>:<ruta>`. Revisar que los ejemplos JSONL permiten derivar los conteos de la copia efectiva y enlazar la evidencia publicada por `tester`. Distribuir los escenarios entre Claude Code y Codex sin duplicar la matriz completa. La evidencia de ambos clientes debe identificar cuáles se ejecutaron.

Conservar los checks obligatorios de `.github/workflows/verify.yml`. Si se necesita una comprobación local de distribución, ejecutar una vez al terminar `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` y `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1`. T19 queda aplazado. La verificación del paso 5a y los recorridos manuales cubren la gramática de esta entrega.
