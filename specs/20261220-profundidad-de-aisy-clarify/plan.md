---
aisy_plan: 1
id: 20261220-profundidad-de-aisy-clarify
title: 'f09-Profundidad de aclaración y elección del siguiente paso'
requirements: specs/20261220-profundidad-de-aisy-clarify/requirements.md
issue: null
roadmap: F3.12
branch: 20261220-profundidad-de-aisy-clarify
depends_on: []
---

# Plan · f09-Profundidad de aclaración y elección del siguiente paso

Spec alignment: required
Batch review: required

[Requisitos](requirements.md) y [decisiones de continuidad](design.md). F3.12 integra la selección del siguiente paso y la profundidad de aclaración. Ambas se prueban en el mismo recorrido. Se añade la elección de concurrencia en la ejecución de planes. Se modifica la fuente compartida en `ai-toolkit/skills/<skill>/SKILL.md`. Se mantienen los identificadores, las rutas de `catalog.yaml` y la distribución de los perfiles.

### Decisiones de cobertura

| Comportamiento | Evidencia y límite | Decisión |
|---|---|---|
| Distribución y nombres | `.github/scripts/verify-aisy-install-matrix.ps1` comprueba destinos y hashes de las copias en `.claude` y `.agents` por perfil y pack `utils`. `verify-aisy-prefix.ps1` comprueba prefijos. | Reutilizar ambos en T04. Cubren la instalación y los nombres. |
| Profundidad y edición, FR-001 a FR-005 | Los pasos 1a–1f, 1p y 2 de `clarify` se interpretan durante la sesión. Los scripts de instalación carecen de diálogo y de edición de documentos. | Validación manual de SC-001 a SC-003 en T04. Comparar decisiones, archivos y resumen. |
| Elección y transferencia, FR-006 a FR-011 | El paso 5 de `specify-feature` muestra sugerencias. Solo el entorno real permite observar la pregunta, su respuesta y la entrada de la siguiente skill. | Validación manual de SC-004 a SC-007 en T04. Compartir la ruta de aclaración con SC-001 a SC-003. |
| Concurrencia, FR-012 a FR-014 | La elección y el despacho de `implement-feature` dependen del entorno. | Validación en sesión de SC-008 en T04. |
| Condiciones de cada cierre y legibilidad | Cada skill tiene sus propias salidas. `constitution` suprime la de `roadmap`. El paso 6 de `plan-feature` puede variar según la revisión. | Review · Lote 1 · T01–T06. En la única revisión inicial del paso 4e, el juez nativo contrasta las condiciones de cada salida con su versión previa, claridad y localización de opciones, ausencia de órdenes contradictorias, protecciones, evidencias y alineación. |

### Alcance de validación

