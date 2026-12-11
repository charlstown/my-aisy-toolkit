# Plan 005 · Estado fiable y evidencia en implement-feature

Rama: `005-estado-fiable-y-evidencia-en-implement-feature`
Depende de: 004 integrada

Los requisitos están en [requirements.md](requirements.md). La copia registrada en el worktree de la rama declarada es la referencia de ejecución. El historial conserva cada resultado junto con la evidencia o el motivo del bloqueo.

Este borrador usa el formato vigente. Antes de ejecutar, incorporar a su worktree el estado de `main` que incluye la PR #71 y la entrega 004. Migrar explícitamente este borrador a v1 en su rama activa, con autorización, conservando ruta histórica, `Txx`, estados y evidencia. La entrega 004 es un prerrequisito de integración que se verifica en la base. Si su plan ya se retiró, la historia de integración acredita la entrega. `depends_on` referencia por ID canónico los planes que todavía deban resolverse durante la ejecución. La migración requiere resolver la evidencia histórica faltante antes de continuar.

## Decisiones de cobertura

| Resultado | Evidencia actual | Decisión | Riesgo cubierto |
|---|---|---|---|
| FR-001–FR-004 y SC-001. Importación, escritor y commit | `implement-feature` deriva la rama del directorio, escribe el estado en la coordinación paralela y en su worker, confirma por lotes y ordena quitar el worktree con `--force`. Las verificaciones declaradas en CI no ejercitan estas operaciones. | Manual con Git y worktrees de prueba. | Importar de forma incompleta, sobrescribir progreso o perder cambios ajenos al orquestar y finalizar. |
| FR-003, FR-005–FR-006 y SC-002. Evidencia y reanudación | Los pasos 4c y 4f aceptan resultados textuales y hoy seleccionan tareas mediante casillas pendientes ordinarias. El plan histórico de 001 marcó una tarea como completa con verificación parcial. | Manual con el flujo real e interrupción controlada en un repositorio de prueba. | Confirmar progreso sin evidencia, saltarse un bloqueo o duplicar una tarea cuyo commit quedó pendiente. |
| FR-007–FR-009 y SC-003–SC-004. Dependencias, contexto y PR | Los pasos 1–2 infieren dependencias y rama, el paso 4a toma las primeras 40 líneas y el 5b cierra issues por coincidencia con `> GitHub: #N`. El flujo de títulos de PR verifica prefijos, independientemente de ese cierre. | Manual para el flujo. Reutilizar CI para contrato de publicación y distribución. | Despachar planes afectados, pasar tareas ajenas al agente o cerrar el issue antes de la auditoría. |

## Lote 1 · Selección e importación

- [x] @architect · T01 Definir el protocolo de persistencia: delimitar el escritor por modalidad, los cambios que pertenecen a cada tarea y los puntos observables que permiten distinguir importación, resultado pendiente de commit y resultado ya registrado. Concretar los recorridos de reanudación sin perder trabajo local ajeno.
  - Evidence: [Protocolo de persistencia](design.md), con los comandos Git comprobados en un repositorio desechable (git 2.52.0).
- [x] @code-developer · T02 Resolver selección y dependencias con v1: leer la copia activa y los campos `branch` y `depends_on`, contar `[ ]` y `[blocked]` al descubrir planes, respetar la migración 004 y señalar dependencias ausentes, bloqueadas o cíclicas afectando solo a los planes que dependan de ellas.
  - Evidence: `grep -nE '\{prefix\}|checkout -b|fallback mode'` sobre la skill: sin coincidencias (salida 1); `verify-aisy-prefix.ps1`: salida 0.
- [x] @code-developer · T03 Importar y reutilizar la copia del worktree: registrar la carpeta seleccionada antes de despachar la primera tarea, incluyendo archivos aún no confirmados en origen. Reusar una copia válida divergente e informar la divergencia. Si la importación quedó incompleta o no es acreditable, detenerse sin sobrescribir.
  - Evidence: Step 2b valida rama, identidad y blobs y conserva las copias ambiguas. git diff --check y 12 comprobaciones estáticas correctas.

## Lote 2 · Despacho, escritura y reanudación

- [x] @code-developer · T04 Acotar despacho y escrituras: dar al agente solo el frontmatter, la cabecera y el bloque de su tarea con la ruta de requisitos y el directorio de trabajo. Asignar la escritura al orquestador secuencial o al worker del plan en paralelo. El orquestador paralelo recopila resúmenes.
  - Evidence: Protocolo compartido, un escritor por plan y contexto mínimo por tarea. Fallback secuencial explícito. git diff --check y 15 aserciones estáticas correctas.
