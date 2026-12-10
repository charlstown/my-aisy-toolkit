# Diseño 004 · Identidad y transición de planes v0 a v1

[Requisitos](requirements.md) · [Plan](plan.md) · Tarea T01

## Evidencia de partida

La revisión Git `15af53f` conserva los planes 001 y 003 retirados posteriormente por la PR #71. Se pueden consultar mediante `git show 15af53f:<ruta>`.

| Plan histórico | Estructura observada | Consecuencia para la transición |
|---|---|---|
| `specs/001-permitir-instalacion-personalizada-para-otras-plat/` | Plan sin frontmatter, rama en el encabezado y ocho tareas con agente bajo lotes numerados, sin `Txx`. El título menciona #68 y los requisitos tienen su URL canónica. | Derivar el issue de `Source Issue:`. Conservar el estado y enlazar evidencia de la revisión pertinente. La verificación inicial es parcial y una sección posterior amplía lo comprobado. |
| `specs/003-anadir-observabilidad-local-por-hooks-al-paquete-d/` | Plan sin frontmatter, rama en el encabezado y nueve tareas con agente bajo lotes numerados, sin `Txx`. Los requisitos declaran la URL de #65. Hay `design.md` y `verification.md` independientes. | Conservar el detalle de diseño y reutilizar las entradas de evidencia que correspondan a cada tarea y revisión. Una referencia a otra issue dentro de una tarea carece de autoridad para identificar el plan. |

Estos dos planes son evidencia de formato, no candidatos pendientes que deban reabrirse.

## Identidad y precedencia

| Dato | Fuente que manda | Decisión |
|---|---|---|
| Identidad de la feature | El `id` v1 existente o el ID asignado al crear o migrar el plan | `aisy-specify-feature` usa `YYYYMMDD-slug` con un máximo de 40 caracteres. Ante colisión, conserva el anterior, usa el primer sufijo libre desde `-2` y acorta el slug si hace falta reservar ese espacio. Una carpeta nueva se llama como su ID. La migración de un plan numerado conserva su ruta histórica. Si no hay plan v1 previo y el nombre de la carpeta no es un ID v1 válido (`^\d{8}-[a-z0-9]+(-[a-z0-9]+)*$`, máximo 40 caracteres), `aisy-plan-feature` y la migración proponen el ID desde `Created:` de los requisitos y el slug con esas reglas de colisión y longitud, conservando la ruta y la rama históricas. |
| Issue | La URL canónica de `Source Issue:` en `requirements.md` | `aisy-plan-feature` deriva el número o escribe `null` si falta el campo. Ante discrepancia con un frontmatter anterior, se informa y se usa el requisito. Los números citados en prosa se conservan como contexto. |
| Ítem del roadmap | `Roadmap Item:` de `requirements.md` | Va justo debajo de `Source Issue:` o de `Feature Branch:` si falta el issue. Su forma es `^[FP]\d+\.\d+$`, se conserva al mover el ítem de fase y queda reservada al retirarlo. El frontmatter copia el ID literal o escribe `null`. |
| Rama y requisitos de un plan | `branch` y `requirements` de un plan v1 válido | `branch` es el nombre de la rama declarada, que puede no existir hasta la implementación. `requirements` se expresa como ruta relativa a la raíz del repositorio. Uno y otro pueden conservar nombres históricos tras una migración. El nombre del directorio o el título no sustituyen a estos campos. |
| Dependencias entre planes | `depends_on` del frontmatter | La lista contiene IDs canónicos de planes, distintos de IDs de roadmap, issues, ramas y números de tsk. Una referencia debe verificarse por ID antes de registrarla. Si un plan dependiente utiliza una entrega ya integrada, conservar una referencia Git verificable al plan completo mientras siga declarada esa dependencia. |

Al descubrir planes, enumerar `git worktree list --porcelain` y buscar `specs/*/plan.md`. Agrupar las copias v1 por ID dentro del repositorio. Para un ID y una ruta conocidos se prefiere, por orden, el worktree de la rama declarada, el archivo obtenido con `git show <rama>:<ruta>` y la copia del árbol principal. Leer el plan y sus requisitos desde la misma copia. Si la copia preferida existe pero resulta inválida, comunicar el problema antes de considerar cualquier acción sobre el plan. Esta precedencia no suma estados de copias distintas.

