# Plan 007 · Bucle agéntico con juez, memoria y modo desatendido

Feature Branch: 007-bucle-agentico-con-juez-memoria-y-modo-desatendido

Depende de: 005 y 006 integradas. 004 es un prerrequisito transitivo.

Requisitos en [requirements.md](requirements.md). Implementar sobre la revisión de integración que contenga la PR #71 y las dependencias, actualizando la base del worktree existente antes de tocar las skills compartidas. Este borrador usa el formato vigente de tareas. Antes de ejecutarlo con el contrato 004, realizar la migración explícita de v0 a v1 en su rama, conservando las referencias Txx y el progreso si ya lo hubiera.

## Alcance y decisiones

- **Revisión por lote.** El orquestador incorpora el juez nativo después de terminar las tareas del lote. La aprobación corresponde al diff presentado al juez. Una modificación posterior de ese diff vuelve a requerir revisión. La misma regla rige las rutas secuencial, paralela y desatendida.
- **Progreso persistente.** `plan.md` conserva el estado de cada tarea bajo 004 y 005. El `progress.md` que 007 añade a la carpeta de la feature conserva por separado los resultados de las tareas y el estado de cada lote. El gate de limpieza de 006 consulta este último para los planes sujetos a revisión.
- **Ejecución externa.** El modo opt-in llama a un runtime elegido y lee el resultado final estructurado de una sesión, con un límite positivo explícito. Se verifica el transporte disponible en las dos CLI antes de escoger la interfaz de proceso. El contrato de instalación y el catálogo permanecen independientes del ejecutor.

## Lote 1 · Estado y revisión de lotes

- [x] @architect · T01 Definir el registro de progreso: Concretar en el diseño la identidad de tarea y lote, el punto de partida del diff, el recuento persistente de rondas y el vínculo del PASS con el diff aprobado. Definir qué consulta clean-feature en la rama del plan y cómo identifica los planes sujetos a este gate.
  - Evidence: [design.md](design.md) define registro, anclaje Git, rondas y gate. Verificación documental Python exit 0.
- [x] @code-developer · T02 Integrar la memoria de tareas: Extender el escritor único de 005 para versionar una entrada por ID de tarea en progress.md junto a los requisitos y el plan. Aprovisionar el registro al primer resultado y entregar al siguiente agente el progreso y la ruta de requisitos junto con el contexto mínimo de 005.
  - Evidence: Registro progress.md por Txx y despacho de contexto verificables; git diff --check y comprobaciones estáticas correctas.
- [x] @code-developer · T03 Incorporar el juez al cierre del lote: Invocar al juez nativo con el diff y los requisitos desde el worktree. Persistir PASS, enrutar hallazgos y contar dos rondas como máximo, incluidos resultados inválidos. Si se agotan, registrar el bloqueo del lote con las tareas intactas o marcar la tarea atribuible según 004 y 005. Reanudar la revisión pendiente antes de avanzar.
  - Evidence: Juez integrado por lote con rondas y veredictos vinculados al diff. git diff --check y comprobaciones estáticas y Git correctas.
- [x] @code-developer · T04 Exigir veredictos en la limpieza: Añadir al gate de clean-feature de 006 la lectura de los PASS versionados. Aplazar limpieza, actualización del roadmap y cierre del issue cuando un lote sujeto al juez espera aprobación o mantiene un bloqueo, incluso con todas las tareas completas. Mantener el comportamiento de los planes ajenos a este gate.
  - Evidence: clean-feature verifica PASS por lote y revalida entrega antes de cerrar o borrar. git diff --check y comprobaciones estáticas y Git correctas.

## Lote 2 · Ejecutor opcional

