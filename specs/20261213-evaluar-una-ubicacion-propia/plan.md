---
aisy_plan: 1
id: 20261213-evaluar-una-ubicacion-propia
title: 'Ubicación propia para la observabilidad local y herencia en worktrees'
requirements: specs/20261213-evaluar-una-ubicacion-propia/requirements.md
issue: 76
roadmap: F2.1
branch: 20261213-evaluar-una-ubicacion-propia
depends_on: []
---

# Plan · Ubicación propia para la observabilidad local y herencia en worktrees

Batch review: required

La ubicación no cambia (`aisy/observability/` bajo el directorio Git común) y no hay migración. El trabajo es herencia en worktrees, desactivación global o por worktree y la acción `Status`. El primer lote es un PoC: si no puede cumplirse FR-005 o FR-006, se decide con la persona antes de implementar.

**Decisión tomada al planificar:** un `Enable` global limpia las desactivaciones por worktree. No hay opción para reactivar un único worktree.

## Cobertura

| Grupo | Evidencia existente (`.github/scripts/verify-observability.ps1`, leída y no ejecutada) | Decisión | Qué falta o qué riesgo hay |
|---|---|---|---|
| Herencia (FR-005, FR-006, SC-001) | Ninguna | New + Manual | Worktree creado con `git worktree add`. Las sesiones reales de cada runtime solo se comprueban a mano |
| Alcance global (FR-007) | `linked worktrees share one script, which Remove keeps while any of them uses it` asume alcance por worktree | Extend (reescribir) | `Enable` y `Disable` alcanzan worktrees existentes |
| Alcance por worktree (FR-010) | Ninguna | New | El escritor respeta la exclusión y `Enable` la limpia |
| `Status` y localización (FR-011, FR-012) | Ninguna | New + Review | Rutas y estado desde un worktree. La documentación la revisa `judge` |
| Hooks ajenos y rollback (FR-009) | `Enable installs under .git and appends hooks after the existing ones`, `a failed Enable restores every file it changed`, `Disable removes only the toolkit hooks ...`, `a hooks file tracked by Git is rejected and left untouched` | Reuse + Extend | Un hook de Git ajeno se conserva y se restaura |
| Registros conservados (FR-003, SC-002) | `Disable removes only the toolkit hooks and Remove also deletes script and config, keeping logs` | Extend | Retirar un worktree vinculado no borra registros |
| Hashes publicados | `setup-observability.md publishes the SHA-256 of both scripts` | Reuse | Actualizar los valores en la documentación |

## Alcance de la validación

- Comando: `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-observability.ps1`
- El script no permite seleccionar casos, así que se ejecuta entero. No hace falta ejecutar las otras comprobaciones: el cambio no toca el catálogo ni los instaladores, y CI las ejecuta en el PR.
- Un caso por regla. No se cruzan runtimes con todas las acciones: solo se repite por runtime donde cambia el mecanismo.

## Lote 1 · PoC de herencia