Al editar, `aisy-clarify` anuncia la ruta efectiva y distingue tres casos: (a) existe un worktree con la rama declarada, y se edita ahí; (b) la rama declarada aún no existe, y la copia de trabajo es la del checkout actual, cuya ruta se anuncia; (c) la rama existe pero no tiene worktree, y no se escribe en la copia de otro árbol hasta que la persona haga checkout, cree un worktree o confirme explícitamente. Las copias obtenidas mediante `git show` sirven para consultar. Si el directorio, los requisitos y Git dejan varias ramas plausibles, solicitar confirmación de la rama correcta antes de escribir.

## Ejemplo canónico de v1

Ejemplo ilustrativo para `specs/20261210-contrato-plan/plan.md`. Los requisitos de ejemplo declaran `Feature Branch: feature/contrato-plan`, `Source Issue: https://github.com/equipo/demo/issues/42` y `Roadmap Item: F1.2`, en ese orden. Las tareas representan un plan en curso. Un plan recién generado comienza con todas las tareas en `[ ]`.

```markdown
---
aisy_plan: 1
id: 20261210-contrato-plan
title: Contrato de plan
requirements: specs/20261210-contrato-plan/requirements.md
issue: 42
roadmap: F1.2
branch: feature/contrato-plan
depends_on: []
---

# Plan · Contrato de plan

El diseño y la evidencia ampliada pueden mantenerse junto al plan.

## Lote 1 · Contrato

- [x] T01 · @tester · Verificar la gramática: comprobar el formato desde la skill de planificación.
  - Evidence: [Resultado de comprobación](verification.md#gramática)
- [-] T02 · Retirar el ejemplo anterior: dejar únicamente el artefacto vigente.
  - Reason: Su contenido ya figura en la guía compartida.

## Lote 2 · Transición

- [blocked] T03 · @tester · Revisar un plan migrado: comprobar los identificadores y la evidencia original.
  - Reason: Falta la evidencia que acredita una tarea histórica completada.
- [ ] T04 · @judge · Revisar la entrega: cotejar el plan y los resultados.
  - Check: El agente de revisión puede seguir los enlaces de evidencia.

## Dudas

- [ ] Doubt: Revisar el texto del ejemplo de documentación.
```

La última casilla es una nota y queda fuera del progreso. El lector normaliza `[X]` como completada, pero una salida nueva usa `[x]`. Los lotes se numeran desde 1. Los `Txx` son únicos en el plan y el orden del archivo marca el recorrido. Al editar, cada alta toma el mayor ID más uno. Al alcanzar `T99`, el trabajo adicional se tramita en otro plan. Una tarea incluye como máximo una sublínea contigua por etiqueta. `[x]` requiere `Evidence`, mientras `[blocked]` o `[-]` requieren `Reason`. `[ ]` admite `Check`.

`aisy-plan-feature` contrasta el frontmatter, la gramática, la unicidad y los límites durante el paso 5a. El máximo son 99 tareas y 8.000 caracteres de preámbulo. El detalle que exceda ese límite puede ir en `design.md`. Si el plan es válido pero ya contiene progreso, se conserva y se remite a `aisy-clarify`. `aisy-clean-feature` clasifica como completo un plan con al menos una tarea identificada y solo estados `[x]` o `[-]`. La revisión de los demás criterios de cierre sigue siendo obligatoria.

La proyección JSONL toma el estado de una sola copia efectiva y no guarda contadores en el frontmatter. Con el ejemplo anterior, el registro de plan y uno de sus cuatro registros de tarea serían:

