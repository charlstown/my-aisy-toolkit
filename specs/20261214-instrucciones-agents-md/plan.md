---
aisy_plan: 1
id: 20261214-instrucciones-agents-md
title: 'Instalar instrucciones del toolkit en AGENTS.md y CLAUDE.md sin pisar lo del usuario'
requirements: specs/20261214-instrucciones-agents-md/requirements.md
issue: 82
roadmap: F3.1
branch: 20261214-instrucciones-agents-md
depends_on: []
---

# Plan · Instalar instrucciones del toolkit en AGENTS.md y CLAUDE.md sin pisar lo del usuario

## Notas de diseño

- Fuente del bloque en `ai-toolkit/instructions/agents-block.md` (no `AGENTS.md`, para que ningún agente la cargue como instrucciones de este repo), declarada en `catalog.yaml` con la clave `instructions`. La primera y la última línea son los marcadores; se publica con LF.
- El paso nuevo de `setup-ai.md` es el Step 4a, para no renumerar el Step 6 que citan lanzadores y specs.
- La rama parte de `origin/main` (0c2fd1e), no del `main` local, que va por detrás.
- Con la PR #84 integrada, la Phase 2 quedó cerrada y la feature es `F3.1`, en una Phase 3 nueva del roadmap.

## Cobertura

| Grupo | Evidencia existente | Decisión | Riesgo que falta cubrir |
|---|---|---|---|
| Catálogo y fuente (FR-001, FR-002, FR-015) | `verify-aisy-install-matrix.ps1` valida rutas de skills por perfil, no instrucciones | Extend | Fuente inexistente, marcadores mal puestos, instalador o lanzador sin el paso |
| Destinos `aisy-` y lanzadores | `verify-aisy-prefix.ps1` y la matriz (tres literales de lanzador) | Reuse | Regresión al editar `setup-ai.md` y `setup-other.md` |
| Crear, insertar, rechazar y conservar bytes (US1, FR-005, FR-006, FR-008) | Ninguna | Manual | El instalador es texto que interpreta un agente, sin ejecutable que probar |
| Import y carga real (US2, FR-009, FR-010) | Ninguna; comportamiento solo documentado | Manual | Claude Code o Codex no cargan el bloque como se supone |
| Reinstalar (US3, FR-007) | Ninguna | Manual | Pérdida de contenido añadido o escritura sin permiso |
| Codex, Other e informe (FR-011, FR-012, FR-013, FR-016) | Ninguna | Manual / Review | Aviso o estado omitido; Other escribe sin evidencia oficial |
| Redacción del bloque (FR-003, FR-004) | Borrador de la issue #82 | Review | Observabilidad presentada como activa o marcadores citados en el texto |

Límites: no se ejecutó ninguna comprobación ni sesión real al planificar. `verify-setup-fetch-contract.test.sh` falla ya (81 fallos), está fuera de CI y de alcance.

## Alcance de validación

- `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` y lo mismo con `verify-aisy-prefix.ps1`.
- `verify-observability.ps1` no se ve afectado; lo ejecuta CI en la PR.
- Sesiones en repositorios desechables. Las URL del instalador apuntan a `main`, así que antes de integrar el agente debe leer los ficheros desde el checkout de la rama. El lanzador global se rechaza o se prueba con un `HOME` temporal, nunca con el real.

Batch review: required

## Lote 1 · Verificar el enfoque

