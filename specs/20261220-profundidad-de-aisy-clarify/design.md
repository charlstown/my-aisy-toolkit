# Decisiones de interacción

F3.12 reúne dos elecciones consecutivas. Al terminar de especificar, la persona puede iniciar la aclaración con los requisitos recién escritos. Al entrar en `aisy-clarify`, puede decidir qué puntos tratar. El cierre y la entrada respetan el turno individual de Codex.

## Alcance de la unificación

La petición de agrupar funcionalidades pequeñas permite entregar los dos cambios en un solo plan. Se conserva la identidad de F3.12 y se reserva F3.13 como integrada en ella. En [requirements.md](requirements.md), FR-001 a FR-005 conservan los requisitos de profundidad y FR-006 a FR-011 recogen, en orden, los seis de continuación. SC-004 a SC-007 corresponden a los antiguos SC-001 a SC-004 de F3.13.

## Criterios de continuidad

Las siguientes decisiones de planificación aplican las reglas existentes a los casos abiertos en las dos especificaciones de origen.

- **Umbral.** El paso 1b de `aisy-clarify` consulta directamente hasta cuatro puntos. Se conserva el umbral frente a la opción de añadir una pregunta a las sesiones cortas. Con cero puntos rige el cierre vigente.
- **Modos equivalentes.** Cuando hay más de cuatro puntos, se ofrecen solo acciones con efectos distintos. Si todos son críticos, se preguntan todos directamente. Si ninguno es crítico, se ofrecen consulta completa, delegación de los menores y aplazamiento de todos. Se expresa cada efecto directamente para evitar ofrecer «preguntar por 0». Si hay mezcla, se presentan los tres modos y los recuentos de FR-001. Los puntos críticos corresponden a la categoría alta de 1a.
- **Varios documentos.** El cierre actual de `aisy-specify-feature` propone aclarar todos los documentos y planificar el primero. Se mantienen esos destinos y se indica el primer archivo en la propia opción antes de iniciarla. Pedir una segunda selección o planificar todo el lote ampliaría el alcance de una elección que ya tiene destino. Quien elige una nueva especificación inicia la detección de nuevo.
- **Continuaciones aplicables.** Cada skill calcula sus opciones válidas al terminar. La presentación de una recomendación espera una elección expresa. El resultado previo se conserva al cancelar. Un cierre subordinado suprimido deja la decisión al flujo principal. El selector de profundidad solo se evalúa tras entrar en la aclaración.

## Concurrencia de planes

La ampliación solicitada durante la ejecución de F3.12 añade la elección de concurrencia a `aisy-implement-feature`. El primer turno distingue paralelo y secuencial. Solo el paralelo da paso a elegir todos los planes elegibles o un límite simultáneo. Elegir la segunda opción por su índice aún deja pendiente la cantidad. Una respuesta como «limitar a 3» ya aporta el entero. Un límite de uno ocupa una sola plaza. Cancelar o dejar la elección pendiente impide el arranque.

Cada plaza corresponde al worker de un plan. Se respetan la capacidad disponible para delegar tareas y revisiones, la cola de planes elegibles y las dependencias declaradas. «Todos» permite ocupar cada plaza disponible. Las rutas compartidas motivan una advertencia, sin crear dependencias. Se mantienen las excepciones secuenciales de la copia actual, la carpeta local y los entornos sin capacidad de delegación.