- [x] @architect · T05 Verificar las interfaces de los dos runtimes: Inspeccionar claude -p y codex exec con su ayuda y una ejecución inocua en un repo desechable. Elegir un ejecutor externo y documentar cómo se transmite el plan, se impide la interacción y se extrae de forma inequívoca el JSON final, con comando de ejecución, requisitos y limitaciones confirmadas.
  - Evidence: [design.md](design.md#ejecutor-externo-y-transporte-t05) documenta runner e interfaz. `claude -p` 2.1.345 en repo temporal: exit 0 y `structured_output` válido. Codex 0.175.0: prueba previa exit 0.
- [x] @code-developer · T06 Implementar el recorrido desatendido: Añadir la entrada explícita a implement-feature y el ejecutor separado. Validar ruta al plan de un worktree, runtime y máximo entero positivo antes de iniciar sesiones. Limitar a una tarea por sesión. Leer continue, done o blocked con motivo, verificar que done tiene los PASS requeridos y terminar ante bloqueo humano, límite, fallo de sesión o resultado inválido. Conservar el worktree y respetar la reanudación de 005.
  - Evidence: `tools/unattended/aisy_unattended.py` y modo desatendido en implement-feature. Sobre el código commiteado: argumentos inválidos exit 2; unittest 33/33 OK; verify-aisy-prefix e install-matrix exit 0.
- [x] @test-developer · T07 Cubrir la lógica ejecutable del runner: Probar el ejecutor real con entradas de proceso controladas para validar que un argumento inválido evita el arranque, que el tope corta tras la última sesión permitida y que un objeto final inválido o engañoso impide lanzar otra. Usar el runner de pruebas del runtime elegido en T05 y documentar el comando.
  - Evidence: `python -m unittest discover -s tools/unattended -p "test_*.py"`: 33 tests OK (arranque evitado, tope de sesiones y resultados inválidos con procesos falsos).

## Lote 3 · Verificación y revisión

- [x] @tester · T08 Verificar los flujos desde los runtimes: Ejecutar una vez las pruebas enfocadas de T07 y la comprobación manual de la tabla. Usar repos desechables, registrar el estado y los commits antes y después de cada transición, y ejecutar los checks de catálogo pertinentes. Registrar cualquier runtime que no se haya podido probar.
  - Evidence: [verification.md](verification.md#recorrido-real-con-claude-2-sesiones-de-3-permitidas): Claude creó commits T01 y T02 desatendidos, juez PASS y done. 36 tests y 2 checks OK. Codex no soportado.
- [x] @judge · T09 Revisar el contrato antes de entregar: Comprobar la equivalencia del juez nativo, el orden de persistencia y reanudación, la imposibilidad de limpiar sin PASS y la separación del ejecutor respecto del instalador. Revisar la evidencia contra los requisitos y devolver los hallazgos bloqueantes a su responsable.
  - Evidence: judge VERDICT: PASS en ronda 2 sobre d419489; los 3 bloqueantes de la ronda 1 resueltos; 38 tests, prefix, install-matrix y git diff --check exit 0.

## Decisiones de cobertura

| Grupo de requisitos | Evidencia existente | Decisión | Riesgo a cubrir |
|---|---|---|---|
| FR-001 a FR-003 y FR-008, SC-001 | Los jueces nativos en `ai-toolkit/agents/claude/judge.md` y `ai-toolkit/agents/codex/judge.toml` ya declaran `VERDICT: PASS` y `CHANGES_REQUESTED` con hallazgos accionables. Las skills actuales carecen de integración por lote. | Manual más revisión | En un plan desechable observar un hallazgo corregido en la segunda ronda y el avance tras el PASS. Para un bloqueo de lote persistente, cotejar el motivo versionado, las tareas intactas y el aplazamiento de `clean-feature`. Revisar aparte el caso de llamada inválida que consume una ronda y no puede aprobar. |
| FR-004 y FR-005, SC-002 | El paso 4 actual de `implement-feature` transmite las primeras 40 líneas del plan. El contrato de escritor único y despacho mínimo se integra desde 005. | Manual | En el mismo plan de prueba, verificar el primer registro de tarea versionado y comprobar lo que recibe el segundo agente tras retomar el worktree. |
| FR-006 y FR-007, SC-003 | `verify-observability.ps1` ejerce procesos y datos de hooks, carece de un ejecutor de sesiones. El transporte de resultados con ambas CLI queda pendiente de T05. | Nuevas para el runner y manual para el transporte | Probar en T07 entradas y fronteras del proceso que afectan al avance. Con cada runtime disponible, usar un plan desechable para observar una tarea por sesión y la lectura del JSON final real. Un plan con una tarea `@human` verifica el bloqueo sin interacción. |
| Distribución y compatibilidad | `verify-aisy-prefix.ps1` revisa comandos públicos y recetas de destino. `verify-aisy-install-matrix.ps1` verifica copias locales, hashes y conservación de skills históricas para los perfiles en ambos runtimes. | Reusar | Mantener el ejecutor fuera del catálogo. Ninguno de los dos checks ejecuta el juez, las skills ni las sesiones del runner. |

## Alcance de validación

Consolidar en T08 los recorridos manuales de juez y memoria y usar una prueba de transporte por runtime disponible. En los repos desechables comprobar que `git status --short`, `git log --oneline` y `git diff` son coherentes con el avance registrado en `plan.md` y `progress.md`. Usar un issue ficticio o un repositorio de pruebas si hay que comprobar el aplazamiento de un cierre.

Cuando se modifiquen las skills, ejecutar una vez `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` y `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` antes de entregar, o aprovechar su ejecución en la CI de la PR. Mantener el control de título y los tres checks obligatorios de `verify.yml`. Ampliar la regresión local si se cambia código del instalador, la resolución de agentes o el contrato de observabilidad. La revisión de estilo pertenece a T09.