- [x] @code-developer · T05 Registrar evidencia y confirmar por tarea: evaluar `STATUS:` y `EVIDENCE:`, incluida confirmación humana para `@human`. Usar el reintento disponible para completar informes insuficientes. Escribir solo el bloque afectado, registrar `[blocked]` y su motivo al agotarlo, y confirmar el plan y los cambios de la tarea con el mensaje requerido.
  - Evidence: STATUS/EVIDENCE, un reintento y commit por bloque revisados. git diff --check, 12 invariantes, 3 ejemplos y protección de índice y plan verificados.
- [x] @code-developer · T06 Resolver un commit pendiente antes de continuar: distinguir historial ya confirmado, resultado coherente aún sin commit y resultado ambiguo. Reintentar el mismo commit sin repetir la tarea si corresponde o pedir revisión. Luego reanudar por el primer `[ ]` o `[blocked]` de la copia del worktree.
  - Evidence: Recuperación antes del despacho. Git desechable verificó fallo de hook, conservación de índice y reintento; git diff --check correcto.
- [x] @code-developer · T07 Finalizar conservando la trazabilidad: aplicar en ambos modos la convención vigente de la PR y referenciar el issue sin cierre automático para reservarlo a `clean-feature`. Retirar el worktree solo cuando corresponda y Git lo permita sin `--force`. Preservar el directorio ante bloqueos, commits pendientes o rechazo de Git.
  - Evidence: Finalización compartida, PR verificable, issue abierto y retirada sin force. git diff --check y 13 reglas estáticas correctas.

## Lote 3 · Verificación y revisión

- [x] @tester · T08 Verificar persistencia y fallos reales de Git: ejecutar planes en repositorios desechables, incluyendo importación sin commit en origen, escritor único, informe insuficiente, aborto antes del commit, reanudación ordenada y conservación del worktree. Confirmar con historial y diff que cada resultado queda en su rama.
  - Evidence: [verification.md](verification.md) documenta importación, fallo de hook y recuperación, y carrera de índice corregida con Git real. E2E pendiente.
- [x] @tester · T09 Verificar dependencias, despacho y entrega: seleccionar planes con problemas de dependencia y un plan independiente, revisar la rama y el contexto recibido por cada agente y comprobar en un repositorio de prueba autorizado que la PR deja abierto el issue vinculado.
  - Evidence: [verification.md](verification.md) registra rama y push local, dependencias y despacho simulado. PR e issue reales sin verificar.
- [x] @judge · T10 Revisar las dos rutas del orquestador: comprobar que la selección, escritura, evidencia y finalización comparten las garantías de 004 y que los límites de la tarea y del commit protegen cambios no relacionados.
  - Evidence: Juez PASS tras revisar índice temporal, entrega reanudable y dependencias. git diff --check correcto; E2E pendiente.

## Alcance de validación

En copias Git desechables con las skills de 004 integradas, ejecutar `aisy-implement-feature` con un plan de dos tareas y trabajo de origen aún no confirmado. Observar los cambios con `git -C <worktree> status --short`, `git -C <worktree> log --oneline` y `git -C <worktree> show --stat HEAD`. Cubrir por separado un reintento por evidencia y la confirmación humana. Forzar un fallo del commit mediante un hook local inocuo disponible solo en el repositorio desechable, retirarlo y reanudar para comprobar que se confirma el trabajo preservado sin volver a despachar la tarea. Usar una divergencia ambigua para verificar que se solicita revisión y conservar un worktree con cambios locales que impidan su retirada. Verificar que la copia de origen mantiene su estado.

En un recorrido paralelo, usar ramas declaradas distintas de las carpetas para comprobar que los workers escriben sus propios estados sin que el coordinador vuelva a copiarlos. Probar una dependencia ausente, una bloqueada y una cíclica con un representante de cada clase, conservando el avance de una independiente. Revisar una entrega en un repositorio de prueba con issue y PR autorizados. Si esa superficie no está disponible, registrar la verificación de entrega como pendiente. No cerrar issues reales durante el escenario de prueba.

Conservar las comprobaciones obligatorias de `.github/workflows/verify.yml` y de títulos de PR. La matriz de instalación y la verificación del prefijo cubren la distribución y las rutas de skills. La observabilidad y las comprobaciones estáticas del repositorio no acreditan el comportamiento del orquestador. No se propone añadir suites para texto interpretado por el agente. Una ejecución más amplia local se justifica si cambian la infraestructura de instalación, el catálogo o el runner.
