# Roadmap por fases con ciclo de vida
Feature Branch: 006-roadmap-por-fases-con-ciclo-de-vida

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b3-roadmap-specs (T26, T27, T28, T29, T10, T30)

## User Scenarios & Testing (mandatory)

### User Story 1 - Planificar y actualizar por fases (Priority: P1)

Como responsable del proyecto, quiero consultar el objetivo, el trabajo y las condiciones de cierre de cada fase abierta y conservar un resumen de las cerradas para usar el mismo roadmap después del primer hito.

Why this priority: La estructura y sus estados son el contrato que comparten las skills que escriben el roadmap.

Independent Test: Abrir la fase siguiente de un roadmap que ya tiene una fase cerrada y comparar el archivo antes y después, incluidos los IDs de las filas que ya existían.

Acceptance Scenarios:

1. Dado un TechSpec con PoCs explícitas, cuando se crea el roadmap, entonces la fase 0 referencia sus decisiones en el TechSpec y cada fase abierta presenta su objetivo, su tabla de ítems y sus condiciones de cierre.
2. Dado un roadmap existente con fases cerradas, cuando el usuario elige abrir, cerrar o replanificar una fase, entonces se conserva el historial cerrado y los ítems preexistentes mantienen sus IDs.
3. Dado un roadmap existente, cuando el usuario elige `Regenerate all` en `constitution`, entonces `roadmap` se ejecuta en modo actualización y conserva el historial del archivo.

### User Story 2 - Vincular una especificación con el roadmap (Priority: P1)

Como persona que especifica una feature, quiero poder partir de una fila planificada o de un issue abierto y vincular el resultado con una sola fila del roadmap.

Why this priority: El roadmap se mantiene al día cuando especificar una feature actualiza su estado o añade una fila para ella.

Independent Test: Especificar una feature en un repositorio donde el mismo issue figura en el roadmap y en GitHub. Revisar la selección de candidatas, el `requirements.md` y la fila resultante.

Acceptance Scenarios:

1. Dado un issue abierto que también está enlazado desde una fila `Planned`, cuando `specify-feature` descubre candidatas, entonces lo presenta una sola vez. Al especificarlo, escribe el ID de la fila y la URL canónica en `requirements.md` y pasa la fila existente a `Specified`.
2. Dado un roadmap sin fase activa, cuando se especifica una feature que aún carece de fila, entonces el orquestador promueve la primera fase `Planned` o crea la siguiente fase si no hay ninguna planificada. Añade la fila una sola vez y avisa si la fase activa supera las 15 filas.

### User Story 3 - Registrar la entrega y conservar las decisiones (Priority: P1)

Como persona que limpia una feature entregada, quiero que la auditoría vea el cambio real, preserve las decisiones técnicas y registre la entrega en la fila vinculada.

Why this priority: La limpieza puede perder decisiones de diseño o afectar al issue equivocado si se basa únicamente en los documentos de la feature.

Independent Test: Revisar la limpieza de una feature cuyo código cambió fuera de `specs/`, cuyo plan cita varios issues y cuyo diseño recoge una decisión técnica que aún no está en el TechSpec.

Acceptance Scenarios:

1. Dado un plan completado con un `Source Issue:` inequívoco y otras referencias numéricas en su texto, cuando `clean-feature` cierra el issue asociado, entonces toma como destino la URL declarada, edita solo la celda `Status` de la fila vinculada a `✅ Done YYYY-MM-DD` y pregunta una sola vez por el cierre de fase si es la última entrega pendiente.
2. Dado un `design.md` con decisiones arquitectónicas y una PR que cambia archivos fuera de la carpeta de la feature, cuando se ejecuta la limpieza, entonces la auditoría considera el diff de la PR y las secciones indicadas en `Spec impact`, aunque se haya retirado la rama original. Las decisiones aplicables se incorporan a `specs/tech-spec.md` antes de eliminar el diseño.
3. Dada una fila sin issue o con el issue ya cerrado, cuando el plan está completo y la auditoría aprueba la entrega, entonces la fila pasa a `Done` solo si se verifica la PR fusionada o el commit de entrega en la rama de integración.
4. Dada una feature sin PR y sin referencias verificables de base y punta, cuando se intenta auditar la entrega, entonces la auditoría queda pendiente y se conserva la carpeta.

### User Story 4 - Migrar el roadmap del toolkit (Priority: P2)

Como responsable del toolkit, quiero adoptar la nueva estructura en el roadmap del repositorio y conservar el estado real de las entregas ya registradas.

Why this priority: La migración aplica el contrato al propio repositorio y depende del estado que deje la limpieza de las features 001 y 003.

Independent Test: Comparar el roadmap previo a la migración con sus fases abiertas y su historial después de aplicar el nuevo formato, cotejando las filas y carpetas que existan en ese momento.

