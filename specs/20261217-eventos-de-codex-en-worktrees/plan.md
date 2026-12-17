---
aisy_plan: 1
id: 20261217-eventos-de-codex-en-worktrees
title: 'f04-Eventos de Codex en worktrees'
requirements: specs/20261217-eventos-de-codex-en-worktrees/requirements.md
issue: 99
roadmap: F3.8
branch: 20261217-eventos-de-codex-en-worktrees
depends_on: []
---
# Plan · f04-Eventos de Codex en worktrees

Spec alignment: required
Batch review: required

## Cobertura y alcance de validación

| Resultado | Evidencia actual | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001, SC-001. Actualización | `.github/scripts/verify-aisy-install-matrix.ps1` comprueba destinos, prefijos y hashes tras una copia simulada para ambos instaladores con `default`, `ui-ux` y `utils`. El motor Codex de `setup-ai.md` compara bytes y relee los cambios. | Reutilizar y comprobar manualmente en T01 y T02 | Falta reproducir la actualización sobre una versión antigua y comprobar qué ruta invoca una sesión nueva. |
| FR-004 y FR-006. Contrato v1 | `.github/scripts/verify-execution-record.ps1` valida un par publicado en `Assert-PublishedExamples`. `Test-Record` admite campos desconocidos. Los inicios de `New-Start` carecen de identidad del escritor. | Ampliar en T05 | Hoy un par de identificadores incompleto pasaría inadvertido en el ejemplo. Conservar los casos v1 anteriores. |
| FR-002 y FR-005, SC-002 y SC-004. Ciclo de tarea | El mismo script comprueba la separación por worktree, el autoignorado y la retirada con un escritor simulado. En Codex se observó el inicio y la ausencia de eventos sin suscripción. | Reutilizar y comprobar manualmente en T07 y T08 | Quedan por observar el cierre real, la denegación silenciosa y la diferencia entre tareas y correcciones de lote. |
| FR-003 y FR-006, SC-003. Actividad | Los enlaces de [requisitos](requirements.md) describen la consulta local y la coincidencia del par en Tasker. El ensayo anterior empleó una señal simulada. | Manual en T07 y T08 | Acreditar actividad real, actualización del tablero en vivo y ausencia de falsos positivos. |
| FR-004. Compatibilidad | El script de registro busca nombres de consumidores en `ai-toolkit/` y `catalog.yaml`. La limpieza de `ae483a8` contrasta el registro con el esquema publicado. | Reutilizar y revisar | Preservar el aislamiento del consumidor y las comprobaciones del registro durante la limpieza. |

En la revisión inicial del paso 4e el juez nativo comprueba en el lote 1 la distinción entre copia efectiva, descarga e instalación. En el lote 2 comprueba la procedencia de la identidad, el único emisor, la compatibilidad con la limpieza y las rutas de ambos perfiles y `utils` en `catalog.yaml`. En el lote 3 coteja las evidencias reales y las limitaciones con las especificaciones.

Los ensayos de extremo a extremo usan proyectos desechables y `HOME` temporal, sin tocar las instalaciones globales reales. La actualización usa el artefacto que descarga el lanzador desde `main`. El ensayo del escritor usa por separado el candidato local, sin esperar la publicación de esta rama. Si cambia el instalador, aplicar los escenarios pertinentes de `specs/tech-spec.md` para descarga directa, recuperación, lanzamiento desde un segundo proyecto y conservación de las demás plataformas. Conservar en `verification.md` versiones, revisiones, rutas, comandos, resultados y límites de observación. Sin acceso a una sesión nueva, Herdr real o el tablero, identificar qué falta acreditar y dejar pendiente esa comprobación.

En la PR se mantienen `.github/workflows/pr-title-check.yml` y los cuatro controles de `.github/workflows/verify.yml` para Windows PowerShell, incluidos `verify-aisy-prefix.ps1` y `verify-observability.ps1`. La CI es obligatoria y carece de los ensayos interactivos. Ejecutar localmente los controles afectados en T06 y repetir solo por cambios pertinentes, fallos o esa CI. La comprobación de Claude Code corresponde a #90. Al integrar cambios concurrentes, preservar su tratamiento de la suscripción en la skill compartida.

## Lote 1 · Actualización de la copia efectiva de Codex