```jsonl
{"kind":"plan","repo":"equipo/demo","plan":"20261210-contrato-plan","grammar":1,"issue":42,"roadmap":"F1.2","branch":"feature/contrato-plan","source":"worktree","total":4,"done":1,"dropped":1,"blocked":1,"pending":1,"complete":false}
{"kind":"task","plan":"20261210-contrato-plan","task":"T03","batch":2,"agent":"tester","state":"blocked","title":"Revisar un plan migrado","reason":"Falta la evidencia que acredita una tarea histórica completada."}
```

Solo se proyectan planes v1 válidos; los v0 y las versiones posteriores a 1 no. `repo` es `owner/name` del remoto `origin` si es reconocible y `null` en otro caso. `grammar` es el valor de `aisy_plan` y `plan` es el `id`. `task` es el `Txx`, `batch` el entero N del encabezado de lote, `title` el nombre de la tarea antes de `:` y `agent` el agente sin `@`. `state` refleja el contenido normalizado de la casilla (`" "`, `x`, `blocked`, `-`). Se escribe un registro por tarea, con `null` para `agent` o `reason` si no constan. `source` distingue `worktree`, `branch` y `main`. El lector externo puede emitir los registros por stdout. El toolkit publica el contrato sin incorporar un lector ejecutable. T19 queda fuera de esta entrega.

## Migración autorizada de un plan pendiente

1. Identificar la copia de trabajo seleccionada según los tres casos de edición de `aisy-clarify`, su ruta y el `requirements.md` que le corresponde. Mostrar esa ruta y qué se va a convertir. La consulta habitual de v0 es de solo lectura y de mejor esfuerzo. Una versión posterior a v1 se omite con aviso.
2. Obtener autorización explícita de la persona responsable antes de modificar el archivo. Usar la fecha de creación constatada en los requisitos para proponer el ID; si no se puede constatar la fecha, la rama o la identidad, aclararlas antes de convertir. Mantener el nombre de la rama y la ruta numerada cuando se migra una feature existente.
3. Reservar los `Txx` que ya identifiquen tareas en el borrador, conservar su correspondencia con los hilos de tsk y asignar a las tareas antiguas sin ID el primer identificador libre desde `T01` en orden de lectura. Preservar el orden, agente, descripción, estado y evidencia. Si no está claro si una casilla es una tarea o una duda, pedir confirmación antes de incorporarla al progreso. Si un texto conservado supera los límites de v1, el original completo pasa a `design.md` bajo un encabezado por tarea y la línea queda resumida con un enlace. Esa reescritura se muestra en la propuesta que se autoriza.
4. Recuperar la evidencia comprobable de las tareas completadas y el motivo de los estados que lo exigen. La evidencia puede enlazar a una entrada verificable de `verification.md` o a los resultados registrados. Si falta evidencia, pedirla sin rebajar el estado ni dar la migración por terminada.
5. Validar la propuesta completa con las mismas reglas de v1, comprobar que la copia de trabajo de origen sigue siendo la seleccionada y aplicar la conversión solo en esa copia. Hasta entonces se conserva el v0. Si falta autorización, hay cambios concurrentes o subsisten ambigüedades, detener la conversión y conservar la copia inicial.

## Fronteras de integración

| Feature | Entrega que toma del contrato |
|---|---|
| 005 | `aisy-implement-feature` consume rama, ID, dependencias, estados y evidencia. Gestiona importación, escritor por plan, commits por tarea, recuperación y dependencias ausentes, bloqueadas o cíclicas. |
| 006 | `aisy-roadmap`, `aisy-specify-feature` y `aisy-clean-feature` usan el ID estable del ítem y los vínculos. La evolución por fases, auditoría de entrega y edición de `Done` corresponden a 006. |
| 007 | El juez, el registro `progress.md`, la aprobación del lote y el ejecutor desatendido se añaden después de 005. Un bloqueo de lote pertenece a ese flujo. |
| 008 | El descubrimiento nativo, el fallback de planner y los ajustes de referencias y políticas de ejecución se resuelven en 008. 004 verifica la ruta de planificación con un planner nativo disponible. |

La comprobación de T01 compara los artefactos históricos y valida el ejemplo documental. Las ejecuciones representativas de las skills quedan para el lote de verificación del plan 004.
