# Recuperar fallos de staging y correcciones pendientes del juez
Feature Branch: 20261217-recuperar-staging-y-correccion
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/88
Roadmap Item: F3.4

Created: 2026-12-17

Status: Draft

Input: User description: "Permitir que aisy-implement-feature reintente una vez un fallo recuperable de git add en modo interactivo y registre al reanudar una corrección ya verificada, sin repetir trabajo ni consumir otra ronda."

## User Scenarios & Testing (mandatory)

### User Story 1 - Registrar el resultado tras un fallo de E/S (Priority: P1)

Como responsable de un plan interactivo, quiero que el escritor pueda completar el registro de los cambios aprobados tras un fallo transitorio de staging.

Why this priority: Un fallo de escritura puede interrumpir una tarea ya verificada.

Independent Test: En un repositorio desechable, provocar un fallo recuperable en el primer intento de staging y comparar el commit final con el resultado aprobado.

Acceptance Scenarios:

1. Dado un error recuperable y un estado verificable, cuando el mismo comando autorizado funciona al segundo intento, entonces se registra una sola vez el árbol aprobado.
2. Dada una denegación del entorno de ejecución, cuando falla el primer intento, entonces el escritor se detiene, conserva los archivos y el índice e informa del motivo.
3. Dado que el índice ha incorporado una versión distinta de la aprobada, cuando se evalúa el reintento, entonces el escritor se detiene antes de repetir el comando.

### User Story 2 - Reanudar una corrección pendiente de registro (Priority: P1)

Como responsable de un lote, quiero recuperar en otra sesión una corrección verificada aunque `plan.md` siga intacto.

Why this priority: Una corrección pendiente puede impedir el avance del lote incluso cuando el agente ya resolvió el hallazgo.

Independent Test: Interrumpir el registro de una corrección verificada, reabrir el plan y comprobar el historial, los despachos y la ronda del hallazgo.

Acceptance Scenarios:

1. Dada una corrección pendiente con evidencia inequívoca, cuando se reanuda el plan, entonces se registra para el hallazgo original sin volver a despachar al agente ni gastar una ronda en recuperarla.
2. Dados archivos compatibles con varios hallazgos sin atribución suficiente, cuando se reanuda el plan, entonces se conserva el estado para revisión humana.
3. Dada una interrupción tras crear el commit, cuando el escritor confirma su identidad y contenido, entonces reconoce el registro existente y continúa sin duplicarlo.

## Edge Cases

- El mensaje `Permission denied` por sí solo resulta insuficiente para autorizar un reintento. La causa del incidente de Windows del #88 sigue pendiente de confirmar.
- Si el primer intento dejó parte del cambio en el índice, cada entrada modificada debe coincidir con la aprobación, incluidas las eliminaciones.
- Si un hook falla o queda incertidumbre sobre el resultado del commit, el escritor conserva el estado para revisión humana.

## Requirements (mandatory)

### Functional Requirements

- FR-001: En modo interactivo, el escritor debe permitir como máximo un reintento del mismo comando `git add` autorizado ante un error de E/S recuperable. Debe constar que Git llegó a ejecutarse y que el diagnóstico de Git o del sistema identifica una causa transitoria durante la escritura, como una interrupción de E/S o una infracción de uso compartido temporal. Un código de salida genérico o un mensaje de acceso denegado sin esa evidencia obliga a parar. El límite se aplica al mismo resultado aprobado incluso al cambiar de sesión.
- FR-002: Antes de repetirlo, debe verificar la rama, el commit base, el conjunto exacto de rutas, los blobs, los modos y las eliminaciones aprobadas. El índice debe conservar su estado previo o diferir de él únicamente en entradas idénticas a las aprobadas.
- FR-003: Ante una denegación del entorno, un error sin clasificar, un segundo fallo, un conflicto, un cambio concurrente o una comprobación inconclusa, debe detener el plan, indicar la causa y conservar archivos, índice y commits.
- FR-004: Al reanudar y antes de despachar trabajo, debe contrastar la corrección con evidencia verificable del lote, ciclo, ronda, hallazgo, rama, commit base y cambios aprobados. Tras verificar la corrección y antes del staging, el escritor guarda de forma atómica un registro local en el directorio Git propio de la copia de trabajo, fuera del árbol versionado. Incluye el ID del plan, la identidad del hallazgo y de la ronda, la referencia al informe confirmado en `progress.md`, la rama, la base, las rutas con sus blobs, modos y eliminaciones, el estado previo del índice y los intentos de registro. Actualiza el registro antes de cada intento para evitar reintentos duplicados.
  Al reanudar, cotejar el registro con el último veredicto confirmado y el historial. Si se intentó el commit, aplicar primero FR-006. Si sigue pendiente el staging, verificar FR-002 y respetar el límite de FR-001. Si el índice ya contiene exactamente el árbol aprobado, continuar con su validación sin repetir el staging. Ante evidencia insuficiente, discrepancias o una parada de FR-003, conservar el estado para revisión humana.
- FR-005: El escritor debe registrar la corrección acreditada con la identidad del hallazgo, sin incluir `plan.md` ni `progress.md` en ese commit, repetir el encargo o consumir otra ronda por la recuperación. Retirar el registro local solo tras verificar el commit.
- FR-006: Si se llegó a ejecutar `git commit`, debe comprobar primero qué quedó registrado. Debe reutilizar un commit verificado y detenerse para revisión ante un fallo de hook o un resultado ambiguo.
- FR-007: Debe mantener los hooks activos y validar el árbol antes del commit y el padre, árbol, asunto, índice y archivos después. Se conserva el contrato de comandos, permisos y salida del modo desatendido.

### Key Entities

- Conjunto de cambios aprobado: rutas exactas respecto de la base, blobs, modos y eliminaciones que el escritor verificó.
- Corrección pendiente: cambios aprobados vinculados a un hallazgo concreto de una ronda, ciclo y lote del plan en una rama y base determinadas.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Tras un fallo recuperable seguido de éxito, se observan dos intentos del mismo comando y un solo commit con el resultado aprobado.
- SC-002: Una corrección recuperada genera cero despachos adicionales y cero rondas adicionales por su recuperación. El historial contiene un único commit para ese registro.
- SC-003: En los casos de parada de FR-003, el escritor comunica el motivo y conserva el estado observado al detectar el problema.

## Assumptions

- El escritor del plan mantiene la responsabilidad exclusiva de registrar cambios. Las rondas de revisión posteriores siguen las reglas del lote.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/implement-feature/SKILL.md` permite recuperar resultados de tareas con el bloque del plan actualizado. El paso 4d detiene el plan ante cualquier fallo de staging y el 4e exige revisión de las correcciones sin commit. Se amplían el reintento interactivo y la recuperación con el plan intacto.
- Related coverage: `tools/unattended/test_aisy_unattended.py::test_blocked_exits_3_reports_reason_and_stops` comprueba que el ejecutor desatendido comunica el bloqueo, sale con código 3 y detiene los lanzamientos.
- Inspection limits: Inspección estática. No se identificaron pruebas directas de ambos recorridos interactivos en el ámbito revisado ni se reprodujo el incidente de Windows.

## Spec impact

- `specs/tech-spec.md#⚠️ Error Handling`: distinguir el fallo recuperable de staging de las paradas que requieren revisión.
- `specs/tech-spec.md#ADR-013: One writer per plan, isolated worktree, and validated-tree commits`: precisar las condiciones de reintento y conciliación con el historial antes de despachar.
- `` specs/tech-spec.md#ADR-015: Versioned task memory and batch review in `progress.md` ``: definir la atribución de una corrección pendiente y su efecto en el recuento de rondas.