Acceptance Scenarios:

1. Dados los ítems completados de la fase 1, cuando se migra el roadmap, entonces se condensan en su entrada de `Closed phases` y los issues históricos que carecían de fila siguen localizables en Git, los tags y GitHub.
2. Dado el roadmap de `main` tras la PR #71, cuando se migra, la entrada histórica de la fase 1 recoge F1.7 y F1.8 como entregas posteriores a su cierre original. Conservan sus IDs y su condición de entregadas en el historial.

## Edge Cases

- Una fila `Specified` sin carpeta que la referencie vuelve a ser candidata. Si existe una carpeta con el mismo `Roadmap Item:` o `Source Issue:`, se detecta la duplicidad antes de generar otro requisito.
- En un repositorio sin GitHub, las filas del roadmap siguen siendo candidatas y la celda `Issue` usa `—`.
- Una carpeta anterior a este contrato puede carecer de `Roadmap Item:`. La URL canónica permite buscar su fila. Si la fila es ambigua, se informa y se evita actualizarla por aproximación.
- Si el plan contiene `[blocked]` o falla el cierre del issue asociado, la fila no pasa a `Done`.
- Si ya no existen las carpetas 001 y 003 al migrar, se utiliza la evidencia disponible en el roadmap y Git para determinar su estado.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `roadmap` debe mantener un único `specs/roadmap.md` en Markdown. La metadata incluye `Owner`, `Created`, `Updated`, `Parent specs` y `Tracking`. La plantilla retira `Notes`, las secciones `Tracking`, `Vision`, `Overview`, el grafo global, `Gates` y `Out of Roadmap`. Las cabeceras y los tokens van en inglés y el texto en el idioma del usuario.
- FR-002: El roadmap debe admitir como máximo una fase `🟢 Active`. Solo las fases activas y planificadas tienen tablas de ítems, con columnas `ID | Feature | Depends on | Status | Issue`, objetivo `Goal` y lista propia `Gate`. La celda `Feature` tiene hasta 12 palabras y se escribe una sola vez. Los estados son `⏳ Planned`, `📝 Specified`, `✅ Done YYYY-MM-DD` y `🚫 Dropped`. Se interpretan por su palabra, con independencia del emoji.
- FR-003: `roadmap` debe incluir `## 🧪 Phase 0 — PoCs` cuando el TechSpec define PoCs explícitas. Las filas usan IDs `P0.n` y enlazan a su sección en `tech-spec.md`. Al cerrar una fase, el detalle se condensa en una fila de `🗄️ Closed phases`, con columnas `Phase | Name | Items | Closed | Gate`.
- FR-004: Al abrir un roadmap existente, `roadmap` debe preguntar si se abre la fase siguiente, se cierra la activa o se replanifica. Debe conservar los IDs ya asignados y las entradas de fases cerradas. Puede añadir trabajo a partir de los specs o de issues abiertos elegidos por el usuario.
- FR-005: En el descubrimiento sin fuente explícita, `specify-feature` debe consultar conjuntamente el roadmap y los issues abiertos cuando GitHub esté disponible. Debe aceptar filas `Planned`, filas `Specified` sin carpeta e issues abiertos, deduplicar por URL de issue y trasladar una URL canónica de la fila al campo `Source Issue:`.
- FR-006: `specify-feature` debe resolver o asignar el ID del ítem en el paso de asignación, escribir `Roadmap Item:` conforme al contrato 004 y detectar duplicados por `Roadmap Item:` o `Source Issue:`. Tras generar los requisitos, su orquestador debe añadir la fila que falte o pasar la existente a `Specified`. Si falta una fase activa, debe promover la primera fase `Planned` o crear `Phase N+1 — *TBD*`. Debe avisar cuando la fase activa supere las 15 filas.
- FR-007: `clean-feature` debe obtener el issue asociado de `Source Issue:` y, si falta ese dato, de la celda `Issue` de la fila vinculada. Debe eliminar la búsqueda por coincidencias numéricas en texto libre.
- FR-008: `clean-feature` debe actualizar el roadmap mediante una edición de la celda `Status` fuera de la auditoría y alineación de specs raíz. Con un plan completo y una auditoría aprobada, escribe `✅ Done YYYY-MM-DD` tras cerrar el issue asociado si estaba abierto. Si no hay issue o ya estaba cerrado, solo escribe `Done` al verificar la PR fusionada o el commit de entrega en la rama de integración. Cuando es la última entrega pendiente de la fase, pregunta una sola vez si se cierra.
- FR-009: `constitution` debe invocar a `roadmap` en modo actualización cuando el archivo ya exista y el usuario elija `Regenerate all`.
- FR-010: `specify-feature` debe registrar en `Spec impact` de los nuevos `requirements.md` las secciones de los specs raíz afectadas por la feature. `clean-feature` debe usar ese inventario como contexto y auditar primero el diff de la PR correspondiente. Si no hay PR, debe obtener el diff entre commits verificables de base y punta. Si faltan las referencias necesarias, debe dejar la auditoría pendiente y conservar la carpeta de la feature. Antes de borrar `design.md`, debe incorporar sus decisiones arquitectónicas a `specs/tech-spec.md`.
- FR-011: La migración debe reflejar como fase cerrada `Installable default profile`, cuya referencia base es `F1.1–F1.6`, cierre `2026-08-09` y gate `Met`. Debe suprimir los apartados retirados, con `Out of Scope` y `Future` en el ProductSpec. Debe dejar #44–#58 y #67 sin relleno retrospectivo, conservar las referencias existentes e incorporar #69 cuando se especifique.
- FR-012: La migración debe conservar F1.7 (#68) y F1.8 (#65) en el resumen de la fase 1 de `Closed phases`, con sus IDs originales. En `Items` debe distinguirlas como entregas posteriores al cierre original de la fase y enlazar la PR #70, fusionada el 2026-12-10. Las carpetas 001 y 003 ya retiradas quedan en el historial de Git. La fase 2 se reserva para trabajo nuevo.

### Key Entities

- Fase: identificador, nombre, estado, objetivo, ítems y condiciones de cierre. Cerrada, queda representada por un resumen fechado.
- Ítem del roadmap: ID estable, título breve, dependencias, estado y enlace opcional al issue. El contrato 004 define el vínculo con los requisitos.
- Impacto en los specs: secciones raíz afectadas por la feature, que orientan la auditoría del diff y el traslado de decisiones técnicas.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Crear, actualizar o cerrar fases mantiene como máximo una activa y conserva los IDs preexistentes y los resúmenes de fases cerradas.
- SC-002: Un issue descubierto por las dos fuentes produce una única candidata. La especificación resultante enlaza una única fila, que queda en `Specified`.
- SC-003: En una limpieza que cumple las condiciones, el diff del roadmap muestra una edición de la celda de estado por entrega, antes de cualquier cierre de fase confirmado. La auditoría abarca los archivos de implementación modificados y las decisiones de diseño aplicables permanecen en el TechSpec.
- SC-004: Tras migrar, el roadmap conserva el historial de la fase 1 y el estado de #68 y #65 se puede reconciliar con la evidencia de la revisión de partida.

## Assumptions

- El contrato de IDs y la precedencia entre requisitos y plan corresponden a la feature 004. La rama y el directorio numerados de este borrador ya estaban asignados.
- GitHub aporta candidatas y seguimiento cuando está disponible. El roadmap conserva el orden, las dependencias y las condiciones de cierre en Markdown.
- En `main` tras la PR #71, las carpetas 001 y 003 ya se retiraron y sus entregas figuran como F1.7 y F1.8 en `Done`. Esa revisión es la referencia para incorporar ambas entregas al historial por fases.
- Las instrucciones del flujo se distribuyen una sola vez desde `ai-toolkit/skills/` para Claude Code y Codex CLI.

## Existing Behavior & Coverage

- Change boundary: `roadmap/SKILL.md` ya lee un roadmap previo para extenderlo, pero su plantilla RMAP conserva secciones globales y la tabla de features carece de `Status` e `Issue`. El roadmap de este worktree usa `# | Feature | Depends on | Status | Notes`, con F1.1 a F1.6 completadas. El ProductSpec ya contiene `Out of Scope` y `Future`.
- Change boundary: `specify-feature/SKILL.md` reserva el descubrimiento de issues al caso sin roadmap previo, descarta la URL de una fila como `Source Issue:` y termina tras escribir requisitos. `clean-feature/SKILL.md` usa un log acotado a la carpeta y patrones numéricos, y trata el roadmap como un spec raíz sujeto a auditoría. `constitution/SKILL.md` invoca el flujo completo de roadmap incluso cuando se pide regenerar los tres archivos.
- Related coverage: `.github/workflows/verify.yml` ejecuta `verify-observability.ps1`, `verify-aisy-install-matrix.ps1` y `verify-aisy-prefix.ps1`, que ejercitan la observabilidad y los contratos de instalación y prefijos. En los scripts inspeccionados no hay comprobaciones del ciclo de vida del roadmap ni de la auditoría de las skills. Los requisitos 001 y 003 tienen `Source Issue:` y sus planes muestran referencias cruzadas que permiten revisar manualmente el riesgo de cierre incorrecto.
- Inspection limits: Revisión estática de las skills y los artefactos versionados. La limpieza de ambas carpetas y el registro de F1.7 y F1.8 se cotejaron con `main` tras la PR #71.
