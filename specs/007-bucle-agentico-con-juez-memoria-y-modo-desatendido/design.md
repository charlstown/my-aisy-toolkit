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

El escritor añade la marca por primera vez al adoptar un plan v1 para ejecución bajo 007, antes del primer despacho y después de importar o recuperar su copia conforme a 005. Registra la marca mediante el protocolo de árbol validado de 005, con una modificación circunscrita al preámbulo. Un plan anterior que solo se consulta, finaliza o limpia sin haber sido adoptado conserva su comportamiento. Una ejecución reanudada bajo 007 debe reconstruir las bases de los lotes anteriores a partir de resultados verificables de 005. Si falta esa evidencia, el escritor deja el plan pendiente de revisión antes de despachar. Las ediciones posteriores conservan la marca. Si desaparece pero consta en la rama o hay un registro 007 del mismo plan, se considera una inconsistencia pendiente de revisión.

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
5. Con `CHANGES_REQUESTED`, dirigir cada hallazgo a la tarea y al agente responsables cuando haya evidencia suficiente. La corrección se registra en la misma rama y la siguiente ronda revisa el intervalo completo desde la misma base. Un fallo de invocación usa una ronda, igual que un resultado inválido. Cada ciclo tiene como máximo dos intentos iniciados.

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
