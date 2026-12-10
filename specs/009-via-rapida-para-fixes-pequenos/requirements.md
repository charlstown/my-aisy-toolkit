# Vía rápida para fixes pequeños
Feature Branch: 009-via-rapida-para-fixes-pequenos

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b6-via-rapida (T12)

## User Scenarios & Testing (mandatory)

### User Story 1 - Tramitar una corrección acotada (Priority: P3)

Como persona que mantiene un proyecto con el toolkit, quiero una vía rápida para corregir un fallo acotado y evitar el trabajo de especificación y planificación del ciclo completo.

Why this priority: El hilo asigna prioridad baja a esta mejora del flujo de trabajo.

Independent Test: Invocar `aisy-quick-fix` con un fallo reproducible y comprobar la rama de trabajo, la evidencia y la entrega según la política del repositorio.

Acceptance Scenarios:

1. Dado un fix que cumple el criterio de alcance de la vía rápida, cuando la persona usa ese recorrido, entonces puede tramitar la corrección sin pasar por `aisy-specify-feature`, `aisy-clarify` ni `aisy-plan-feature`.
2. Dada una corrección tramitada por esa vía en el repositorio del toolkit, cuando se integra en `main`, entonces lo hace mediante una PR cuyo título cumple la convención vigente.
3. Dada una corrección que durante la investigación revela un cambio fuera del alcance admitido, cuando se detecta la ampliación, se conserva lo avanzado y se pasa al flujo completo.
4. Dado un fallo acotado descrito directamente y un repositorio que no exige issue, cuando se tramita por `aisy-quick-fix`, se trabaja en una rama y se registra la reproducción y la verificación en el resumen de entrega o en la PR, según corresponda.

## Edge Cases

- Si la investigación muestra que el fix afecta a la arquitectura, los contratos públicos, los datos o los permisos, la corrección sale de la vía rápida y conserva lo avanzado para el flujo completo.
- El punto de partida puede ser una descripción directa o un issue existente. El issue solo es obligatorio si lo exige la política del repositorio.

## Requirements (mandatory)

### Functional Requirements

- FR-001: El toolkit debe ofrecer una vía de entrega que omita `aisy-specify-feature`, `aisy-clarify` y `aisy-plan-feature` cuando el fallo sea reproducible y la corrección sea localizada y verificable, sin cambios de arquitectura, contratos públicos, datos ni permisos. Si deja de cumplir esas condiciones, debe conservar el trabajo realizado y pasar al flujo completo.
- FR-002: La vía rápida debe usar una rama de trabajo y registrar cómo se reprodujo el fallo y qué comprobación verificó la corrección, con su resultado, en el resumen de entrega o en la PR. El worktree es opcional, sujeto a las reglas del repositorio. La PR y el issue se rigen por la política del repositorio anfitrión. Si hay un issue asociado, su cierre se gestiona después de integrar el cambio, conforme a esa política. En este repositorio, todo fix en `main` entra mediante una PR con título `fix:`.
- FR-003: La vía rápida debe exponerse como la skill independiente `aisy-quick-fix`, disponible en Claude Code y Codex CLI desde una única fuente compartida en `ai-toolkit/skills/` y registrada en los perfiles `default` y `ui-ux` del catálogo. Debe aceptar la descripción de un fallo o la referencia a un issue existente. Ambos README deben documentar la nueva entrada y mantener el recuento de skills en línea con el catálogo.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Una corrección elegible llega a la entrega sin ejecutar las tres skills omitidas ni crear un `requirements.md` y un `plan.md` como prerrequisitos del flujo completo.
- SC-002: La PR de una corrección destinada a `main` en este repositorio supera el control vigente de prefijo de título.

## Assumptions

- El hilo T12 define este trabajo como independiente de los demás bloques.
- Quick Flow de BMAD figura en las notas como referencia de la propuesta.

## Existing Behavior & Coverage

- Change boundary: `README.md` describe el ciclo `specify-feature → clarify → plan-feature → implement-feature → clean-feature`. `new-issue/SKILL.md` investiga los bugs y propone especificar el issue creado. `specify-feature/SKILL.md` genera `requirements.md`, `plan-feature/SKILL.md` exige ese archivo para generar `plan.md` e `implement-feature/SKILL.md` parte de planes pendientes y prepara la PR. En el catálogo inspeccionado figuran las skills del ciclo y no hay una entrada propia para fixes rápidos.
- Related coverage: `.github/workflows/pr-title-check.yml` valida que el título comience por `release:`, `feature:`, `fix:` o `chore:`. `.github/workflows/verify.yml` verifica observabilidad, instalación y prefijos de la distribución. Los scripts inspeccionados no ejercitan un recorrido de entrega rápida.
- Inspection limits: Revisión estática de instrucciones, catálogo y CI. La tarea T12 solo establece el objetivo y los tres pasos que se omiten.