T04 ejecuta una vez sobre las fuentes candidatas, desde la raíz, los dos controles locales de distribución.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1
```

La CI obligatoria de la PR en `.github/workflows/verify.yml` vuelve a ejecutar ambos controles y conserva los de registro de ejecución y observabilidad (`verify-execution-record.ps1` y `verify-observability.ps1`). Mantener el flujo completo. Estos controles no ejercitan la conversación de extremo a extremo. Se evita repetirlos localmente en la misma revisión o ampliar los scripts con comparaciones de texto, pruebas de estilo o simulaciones de respuestas.

En esta entrega, ejecutar los recorridos reales solo en Codex sobre proyectos desechables con las skills candidatas. Repartir los casos según el riesgo. Para SC-003 y SC-005, registrar como pendiente la validación en Claude Code. Cuando se disponga de ese entorno, comprobar en una sesión la elección mediante `AskUserQuestion`, la entrada en aclaración y la edición del documento. Los controles de instalación en ambos entornos no acreditan esa interacción.

- Especificar una funcionalidad. Verificar resultado, tres opciones ordenadas y una sola pregunta. Elegir aclarar y comprobar que la ruta llega antes de valorar la profundidad. Con varias salidas, verificar que aclarar recibe todos los archivos en orden y que planificar anuncia y recibe únicamente el primero. Observar los controles propios de la skill iniciada.
- Usar copias de un documento con seis decisiones distintas, dos de criticidad alta y cuatro menores con y sin fundamento. Repetir una anotación y comprobar X = 6, Y = 2 y el orden. En modo completo aplazar expresamente un punto. Al delegar, exigir el motivo de cada cambio y conservar abiertos los casos materiales, sin permiso o sin base. Al posponer los menores, verificar su persistencia. Cotejar el resumen con los cambios y el alcance de archivos. Incluir un plan v1 con progreso previo y comprobar que conserva identidad, estados y evidencias protegidos.
- Comprobar las salidas distintas con cero puntos, cuatro, más de cuatro todos críticos y más de cuatro sin críticos. Cuando Codex carezca de herramienta, responder por índice y con texto libre en preguntas sucesivas, con una sola pendiente.
- Probar una respuesta ambigua seguida de cancelación o fin explícito. Verificar que se conserva el resultado y ninguna skill arranca. Elegir otra feature en un cierre válido y comprobar que la detección reconoce la primera, preserva su archivo y genera uno distinto para la nueva. Observar un cierre con una única opción y la supresión de `roadmap` dentro de `constitution`.
- En Codex con un repositorio desechable, seleccionar varios planes y comparar secuencial con paralelo. Probar todos y límite, el índice de la opción, una cantidad inválida y una válida. Observar cuándo arranca cada worker, la capacidad real y la cola ante dependencias. Evitar cualquier publicación real.

Los delegados devuelven evidencias y dejan los detalles extensos en `verification.md` junto a este plan. Registrar revisión, entorno, comandos, entradas, rutas, resultados y límites. Si falta un entorno, identificar los criterios pendientes sin atribuirles éxito. El recorrido usa la revisión local y puede terminar antes de publicación.

### Compatibilidad

Los planes de ensayos de Claude Code, limpieza de copias y actualización del perfil de Codex cubren otros comportamientos. El de observabilidad puede modificar las mismas instrucciones. Conservar, cuando existan, el registro y las evidencias del resultado de cada invocación antes de encadenar la siguiente. La revisión efectiva de `plan-feature` determina sus salidas, sin esperar a #100 ni a la PR #103. Ningún paso depende de publicar otro plan.

## Lote 1 · Elegir la continuación y la profundidad de aclaración

- [x] T01 · @code-developer · Aplicar el modo elegido a los puntos abiertos: En `clarify` 1a–1f, 1p, 2 y restricciones, deduplicar X, contar Y de criticidad alta y sustituir las cuotas por los modos de FR-001 según los umbrales de diseño. Consultar todos o solo los críticos en orden descendente. Resolver solo menores delegados y justificar cada cambio con el documento o repositorio. Dejar abiertos los aplazados y los que requieran información, permiso o una decisión material. Distinguir persona, skill y pendientes en documento y resumen.
  - Check: Trazar las ramas de cero, hasta cuatro, todos altos, ninguno alto y mezcla. Verificar turnos nativos y alternativa de Codex, alcance de edición, motivos de pendientes y protecciones de tareas v1. Mantener intacta la profundidad propia de `clarify-uix`.
  - Evidence: `git diff --check HEAD` y `git diff --quiet HEAD -- ai-toolkit/skills/clarify-uix/SKILL.md` dieron 0. `python -X utf8 -` validó YAML y paso 3 intacto. Revisión estática de las cinco ramas, turnos y protecciones v1.
- [x] T02 · @code-developer · Preguntar cómo continuar cuando haya varias opciones: Adaptar los cierres de `constitution`, `product-spec`, `tech-spec`, `roadmap`, `clarify`, `plan-feature`, `ui-spec` y `clarify-uix`. Tras comunicar un resultado válido con cierre habilitado y varias opciones, preguntar una vez en el idioma de la persona mediante AskUserQuestion o el mecanismo nativo de Codex. Sin herramienta en Codex, ofrecer índices y texto libre. Iniciar solo la opción explícita con su contexto y controles.
  - Check: Una pregunta pendiente incluso si el envío es asíncrono. La ambigüedad espera y la cancelación o fin conserva el resultado. Revisar salidas sin opciones, únicas, interrumpidas o suprimidas y las condiciones vigentes de `plan-feature` y `roadmap`.
  - Evidence: `git diff --check d7ced71 -- ai-toolkit/skills` sin errores. `git diff --stat d7ced71` muestra solo las ocho skills de T02. Revisados cierres, supresiones y controles. Pendientes las pruebas de sesión de T04.
- [x] T03 · @code-developer · Conectar la especificación con sus tres destinos: Aplicar el mismo protocolo al paso 5 y restricciones de `specify-feature`. Ofrecer primero `aisy-clarify` con «recomendado» visible para todos los requisitos en orden, luego `aisy-plan-feature` indicando el primer archivo y después «Especificar otra feature». En este último caso iniciar una sola ejecución con entrada nueva o descubrimiento habitual, conservando resultados y deduplicación.
  - Check: El resumen identifica las rutas. La recomendación espera una decisión. Solo aclarar abre el flujo de profundidad. Planificar recibe el destino anunciado y una nueva especificación conserva la anterior sin repetir automáticamente la invocación.
  - Evidence: `git diff --check -- ai-toolkit/skills/specify-feature/SKILL.md` salió con código 0. Revisadas las tres rutas del paso 5 y la espera de una elección explícita. La validación en sesión corresponde a T04.
- [x] T06 · @code-developer · Elegir la concurrencia de los planes en paralelo: En la fuente compartida de `implement-feature`, sustituir el máximo fijo de dos en descripción, selección de modo y despacho. Tras elegir paralelo, preguntar por todos los elegibles o un límite de workers. Distinguir índice y cantidad, pedir el entero positivo si falta y aclarar respuestas inválidas antes de empezar. Mantener advertencia de conflictos, excepciones secuenciales, dependencias, capacidad real y un escritor por worktree.
  - Check: Revisar turnos de Claude Code y Codex, espera de respuestas, explicación del límite efectivo y entrada desde la cola al quedar plazas. Verificar que la opción de todos carece de máximo fijo.
  - Evidence: `git diff --check -- ai-toolkit/skills/implement-feature/SKILL.md` salió con 0 y PyYAML validó la cabecera. `git diff --unified=0` confirmó turnos, distinción de índice y cantidad, aviso de conflictos y cola según capacidad para agentes y juez.
- [x] T04 · @tester · Validar la distribución y las decisiones en sesión: Ejecutar los controles locales y los recorridos manuales del preámbulo sobre el resultado conjunto de T01–T03 y T06. Documentar en `verification.md` las evidencias por criterio, los cambios observados en archivos, las continuaciones iniciadas y las limitaciones reales.
  - Check: Relacionar SC-001 a SC-008 con resultados de Codex, incluidos el mecanismo nativo, la alternativa conversacional, cancelación, rutas múltiples y protección del plan v1 y concurrencia. Distinguir fallos y casos sin ejecutar. Dejar pendiente la parte de Claude Code en SC-003 y SC-005.
  - Evidence: [Validación en sesión](verification.md)
- [x] T05 · @code-developer · Alinear las especificaciones con la entrega: En la rama de la feature y antes de publicar, comparar lo implementado con `specs/product-spec.md` (utils, default y ui-ux), `specs/tech-spec.md`, F3.12 de `specs/roadmap.md`, `specs/ui-spec.md` (flujo completo y vía rápida) y las demás especificaciones afectadas, incluidos ambos README. Actualizar lo necesario para reflejar el comportamiento entregado y conservar F3.13 como Dropped.
  - Check: Identificar los documentos actualizados y los que ya estaban alineados, con evidencia de la correspondencia de modos, continuaciones y concurrencia. Confirmar el vínculo de F3.12 o registrar la ausencia de ítem enlazado si procede.
  - Evidence: [Alineación de especificaciones](verification.md#alineación-de-especificaciones)