- [x] T01 · @architect · PoC de herencia en Claude Code: En un repo desechable, probar un hook post-checkout de Git (y alternativas) para que un worktree nuevo capture desde su primera sesión. Cubrir git worktree add, los worktrees propios de Claude Code, --no-checkout, core.hooksPath y un post-checkout ajeno. Anotar resultados en verification.md.
  - Check: verification.md recoge por cada caso si hereda o no, con el comando y su resultado
  - Evidence: [verification.md](verification.md#poc-de-herencia-en-claude-code-t01): git worktree add con hook post-checkout captura; sin hook (C1) no captura.
- [x] T02 · @architect · Preparar el PoC de Codex CLI: Montar un repo desechable con un worktree vinculado y hooks de prueba para observar qué hooks.json usa Codex, si conserva la aprobación, si puede escribir en .git/aisy bajo workspace-write y cómo recibe el cwd. Dejar los pasos manuales en verification.md.
  - Check: verification.md lista los pasos exactos y qué observar en cada uno
  - Evidence: [verification.md](verification.md#poc-de-herencia-en-codex-cli-t02-se-ejecuta-en-t03): New-PocCodex.ps1 -Force imprime SELF-TEST OK; pasos manuales listados.
- [x] T03 · @human · Ejecutar las sesiones de Codex CLI del PoC: Seguir los pasos de verification.md, aprobar los hooks cuando Codex lo pida y confirmar qué registros aparecen en el checkout principal y en el worktree vinculado.
  - Evidence: Confirmación de la persona propietaria (2026-12-13): ejecutó S1 a S4. Veredictos en [verification.md](verification.md#resultado-t03).
- [x] T04 · @architect · Diseñar herencia y alcances: Escribir design.md con el mecanismo por runtime, el contrato de Enable, Disable, Disable -Worktree, Remove y Status por runtime, la marca por worktree vía git rev-parse --git-path, y el trato de core.hooksPath, hooks ajenos, fichero trackeado y repo movido.
  - Check: cada FR-003 a FR-012 vigente tiene respuesta en design.md o figura como no alcanzable
  - Evidence: [design.md](design.md): cada FR-003 a FR-012 tiene respuesta; los casos no cubiertos son las decisiones D1 a D6, pendientes de T05.
- [x] T05 · @human · Aprobar el diseño: Revisar design.md. Si el PoC muestra que FR-005 o FR-006 no pueden cumplirse sin pasos manuales en algún caso, decidir si se acepta el límite o se replantea la feature.
  - Evidence: Confirmación de la persona propietaria (2026-12-13): aprueba design.md con las recomendaciones D1 a D6 y el aviso en carpetas sin Git.

## Lote 2 · Alcances y Status

- [x] T06 · @code-developer · Exclusión por worktree en el escritor: Observe.ps1 no registra si el worktree de la sesión tiene la marca de exclusión para ese runtime, según design.md, sin lanzar git en cada evento y manteniendo el fallo silencioso.
  - Evidence: Script directo sobre repos desechables con worktree vinculado: 34 PASS, failures 0; verify-observability.ps1 solo falla en los 2 casos previstos (T10, T11).
- [x] T07 · @code-developer · Alcance global y por worktree en Set-Observability: Enable activa todos los worktrees existentes y limpia sus exclusiones. Disable y Remove actúan en todo el clon por defecto. Disable -Worktree excluye solo el actual. Conservar hooks ajenos, registros y rollback. Fuera de un repo Git, avisar de que no hay observabilidad ni worktrees para paralelizar.
  - Evidence: verify-observability.ps1: 25 de 27; fallan el caso de worktrees (alcance ahora global, T10) y el SHA-256 publicado (T11). ParseFile: 0 errores.
- [x] T08 · @code-developer · Acción Status: Añadir -Action Status, que sin escribir nada muestra las rutas absolutas de configuración y registros y el estado de la captura, global y del worktree actual, por runtime.
  - Evidence: Status en repos desechables: sin cambios en disco y exit 0 en cada caso; verify-observability.ps1 solo falla en los 2 casos previstos (T10, T11).

## Lote 3 · Herencia

- [x] T09 · @code-developer · Implementar la herencia en worktrees nuevos: Según design.md, para Claude Code y Codex CLI. Enable instala el mecanismo sin mover ni editar hooks ajenos, Disable y Remove lo retiran, y un fallo restaura lo que había.
  - Evidence: Repos desechables, Git 2.52: git worktree add prepara el worktree; hooks ajenos intactos. verify-observability.ps1 24 de 27 (casos de T10 y T11). Camino Git 2.54+ sin verificar.

## Lote 4 · Pruebas y documentación

- [x] T10 · @test-developer · Ampliar verify-observability.ps1: Reescribir el caso de worktrees vinculados para el alcance global y añadir casos para herencia con git worktree add, exclusión por worktree y su limpieza con Enable, Status, y conservación de un hook de Git ajeno con rollback.
  - Evidence: powershell -File .github/scripts/verify-observability.ps1: OK, 34 comprobaciones (Git 2.52, gancho en fichero).
- [x] T11 · @code-developer · Actualizar la documentación de observabilidad: README de observability, setup-observability.md (alcance de Disable, opción Status y SHA-256 finales) y la sección del README raíz. Incluir la regla para localizar los datos y que .git está oculto en el Explorador.
  - Check: el caso de hashes publicados pasa
  - Evidence: Caso 'setup-observability.md publishes the SHA-256 of both scripts' ejecutado por separado: PASS.
- [x] T12 · @architect · Actualizar ADR-010 y las specs: En tech-spec (ADR-010, hooks opcionales, errores y límites), confirmar la ubicación con sus compromisos, el ciclo de vida de los datos y qué se comparte por clon y por worktree. Alinear product-spec y ui-spec.
  - Evidence: git diff --stat -- specs/: tech-spec, product-spec y ui-spec actualizadas (68 inserciones, 17 borrados).

## Lote 5 · Verificación

- [x] T13 · @tester · Ejecutar las comprobaciones de observabilidad: Ejecutar .github/scripts/verify-observability.ps1 completo tras el último cambio y anotar comando y resultado en verification.md.
  - Evidence: [Comprobaciones de observabilidad](verification.md#comprobaciones-de-observabilidad-t13): 40 PASS, 0 FAIL, exit 0 (Git 2.52, gancho en fichero).
- [x] T14 · @human · Comprobar la herencia en sesiones reales: Con la captura activada, crear un worktree con git worktree add, abrir una sesión de Claude Code y otra de Codex CLI sin ejecutar Enable, y confirmar que ambas generan registros.
  - Evidence: Confirmado por la persona el 2026-12-13: en un worktree nuevo sin Enable, Claude Code y Codex CLI registraron 4 eventos y 1 prompt cada uno. [Detalle](verification.md#herencia-en-sesiones-reales-t14).
- [x] T15 · @judge · Revisar la entrega: Contrastar el diff con requirements.md y design.md, incluidos la conservación de hooks ajenos, la claridad de la documentación y el estilo editorial.
  - Evidence: [Revisión final](verification.md#revisión-final-t15): VERDICT PASS sobre 6fe1f1a tras corregir un bloqueante.