- [x] T01 · @tester · Reproducir la actualización desde una copia antigua: Preparar el lanzador de Codex en un HOME desechable y otro repositorio con una copia anterior al registro. Identificar la ruta que carga Codex y la ausencia del protocolo. Invocar `$aisy-setup-ai` con el perfil default y, en una sesión nueva, invocar `$aisy-implement-feature` sobre el proyecto de ensayo para observar la ruta efectiva.
  - Check: Contrastar con `Get-FileHash -Algorithm SHA256` el origen descargado y `.agents/skills/aisy-implement-feature/SKILL.md` antes y después. Acreditar igualdad final y carga del protocolo o aislar para T02 el fallo de descarga, sustitución o selección de copia.
  - Evidence: [Verificación de T01](verification.md#t01--actualización-de-la-copia-efectiva-de-codex)
- [x] T02 · @code-developer · Documentar la actualización y resolver los desajustes reproducidos: Describir en README.md el recorrido de T01 con rutas, comparación de bytes, invocación y comprobación tras reiniciar. Corregir el fallo que demuestre T01 en la ruta afectada del instalador o su plantilla en `setup-ai.md`. Si la actualización funciona, conservar el motor. Explicar que actualizar el proyecto mantiene el lanzador instalado.
  - Check: El procedimiento permite distinguir la copia antigua de la actualizada y localizar una copia distinta que tenga prioridad. Vincular cualquier cambio del motor con la reproducción concreta de T01.
  - Evidence: PowerShell ParseInput: 0 errores. git diff --check: salida 0.

## Lote 2 · Identidad verificada del escritor en el inicio v1

- [x] T03 · @code-developer · Conectar la verificación local con la sesión del escritor: Reutilizar la lógica de consulta enlazada en los requisitos para ofrecer a Codex una integración local de solo lectura fuera del catálogo. Verificar en una sola consulta a Herdr el panel y terminal del escritor, su actividad y su pertenencia al repositorio del plan mediante la identidad Git del clon. Documentar en README.md cómo invocarla y cómo recibe el escritor solo el par verificado para ese inicio.
  - Check: La consulta distingue al escritor de otros paneles activos y del coordinador en paralelo. Una identificación incompleta, ambigua, ajena o fallida deja el par ausente. La integración no emite eventos ni modifica el tablero.
  - Evidence: [Verificación de T03](verification.md#t03--consulta-local-de-identidad-del-escritor)
- [x] T04 · @code-developer · Incorporar el par opcional al contrato y al escritor nativo: Actualizar `ai-toolkit/README.md` y el paso 4 de `ai-toolkit/skills/implement-feature/SKILL.md`. Describir la entrada local de T03 sin nombres de consumidores. Solo al emitir un inicio suscrito, incorporar `writer.pane_id` y `writer.terminal_id` juntos si están verificados. En ausencia de integración o verificación emitir el inicio v1 habitual sin `writer`. Actualizar el ejemplo de inicio.
  - Check: El orquestador secuencial o el trabajador del plan publica con la herramienta nativa sin shell, hooks, PID ni variables de entorno para emitir. Preservar las guardas, el cierre y la lectura de eventos previos. Distinguir identidad de señal de actividad vigente.
  - Evidence: verify-execution-record.ps1: PASS con HOME temporal. git diff --check: salida 0.
- [x] T05 · @test-developer · Ampliar la validación del ejemplo publicado: En `.github/scripts/verify-execution-record.ps1`, ampliar `Assert-PublishedExamples` y `Test-Record` para comprobar los dos campos de identidad del inicio publicado conforme al contrato y su ausencia en el cierre. Mantener el par de ejemplos y la lectura de inicios históricos y campos desconocidos.
  - Check: La comprobación detecta una identidad parcial en el ejemplo sin fijar valores literales ni reproducir en PowerShell la lógica de Herdr.
  - Evidence: [Evidencia de T05](verification.md#t05--validación-de-la-identidad-en-los-ejemplos-publicados)

## Lote 3 · Verificación de la entrega y alineación

- [x] T06 · @tester · Comprobar el contrato y las rutas de instalación afectadas: Ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` y con el mismo prefijo `.github/scripts/verify-aisy-install-matrix.ps1`. Si cambió `setup-ai.md`, ejecutar `bash .github/scripts/verify-setup-fetch-contract.test.sh` y comprobar en HOME temporal la ruta corregida de T01 y los métodos afectados según Testing Strategy.
  - Check: Exigir salida 0, compatibilidad v1 y hashes coincidentes. En caso de corrección, verificar con la plantilla candidata el escenario fallido, el alcance del destino y la idempotencia, sin esperar una nueva versión publicada.
  - Evidence: [Verificación de T06](verification.md#t06--contrato-v1-y-matriz-de-instalación)
- [x] T07 · @tester · Seguir una tarea real entre el checkout principal y el worktree: Instalar literalmente la skill candidata en el proyecto desechable y comprobar su hash. Activar la suscripción del clon y ejecutar `$aisy-implement-feature` en una sesión nueva en modo secuencial con un plan en worktree vinculado. Mantener el orquestador que escribe, el tablero y el único panel activo en el checkout principal. Cotejar la consulta real de T03 con `writer`, «En progreso» y el resultado sin reabrir el tablero.
  - Check: En el worktree contrastar `.aisy/execution/<plan-id>/NNNN-{start,end}.json` por plan, task y exec. Cotejar baseline con la base previa y commit con `git show <commit>:<ruta-plan>`. Verificar `git ls-files -- .aisy` vacío y `git check-ignore` para marcador y eventos.
  - Evidence: [Verificación de T07](verification.md#t07--tarea-real-entre-el-checkout-principal-y-el-worktree)
- [blocked] T08 · @tester · Descartar actividad ajena y efectos del registro opcional: Variar por separado ausencia de integración, par incompleto y verificación fallida. Comprobar inicios sin `writer` y sin confirmación por el checkout principal. Para un inicio vigente con identidad válida, contrastar un panel ajeno y la reutilización del panel con otro terminal. En sesiones separadas omitir la suscripción y denegar una escritura opcional. Observar una revisión y su corrección en el plan de ensayo.
  - Check: Ninguna actividad ajena confirma la tarea. Sin suscripción hay cero eventos. La denegación silencia el registro sin reintentos el resto de la sesión. Ambos controles conservan el resultado en Git. La revisión y la corrección constan en progress.md sin inicios adicionales.
  - Reason: Codex CLI 0.178.0 rechaza la credencial del HOME desechable (invalid credential JSON, salida 1). Quedan pendientes los seis ensayos de emisión, permisos y revisión en sesiones escritoras.
- [ ] T09 · @code-developer · Alinear las especificaciones con la entrega comprobada: Antes de publicar, contrastar en la rama de la feature los cambios reales con `specs/product-spec.md` (actualización y observabilidad), `specs/tech-spec.md` (ADR-019 y estrategia de pruebas), F3.8 de `specs/roadmap.md` y las demás especificaciones afectadas. Actualizar lo que corresponda a la entrega.
  - Check: Identificar los documentos actualizados y los que ya estaban alineados. Aportar evidencia del vínculo al roadmap o dejar constancia de su ausencia si no existe. Diferenciar resultados observados de verificaciones pendientes.