- [x] T01 · @tester · Comprobar la carga en sesiones reales: En repos desechables, verificar qué carga Claude Code con solo AGENTS.md, con CLAUDE.md sin import y con `@AGENTS.md`, con y sin CLAUDE.local.md, y que Codex lee AGENTS.md, ignora CLAUDE.md y qué hace al pasar de 32 KiB. Anotar versiones y resultados en verification.md. Si algo contradice las Assumptions, parar antes del Lote 2.
  - Check: verification.md recoge por escenario la versión, la orden usada y lo observado
  - Evidence: [Carga en sesiones reales](verification.md#t01--carga-en-sesiones-reales): Claude Code 2.1.346 y codex-cli 0.177.4, sin contradicciones con las Assumptions

## Lote 2 · Fuente e instaladores

- [x] T02 · @code-developer · Crear la fuente del bloque y declararla: Crear `ai-toolkit/instructions/agents-block.md` en LF a partir del borrador de la issue #82, con la acción Status y un aviso de que reinstalar pregunta antes de cambiarlo (FR-002 a FR-004), sin citar los marcadores en el texto. Añadir la clave `instructions` a `catalog.yaml` sin alterar `profiles` ni `packs`.
  - Check: los marcadores aparecen solo como primera y última línea y la ruta del catálogo existe
  - Evidence: grep de marcadores solo en líneas 1 y 14; ruta del catálogo existe; verify-aisy-install-matrix.ps1 y verify-aisy-prefix.ps1 exit 0
- [x] T03 · @code-developer · Añadir el Step 4a a setup-ai.md: Validar `instructions` en el Step 2, incluirlo en el plan de artefactos y describir en Step 4a las reglas FR-005 a FR-011 (crear, preguntar, insertar al final, sobrescribir o realinear o dejar, marcadores inválidos, BOM y fin de línea, import y avisos de Codex). Ampliar el límite de escritura, las confirmaciones condicionales y el informe final (FR-013, FR-014, FR-016).
  - Check: cada FR-005 a FR-011 tiene una regla localizable y un silencio nunca autoriza a escribir
  - Evidence: Step 4a con reglas para FR-005 a FR-011; verify-aisy-prefix.ps1 y verify-aisy-install-matrix.ps1 exit 0; git diff --check sin errores
- [x] T04 · @code-developer · Llevar el paso a las plantillas de lanzadores: Incorporar en los motores embebidos de Claude y Codex la validación de `instructions`, su descarga y las reglas del Step 4a. La plantilla de Codex no lee ni escribe CLAUDE.md. Mantener los literales que comprueban los scripts actuales y la ausencia de autoactualización.
  - Check: comparar las dos plantillas regla a regla con el Step 4a
  - Evidence: Comparación regla a regla con el Step 4a; verify-aisy-prefix.ps1 y verify-aisy-install-matrix.ps1 exit 0; git diff --check sin errores
- [x] T05 · @code-developer · Añadir el bloque a la ruta Other: En `setup-other.md`, copiar el bloque solo si la documentación oficial confirma que la plataforma lee AGENTS.md, con las mismas reglas de inserción y reinstalación, dentro de la vista previa y del informe. Sin evidencia, omitirlo y decirlo (FR-012, FR-016).
  - Evidence: Sección 4.5 en setup-other.md con evidencia obligatoria; verify-aisy-prefix.ps1 y verify-aisy-install-matrix.ps1 exit 0; git diff --check sin errores

## Lote 3 · Comprobaciones y documentación

- [x] T06 · @test-developer · Extender la matriz de instalación: En `verify-aisy-install-matrix.ps1`, comprobar que la fuente de `instructions` existe, que cada marcador aparece una vez, solo en su línea y sin citas en el texto, y que setup-ai.md, sus dos plantillas y setup-other.md incluyen el paso. Tolerar CRLF del checkout y no copiar el texto del bloque en la comprobación.
  - Check: el script falla si se quita un marcador o el paso de una plantilla
  - Evidence: verify-aisy-install-matrix.ps1 exit 0 en la rama; exit 1 en copias sin el marcador end y sin el paso de la plantilla Codex
- [x] T07 · @code-developer · Actualizar README y CHANGELOG: Reflejar en README.md, README-ES.md y ai-toolkit/README.md que el setup gestiona AGENTS.md y CLAUDE.md, qué pregunta y que los lanzadores ya instalados requieren repetir el bootstrap. Corregir "exactly three decisions" y añadir la entrada en CHANGELOG.md.
  - Evidence: verify-aisy-prefix.ps1 y verify-aisy-install-matrix.ps1 exit 0; git diff --check exit 0
- [x] T08 · @architect · Registrar el ADR y alinear las specs: Añadir en tech-spec.md el ADR de verificación de la inserción en ficheros existentes (ADR-001 se mantiene) y actualizar las secciones de product-spec.md y tech-spec.md listadas en Spec impact, incluido el límite de escritura.
  - Evidence: ADR-018 en tech-spec.md y secciones de Spec impact actualizadas; git diff --check, verify-aisy-install-matrix.ps1 y verify-aisy-prefix.ps1 exit 0

## Lote 4 · Validación

- [x] T09 · @tester · Ejecutar las comprobaciones estáticas: Ejecutar `verify-aisy-install-matrix.ps1` y `verify-aisy-prefix.ps1` con powershell.exe y confirmar que T06 detecta un marcador roto en una copia desechable.
  - Check: ambos scripts terminan con exit code 0 sobre la rama
  - Evidence: [T09](verification.md#t09--comprobaciones-estáticas): ambos scripts exit 0 en la rama; la matriz da exit 1 en seis copias con marcadores rotos
- [x] T10 · @tester · Probar la instalación en repos desechables: Con un caso representativo por regla, cubrir creación y SHA-256, aceptar y rechazar en AGENTS.md y CLAUDE.md, marcadores inválidos, BOM con CRLF, reinstalar igual, sobrescribir, realinear y dejar, solo Codex sin tocar CLAUDE.md y carga real en Claude Code con y sin CLAUDE.md previo. Registrar en verification.md.
  - Check: comparar bytes antes y después en cada caso y anotar lo no verificable con su causa
  - Evidence: [T10](verification.md#t10--instalación-en-repos-desechables): bytes comparados sin fallos; no verificados c15 en Claude Code, copia en .claude/, enlace de fichero y ruta Other
- [x] T11 · @judge · Revisar la entrega: Contrastar la rama con requirements.md, con atención a la coherencia entre setup-ai.md, sus lanzadores y setup-other.md, a que nada escriba sin permiso, a que el bloque no dé la observabilidad por activa ni pida activarla, y a que el texto y las specs sigan el estilo del repo.
  - Evidence: [T11](verification.md#t11--revisión-de-la-entrega): VERDICT PASS sobre 0c2fd1e..980908d, sin hallazgos bloqueantes
