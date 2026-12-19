# Conservar el perfil al actualizar el toolkit en Codex
Feature Branch: 20261219-actualizar-perfil-codex
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/110
Roadmap Item: F3.10

Created: 2026-12-19

Status: Draft

Input: User description: "Cuando se solicite actualizar con `$aisy-setup-ai`, conservar el perfil de Codex instalado si el inventario lo identifica inequívocamente y pedir una selección si la información es insuficiente o ambigua."

## User Scenarios & Testing (mandatory)

### User Story 1 - Actualizar con el perfil ya instalado (Priority: P1)

Quien mantiene un repositorio con My AIsy Toolkit para Codex quiere recibir la versión vigente de su perfil con una sola petición de actualización. Si la instalación local admite varias interpretaciones, quiere elegir el perfil antes de que se escriban los artefactos.

Why this priority: El selector interrumpe una actualización aunque el inventario identifique el perfil. Una selección errónea también puede cambiar el perfil que la persona esperaba conservar.

Independent Test: En un repositorio desechable, solicitar una actualización con el lanzador de Codex sobre instalaciones identificables de `default` y `ui-ux`, y sobre un inventario ambiguo. Cotejar el mensaje, la presencia del selector y los artefactos del perfil aplicado con el catálogo.

Acceptance Scenarios:

1. Dada una instalación que identifica inequívocamente `ui-ux`, cuando se solicita actualizar, el lanzador anuncia `ui-ux` y empieza la actualización de ese perfil sin pedir que se elija de nuevo.
2. Dada una instalación que identifica inequívocamente `default`, cuando se solicita actualizar, el lanzador anuncia `default` y empieza la actualización de ese perfil sin pedir que se elija de nuevo.
3. Dada una instalación ausente, insuficiente o compatible con varias coincidencias plausibles, cuando se solicita actualizar, el lanzador muestra el selector y espera una elección válida antes de aplicar un perfil.

## Edge Cases

- Si están todas las skills base y solo una de las dos exclusivas de `ui-ux`, el inventario es insuficiente para inferir el perfil y se muestra el selector.
- Un lanzador global anterior incorpora el motor de su instalación. Para obtener el cambio, se vuelve a ejecutar `setup-ai.md` para Codex y se autoriza la reinstalación del lanzador global.

## Requirements (mandatory)

### Functional Requirements

- FR-001: Ante una petición de actualización con el lanzador de Codex, el flujo debe contrastar con el catálogo vigente validado la presencia de las skills y los agentes de Codex en los destinos locales declarados para los perfiles. La coincidencia es inequívoca cuando el conjunto de artefactos de perfil reconocidos coincide con exactamente un perfil completo. Las utilidades automáticas y los archivos ajenos al catálogo quedan fuera del cotejo. La comparación se basa en los destinos presentes, de modo que una versión anterior de un artefacto también cuenta para identificar el perfil.
- FR-002: Si existe una coincidencia inequívoca, el lanzador debe indicar el nombre del perfil detectado y continuar con la actualización de ese perfil sin abrir el selector.
- FR-003: Si no hay una instalación identificable o el inventario es insuficiente o ambiguo, el lanzador debe ofrecer el selector de perfiles y esperar una elección válida antes de instalar los artefactos de un perfil.
- FR-004: La entrega debe documentar cómo obtener el cambio desde un lanzador global anterior mediante el flujo vigente de `setup-ai.md` para Codex y la autorización explícita de la reinstalación del lanzador. Después se puede usar el lanzador actualizado para conservar el perfil del repositorio.

### Key Entities

- Perfil de instalación. Entrada de `catalog.yaml` que declara las skills y los agentes correspondientes. Actualmente, `ui-ux` incluye las skills de `default` y añade `aisy-ui-spec` y `aisy-clarify-uix`.
- Inventario local de Codex. Conjunto de las skills y los agentes de perfil reconocidos en los destinos locales que declara el catálogo.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Las actualizaciones de instalaciones identificables de `default` y `ui-ux` anuncian y aplican el perfil que ya estaba instalado sin pedir una elección de perfil.
- SC-002: Un inventario ambiguo o insuficiente, incluido el caso de las skills base y una sola exclusiva de `ui-ux`, muestra el selector. La escritura de los artefactos del perfil comienza después de una elección válida.
- SC-003: El procedimiento de adopción documentado permite partir de un lanzador global anterior y repetir una actualización en la que se conserva el perfil instalado.

## Assumptions

- El alcance se limita a las peticiones de actualización dirigidas al lanzador global de Codex en el repositorio actual.
- El cambio se concentra en la elección del perfil. Las comprobaciones del catálogo, el ámbito local de Codex, las autorizaciones existentes y la verificación de los artefactos siguen siendo parte del flujo de actualización.

## Existing Behavior & Coverage

- Change boundary: La plantilla de Codex en `setup-ai.md` presenta el selector cuando hay más de un perfil. Su motor actualiza los artefactos del perfil elegido cuando difieren del origen, mientras que el propio lanzador conserva el motor recibido en la instalación global. El defecto reportado está en la elección del perfil previa a la actualización.
- Related coverage: `.github/scripts/verify-aisy-install-matrix.ps1` simula la copia literal de skills `default`, `ui-ux` y utilidades para Codex y Claude, comprueba los destinos y preserva skills históricas. También comprueba el contrato declarativo del lanzador. La [verificación T01 de la PR #104](https://github.com/charlstown/my-aisy-toolkit/blob/05513e3b02025acc794400abda24b339a6d3f383/specs/20261217-eventos-de-codex-en-worktrees/verification.md#t01--actualización-de-la-copia-efectiva-de-codex) cotejó la sustitución de una skill en Codex y su carga en una sesión nueva tras elegir `default`.
- Inspection limits: Las comprobaciones revisadas parten de un perfil elegido o conocido. La selección automática a partir del inventario y la adopción por un lanzador anterior siguen pendientes de verificación para este cambio.

## Spec impact

- ``specs/product-spec.md#Global launcher (`aisy-setup-ai`)``: documentar el alcance de la detección en el lanzador de Codex y el procedimiento de adopción para instalaciones anteriores.
- `specs/product-spec.md#Re-installation / update`: describir cuándo se conserva el perfil local y cuándo se pide elegirlo.
- `specs/tech-spec.md#Global launcher — user-level command`: documentar qué evidencia del inventario permite seleccionar un perfil y cuándo se recurre al selector.

