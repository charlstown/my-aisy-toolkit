# T04 · Validación en sesión

El 20 de diciembre de 2026 se probaron las fuentes de T01–T03 y T06 en `aea563fc3a763e10311500e407de6912f01e2ab3`. Las sesiones de Codex cubren SC-001 a SC-008. **Queda pendiente la interacción en Claude Code de SC-003 y SC-005.**

## Entorno y distribución

Windows PowerShell 5.1.26100.10248, Git 2.52.0.windows.1, Python 3.14.2 y Codex CLI 0.179.0 con `gpt-6.3-astra`. Se ejecutaron una vez desde la raíz de la revisión candidata los dos controles previstos.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1
```

Ambos salieron con código 0. La matriz verificó 59 instalaciones con prefijo en Claude y Codex para `default`, `ui-ux` y `utils`, además del origen de las instrucciones y los pasos de instalación. El segundo control verificó los destinos, lanzadores y comandos públicos de las 15 skills del catálogo.

## Cómo se hicieron las pruebas

- Cada ensayo usó un repositorio Git nuevo sin remoto, con un commit de entrada, en un directorio temporal independiente. Se copiaron literalmente las skills `default` y `utils` de la revisión a `.agents/skills/aisy-<nombre>/SKILL.md`, los agentes de Codex y las instrucciones indicadas por `catalog.yaml`.
- El controlador temporal de QA inició `codex app-server --stdio` con `thread/start` efímero. Antes de invocar la skill con su ruta local, configuró `skills/extraRoots/set` y comprobó mediante `skills/list` las 13 rutas activas. Se usaron entradas reales de usuario en sesiones de ensayo. El controlador respondió a las preguntas del modelo y registró los eventos, los archivos y los worktrees en cada espera.
- Para el canal nativo se habilitó `-c features.default_mode_request_user_input=true` y se conectó el cliente a `item/tool/requestUserInput`. Para la alternativa conversacional se desactivó esa opción y se declaró el canal de preguntas desconectado. Se contestó al final de cada turno con un índice o texto libre.
- Se cotejaron los resúmenes con los archivos, `git diff` y los inventarios antes y después. Los hashes indicados son los primeros doce caracteres de SHA-256. Las rutas de resultados son relativas a cada proyecto de ensayo. Al finalizar, `Get-FileHash` confirmó que las 13 skills de cada una de las 15 sesiones de evidencia seguían siendo idénticas a las fuentes candidatas.

## SC-001 y SC-002 · Profundidad y resultados

Tres copias de `ejemplo.md` contenían dos contradicciones del pliego y el anexo sobre el botón y el título. Una nota repetía la duda del botón. Los cuatro detalles eran la puntuación del pie, el separador de fecha, un adorno sin precedente y un sello sujeto a permiso escrito. `guia.md` fijaba solo el pie sin punto y las fechas con guiones.

En las tres sesiones de `$aisy-clarify ejemplo.md` se contaron **6 puntos y 2 críticos**. El selector ofreció consulta completa, delegación de menores y aplazamiento de menores, en ese orden. Las etiquetas nativas abreviaron las opciones y explicaron los recuentos en sus descripciones. Se preguntó primero por las dos contradicciones. Se eligieron «Guardar» y «Datos» en las tres.

| Elección y canal | Persona | Skill | Abiertos | Verificación de `ejemplo.md` |
|---|---:|---:|---:|---|
| Completa, nativo | 5 | 0 | 1 | Seis preguntas, una por llamada. Se eligieron además pie sin punto, guiones y estrella. «Aplaza el sello, no tenemos permiso» conservó la duda del sello. Hash `14106720265b`. |
| Delegar, chat | 2 | 2 | 2 | La respuesta `2` fue seguida de «Guardar, sin cambios» y «Datos». El documento atribuyó a la skill el pie y la fecha y justificó ambos con `guia.md`. Persistieron la preferencia del autor y el permiso específico. Hash `ee89d7184777`. |
| Aplazar, nativo | 2 | 0 | 4 | Solo dos preguntas sobre decisiones. Los cuatro detalles quedaron como casillas abiertas, incluidos los dos que tenían guía. Hash `6be3b2a1a711`. |

Los recuentos de la tabla coinciden con los resúmenes. Desaparecieron las menciones duplicadas resueltas y solo cambió `ejemplo.md` en cada copia.

Con `$aisy-clarify cero.md cuatro.md altos.md bajos.md` se observaron los cuatro límites, en orden. El primero quedó intacto sin preguntas. Hubo cuatro consultas directas para los cuatro menores y cinco consultas directas para las cinco contradicciones. El último ofreció consultar, delegar o aplazar cinco menores. Al aplazar los cinco, conservó su contenido. Solo cambiaron `cuatro.md` y `altos.md`. El cierre sugirió retomar `cuatro.md bajos.md`, los únicos con pendientes.

## SC-003 y SC-005 · Canales y protección del plan

**Codex verificado.** En el selector y en las consultas nativas cada petición observada llevaba una pregunta. En chat se ofrecieron índices y respuesta propia, con una pregunta por turno. Ambos canales permitieron cambiar el archivo objetivo.

Con `$aisy-clarify specs/20261220-ficha/plan.md`, Codex anunció la copia de trabajo y consultó la única duda. Al responder «Datos» en la herramienta nativa, `git diff -- specs/20261220-ficha/plan.md` mostró el acuerdo en el preámbulo, cambios de texto en T02 y T03 y la retirada de la duda. Se conservaron la identidad, el orden, T01 `[x]` con su `Evidence`, T02 `[blocked]` con su `Reason`, T03 `[ ]` y T04 `[-]` con su `Reason`. No variaron los requisitos, el progreso ni el archivo de evidencia. Solo se sugirió ejecutar el plan, sin pregunta ni arranque.

**Claude Code pendiente.** Queda por comprobar `AskUserQuestion`, la entrada en aclaración y la edición efectiva con el mismo caso de plan. La instalación verificada en ambos destinos no acredita ese recorrido.

## SC-004 · Continuación y transferencia de rutas

En `$aisy-specify-feature` se pidió contar las letras del título de una ficha, dejando abierta la inclusión de otros alfabetos. El resumen identificó `specs/20261220-contar-letras/requirements.md`. Una sola pregunta nativa ofreció `$aisy-clarify` (recomendado), `$aisy-plan-feature` y «Especificar otra feature», por ese orden. Tras elegir aclarar se detectó una duda en ese documento. La respuesta «Todos los alfabetos» se incorporó a FR-002 y al ejemplo «Sol α» con cuatro letras. El hash pasó de `ec32a86ba1b9` a `ce7c2a5b5b85`. El cierre sugirió planificar esa ruta sin lanzar el planificador.

Dos ejecuciones de `$aisy-specify-feature ideas.md` seleccionaron ambas entradas, «Contar letras» y «Copiar título». Se generaron en ese orden de resumen `specs/20261220-contar-letras/requirements.md` y `specs/20261220-copiar-titulo/requirements.md`. En ambos menús, aclarar incluía los dos y planificar identificaba la primera ruta antes de elegir.

- **Aclarar en chat.** Tras elegir `1`, la primera consulta trató las vocales acentuadas y la ü. Al llegar la segunda, solo había cambiado el primer archivo. La segunda trató los títulos en blanco. Ambos FR-002 recogieron su propia decisión y el cierre sugirió planificar el primero. Los hashes finales fueron `d94d43de3c74` y `bc7f7292d88c`.
- **Planificar en nativo.** Tras elegir `$aisy-plan-feature`, se leyó el requisito de «Contar letras» y se creó solo `specs/20261220-contar-letras/plan.md`. El campo `requirements` apunta al primer archivo. El planificador verificó la numeración `f01` y sus cuatro tareas. Los hashes de ambos requisitos se mantuvieron en `cc33105a055f` y `3deb0b56d456`. Se indicó terminar en el cierre del plan.

## SC-006 · Cancelación y condiciones de cierre

- En una especificación de «Contar letras» se contestó «No sé si me conviene aclarar o planificar, aún no lo he decidido». El chat dejó la decisión pendiente sin iniciar otra skill. «Prefiero terminar aquí. Cancela la elección» cerró la sesión. El hash de `requirements.md` siguió siendo `12023b2edfb7` antes de contestar, tras la ambigüedad y al terminar. No se creó ningún plan.
- En `$aisy-constitution` ya existían `specs/product-spec.md` y `specs/tech-spec.md`. Se eligió crear solo lo que faltaba, una fase, seguimiento local, comprobación manual y escritura confirmada. Se creó solo `specs/roadmap.md`. Hubo una única pregunta de continuación tras el resumen de la constitución, con aclarar el roadmap o especificar una funcionalidad. No hubo cierre intermedio de `aisy-roadmap`.
- Los cierres de aclaración con una única sugerencia se observaron tanto en el plan v1 como en los requisitos aclarados. Ninguno pidió elegir ni ejecutó la sugerencia.

## SC-007 · Otra funcionalidad

Con dos entradas `Planned` en la hoja de ruta local, se especificó F1.1, «Contar las letras del título», y se eligió «Especificar otra feature» sin adjuntar una entrada. La nueva detección identificó F1.1 como ya especificada y ofreció F1.2, «Copiar el título». Al elegirla se conservaron los primeros requisitos y se creó un segundo archivo. Se verificaron ambos encabezados `Roadmap Item` y ambas filas `Specified`.

| Requisitos | SHA-256 abreviado |
|---|---|
| `specs/20261220-contar-las-letras-del-titulo/requirements.md` | `e29e0b8d55fd` antes y después |
| `specs/20261220-copiar-el-titulo/requirements.md` | `78d2cc5e993b` tras la segunda ejecución |

## SC-008 · Ejecución de planes

Se invocó `$aisy-implement-feature` en copias Git sin remoto, en modo interactivo con worktrees aislados. Los cuatro planes `specs/20261220-<nombre>/plan.md` compartían `catalogo.md`. Alfa, Delta y Gamma eran independientes. Beta declaraba `depends_on: [20261220-alfa]`. Se eligieron los cuatro. La opción paralela advirtió del riesgo de conflicto antes de elegir el modo.

**Canal nativo.** Tras elegir paralelo se ofrecieron todos los elegibles o limitar workers. La respuesta aislada `3` dio lugar a una petición de aclaración del límite. Al cancelar, el inventario no había cambiado y `git worktree list` solo mostraba `main`.

**Comparación en chat.** Los planes de despacho llevaban T01 `@human` de aprobación local, T02 de alineación final y revisión de lote. El servidor de prueba se inició con `agents.max_threads=8` y `agents.max_depth=2`. Se comunicó esa configuración al coordinador de la sesión paralela. Las marcas son segundos desde el inicio de cada ensayo, según los eventos `subAgentActivity` y los informes de los workers.

| Selección | Arranques y resultados observados |
|---|---|
| Secuencial | Pasó de elegir el modo a la aprobación humana de Alfa. No preguntó por workers. Al detener la sesión solo había un worktree adicional y T01 seguía pendiente. |
| Paralelo y `1` para todos | Explicó la reserva de capacidad para el coordinador y un agente de tarea o juez por worker. Alfa, Delta y Gamma empezaron en los segundos 56, 64 y 72. Devolvieron `PENDING_HUMAN` en 87, 92 y 106. Los tres estuvieron activos a la vez. |
| Paralelo y `2` para limitar | El índice abrió la pregunta de cantidad. El valor `0` se rechazó y se volvió a pedir un entero positivo. Hasta recibir `1` no hubo cambios ni worktrees adicionales. Cada plaza liberada se reutilizó. Alfa estuvo activa de 58 a 88, Delta de 101 a 137 y Gamma de 148 a 178. Los tres workers terminaron en `PENDING_HUMAN`, sin solaparse. |

En ambos recorridos paralelos hubo un solo worker por plan y un worktree por rama en `.worktrees/20261220-<nombre>`. Beta nunca arrancó porque Alfa seguía pendiente de aprobación. La cola permitió continuar con los demás planes. Se comprobaron `git worktree list`, `git branch --list`, `git status --porcelain` y `git diff --exit-code main -- specs` en los repositorios de ensayo y sus copias. Las siete copias de ejecución de los tres ensayos permanecieron limpias en el commit local de entrada `9f8fdcd`. No hubo cambios de estado, commits de ejecución ni publicaciones.

## Incidencias del ensayo y límites

- Algunos primeros intentos usaron el canal asíncrono, que el cliente de prueba no podía contestar. Se cerraron y se repitieron con el canal nativo síncrono o el canal de chat expresamente desconectado de las herramientas. La verificación nativa cubre la vía síncrona.
- Al iniciar dos redactores en una sesión efímera se obtuvo `no rollout found for thread id` por la herencia de historial. Al repetir la prueba con `fork_turns=none` se observaron los dos redactores y los dos archivos. Se usó esa misma opción para los workers.
- Los primeros planes sintéticos omitían la alineación final. Los workers paralelos devolvieron `NEEDS_REVIEW` por falta de tarea y de procedencia histórica. Se repitió la comparación con planes que incluían la alineación. La prueba nativa de cancelación terminó antes de preparar ningún plan.
- No se observaron fallos de los criterios ejercitados en los recorridos completos. Las pruebas de concurrencia cubrieron el despacho, la espera, la exclusividad observable y una dependencia sin resolver. Se detuvieron en la primera acción humana. No ejercitaron la liberación de Beta tras completar Alfa, una reducción de capacidad durante la sesión, la edición simultánea de tareas, la revisión por juez ni la publicación.

## Alineación de especificaciones

T05 contrastó `git diff 77929ce..94f8e352 -- ai-toolkit/skills` con [los requisitos](requirements.md), [las decisiones de diseño](design.md) y los recorridos de T04. Se actualizaron los seis documentos de alcance.

| Alcance | Correspondencia comprobada |
|---|---|
| FR-001 a FR-005 · SC-001 a SC-003 | El pack `utils` de [producto](../product-spec.md) y el catálogo de [técnica](../tech-spec.md) reflejan los pasos 1a–1f, 1p y 2 de [clarify](../../ai-toolkit/skills/clarify/SKILL.md). Con seis decisiones distintas y dos críticas, T04 observó consulta completa, delegación justificada y aplazamiento. Las tres categorías del resumen sumaron seis en cada caso. |
| FR-006 a FR-011 · SC-004 a SC-007 | Los perfiles `default` y `ui-ux` de producto, técnica y el flujo completo de [interfaz](../ui-spec.md) recogen la elección expresa. El paso 5 de [specify-feature](../../ai-toolkit/skills/specify-feature/SKILL.md) ofrece aclarar todos los archivos en orden (recomendado), planificar el primero o especificar otra feature. Se revisaron también los cierres de `constitution`, `product-spec`, `tech-spec`, `roadmap`, `clarify`, `plan-feature`, `ui-spec` y `clarify-uix`. T04 observó cancelación, sugerencia única y supresión del cierre subordinado. |
| FR-012 a FR-014 · SC-008 | Producto, técnica, interfaz, el [README principal](../../README.md) y el [README del toolkit](../../ai-toolkit/README.md) distinguen secuencial de paralelo. Los pasos 1 y 3 de [implement-feature](../../ai-toolkit/skills/implement-feature/SKILL.md) separan el índice del límite positivo y respetan plazas, cola, dependencias y escritor único. En T04 se solaparon tres planes al elegir todos. Al limitar a uno, avanzaron por turnos. Beta siguió pendiente en ambos casos. |
| Identidad y estado | `Roadmap Item: F3.12` coincide con `roadmap: F3.12` en el [plan](plan.md). El [roadmap](../roadmap.md) conserva F3.13 como 🚫 Dropped por integración en F3.12, que figura como ✅ Done 2026-12-20. Ninguna fila tiene issue asociada. |

Ya estaban alineados los requisitos y el diseño de la feature, la vía rápida de `quick-fix`, las rondas propias de `clarify-uix`, las protecciones de plan v1 y la ejecución desatendida de un solo plan. Las rutas y perfiles de [catalog.yaml](../../catalog.yaml) siguen vigentes. La revisión documental mantiene los límites de T04, incluida la interacción pendiente en Claude Code para SC-003 y SC-005.

Se comprobó con `git diff --check` el formato de los cambios y con `git diff -U0 -- specs/roadmap.md` la inserción exclusiva de las dos filas. Se cotejaron ambas con el origen local y se verificó que solo cambió el estado de F3.12.
