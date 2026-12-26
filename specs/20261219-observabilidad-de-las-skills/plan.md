---
aisy_plan: 1
id: 20261219-observabilidad-de-las-skills
title: 'f08-Observabilidad de las skills'
requirements: specs/20261219-observabilidad-de-las-skills/requirements.md
issue: null
roadmap: F3.11
branch: 20261219-observabilidad-de-las-skills
depends_on: []
---

# Plan · f08-Observabilidad de las skills

Spec alignment: required
Batch review: required

### Alcance y fuentes

La unidad de análisis es una invocación. En Codex, los hooks v1 identifican el turno y las peticiones del modelo. En Claude Code solo ciertos eventos identifican la skill. Las instrucciones compartidas deben señalar explícitamente cada invocación al escritor local habilitado. Un mismo turno puede contener varias. La evidencia funcional procede de las salidas verificadas por cada skill. Los eventos de tareas, el plan efectivo, las revisiones y Git aportan contexto con procedencia comprobable.

La captura y el análisis se distribuyen con los dos scripts de `ai-toolkit/observability/` mediante la guía de activación. Al modificar un script, actualizar su SHA-256 en la guía con los bytes de publicación LF. Los datos se mantienen en `<git-common-dir>/aisy/observability/`. La suscripción independiente de tareas y sus archivos en cada worktree conservan el contrato v1. El informe se obtiene a petición del usuario.

### Decisiones de cobertura

Los nombres de scripts de la tabla son relativos a `.github/scripts/`. La inspección identifica aserciones existentes. La ejecución corresponde a T10 y T11.

| Grupo | Evidencia actual | Decisión | Riesgo y alcance |
|---|---|---|---|
| FR-001–003, FR-006, FR-008, SC-001 y SC-006 | `verify-observability.ps1`, casos Claude skill, Codex tool event y Codex model request. Restringen la atribución al evento probado, conservan contadores nativos y omiten argumentos. Los casos basic, diagnostic y unwritable comprueban privacidad y fallo silencioso. | Reutilizar y ampliar en T04 | Falta comprobar la señal propia, la huella efectiva, la concurrencia y el resultado funcional frente a un éxito técnico. |
| FR-003–004 y FR-009 | `verify-execution-record.ps1` comprueba ejemplos v1, suscripción, cierres stopped, D1–D8, colisiones y retirada. Las rondas de `progress.md` se describen en el paso 4e de implementación. | Reutilizar el contrato y cubrir su consumo en T08 | Distinguir ejecución, tarea, decisión, hallazgo y lote al combinar fuentes parciales. |
| FR-005–007, SC-002–004 | `verify-observability.ps1`, casos retentionDays y git worktree remove, verifica caducidad de segmentos y persistencia de logs. | Añadir casos en T08 al mismo ejecutor | Falta comprobar los cálculos del informe real, la conservación de agregados y el borrado independiente. |
| FR-010–011 y SC-005 | `verify-aisy-install-matrix.ps1` coteja copias por perfil y utilidades, marcadores y plantillas. `verify-aisy-prefix.ps1` controla nombres. `verify-observability.ps1` cubre Enable idempotente, reversión, exclusiones y hashes publicados. | Reutilizar y realizar ensayo manual T11 | Los controles de instalación y los hooks sintéticos no ejercitan la decisión, la activación posterior ni la carga de las instrucciones en una sesión nueva. |
| Historias 1–3 | Catálogo, bloque gestionado y ejemplos del documento de requisitos | Revisión de los lotes 1–3 | Verificar criterio de cierre por skill, claridad de las medidas y brevedad conversacional mediante revisión nativa. |

### Validación y coordinación

- T10 ejecuta una vez desde la raíz en Windows `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/<script>.ps1` para cada nombre de la lista de T10. Los cuatro ejecutores de `.github/workflows/verify.yml` cubren contratos transversales. Incluyen integración en Git desechable y hooks sintéticos. La CI de la PR sigue siendo obligatoria. Repetir localmente solo los controles afectados por un cambio posterior, fallo o duda concreta.
- T13 corrige la integración detectada en T11. En Windows, Codex con workspace-write admite la actividad de los hooks consentidos y deniega la escritura directa de la skill en .git. Verificar la captura explícita con los permisos habituales y repetir los controles afectados de T10 antes del ensayo real.
- T11 cubre la interacción real en Codex. Preparar perfiles temporales y clones desechables con la revisión candidata. Resolver las referencias de descarga del ensayo contra una copia local de esa revisión, respetando bytes, pines y validaciones. Registrar la sustitución del origen y comprobar las referencias públicas por inspección. La persona conserva los permisos interactivos. Las sesiones reales de Claude Code quedan pendientes en [#111](https://github.com/charlstown/my-aisy-toolkit/issues/111).
- En el ensayo de T11, provocar una parada controlada de la implementación tras una tarea verificada en el repositorio de prueba, antes de publicar. Contrastar el resultado de esa tarea con la entrega parcial de la skill. T08 comprueba los cálculos del informe y T11 verifica que una sesión real aporta los datos que lo alimentan.
- Contraste con los planes de `specs/`: T02–T03 preservan las guardas de `20261219-ensayos-en-claude-code/plan.md` y los cierres de `20261220-profundidad-de-aisy-clarify/plan.md`. Cada continuación explícita inicia una invocación distinta. T06 conserva los agregados en el clon con independencia de `20261219-limpieza-de-copias-locales/plan.md`. T09 respeta la selección de perfil de `20261219-actualizar-perfil-codex/plan.md`. Integrar los cambios coincidentes en instrucciones o lanzadores al reconciliar las ramas. Cada comprobación usa solo su revisión candidata.
- Los delegados detallan comandos, versiones, resultados y límites en `verification.md`. El escritor mantiene plan y progreso. La publicación se reserva a la finalización del coordinador.

### Revisión del paso 4e

- Review · Lote 1 · T01–T04. Contrastar la cobertura del catálogo, el origen de la huella y las pruebas de cierre, la privacidad, las exclusiones y la continuidad ante fallos. Revisar la fidelidad de los escenarios preparados para T10.
- Review · Lote 2 · T05–T08. Revisar atribución, clasificación de motivos y denominadores, persistencia al cerrar y aislamiento de las series. Contrastar los controles preparados con SC-002–004 y los límites de las fuentes.
- Review · Lote 3 · T09–T13. Verificar el mensaje breve justo antes de la oferta, el consentimiento, la instalación y reactivación, las evidencias integradas, la distinción de Claude pendiente y la alineación documental.

## Lote 1 · Captura opcional de invocaciones y resultados

- [x] T01 · @code-developer · Registrar invocaciones explícitas: Ampliar `Observe.ps1` con una entrada diferenciada para inicio, actividad y cierre. Emitir identidad propia, origen, runtime y huella SHA-256 del archivo efectivo al inicio. Admitir versión oficial solo con correspondencia comprobada. Mantener el formato de hooks v1 y validar los campos permitidos, configuración, runtime, exclusiones y concurrencia antes de persistir.
  - Check: El ID distingue invocaciones simultáneas. Huellas ausentes quedan desconocidas. La captura desactivada, denegada o incompleta permite continuar y excluye el contenido sensible de FR-008.
  - Evidence: [T01 tras las dos correcciones de R2](verification.md#t01-tras-las-dos-correcciones-de-r2)
- [x] T02 · @code-developer · Vincular cada skill del catálogo con su resultado: Incorporar en la fuente única de cada skill de `catalog.yaml` las señales de T01 para ambos runtimes cuando esté habilitado el escritor instalado. Mantener el ID durante la invocación y verificar sus propios entregables antes del cierre. Para skills conversacionales usar la señal explícita de cumplimiento. Distinguir bloqueo, abandono acreditado, entrega parcial y desenlace desconocido.
  - Check: Los perfiles y utilidades comparten las mismas fuentes. Una salida antigua, la mera terminación del turno o un éxito de herramienta resultan insuficientes. Una instalación anterior sin el nuevo emisor sigue funcionando.
  - Evidence: PowerShell 5.1, `Get-FileHash` y `New-InvocationRecord` en memoria. Pasaron 30 inicios distintos con huella, 30 cierres y 4 pares de señales de documento. Cobertura de 10 skills default, 12 ui-ux y 3 utils.
- [x] T03 · @code-developer · Enlazar la evidencia del flujo de features: Instrumentar en profundidad `specify-feature`, `plan-feature` e `implement-feature` desde sus pasos de selección, generación y ejecución hasta sus entregas. Registrar relaciones verificables con artefactos, agentes, herramientas, planes, tareas, lotes, ciclos, rondas, aclaraciones, decisiones y reintentos mediante identificadores y categorías. Preservar el control de cada escritor y la suscripción de tareas.
  - Check: La evidencia distingue un plan nuevo de otro preexistente, una reanudación tras consulta humana de una corrección y dos invocaciones en un turno. La falta de enlace deja la actividad sin atribuir.
  - Evidence: PowerShell 5.1.26100.10248, `New-InvocationRecord` de Observe.ps1 en memoria, 118 comprobaciones superadas para Codex y Claude. `git --no-optional-locks diff --check` sobre las tres skills, salida 0.
- [x] T04 · @test-developer · Extender las pruebas del escritor: Ampliar `verify-observability.ps1` con llamadas a la entrada real de T01 en sus repositorios aislados. Variar la copia ejecutada y la evidencia de cierre, incluir dos invocaciones en el mismo turno y comprobar las guardas de privacidad y captura ante señales inválidas o incompletas.
  - Check: Las aserciones detectan mezcla de identidades, atribución por turno, pérdida de la huella histórica y filtraciones de campos rechazados. El caso sin evidencia conserva el resultado desconocido.
  - Evidence: Windows PowerShell 5.1.26100.10248, `. ([scriptblock]::Create($subset))` sobre `Explicit skill invocations` de `.github/scripts/verify-observability.ps1` con preparación y limpieza originales. Seis comprobaciones superadas, salida 0.

## Lote 2 · Correlación, histórico e informe local

- [x] T05 · @code-developer · Reconstruir actividad y retrabajo: Implementar el lector en `Set-Observability.ps1` para combinar los eventos explícitos con hooks históricos y las fuentes de tareas según la precedencia y D1–D8 de `ai-toolkit/README.md`. Validar procedencia y vínculos con Git, plan y memoria. Clasificar hallazgos con los motivos de FR-004, conservando por separado tarea afectada, causa documentada e intervención humana.
  - Check: El plan y las revisiones prevalecen. Dos series con la misma clave o ruta reutilizada conservan sus identidades. Los conflictos y las fuentes parciales se reflejan en la cobertura. Cada lote se cuenta una vez con sus rondas acreditadas.
  - Evidence: Windows PowerShell, dos controles focales de procedencia, restauración y retirada en verify-observability.ps1: 2/2, salida 0. Corrección en db1a29f.
- [x] T06 · @code-developer · Consolidar y retirar agregados diarios: Incorporar a los scripts el guardado local al cierre, antes de perder el worktree, con claves estables, escritura atómica y deduplicación entre sesiones, relecturas y reanudaciones. Mantener las dimensiones y bases de FR-007. Aplicar `retentionDays` desde el cierre, por defecto siete días, y permitir el borrado explícito de los agregados del clon sin regenerarlos en la siguiente lectura.
  - Check: El histórico coincide tras retirar el worktree y la vista activa lo excluye. Consultar o limpiar conserva el vencimiento original. El borrado deja intactos planes, revisiones y registros de origen.
  - Evidence: verify-observability.ps1 en Windows: 4/4 controles focalizados y ClearHistory 1/1, salida 0. Los blobs de la corrección 7d11e4d y del candidato coinciden.
- [x] T07 · @code-developer · Generar el informe bajo demanda: Exponer desde `Set-Observability.ps1` el informe local Markdown del repositorio y periodo conservado, con filtros de fechas y repositorios indicados. Agrupar por skill, huella, runtime y repositorio. Mostrar resultados, retrabajo, aprobación inicial y final, unidades, bases de cálculo, cobertura y límites. Incluir tiempos, tokens, delegaciones y uso de herramientas solo con atribución verificable.
  - Check: Las métricas incompatibles se presentan por separado. Se distingue cero de ausencia y se excluyen huellas desconocidas al comparar versiones. Sin población evaluable la tasa queda sin valor.
  - Evidence: `powershell.exe -NoProfile -File Set-Observability.ps1 -Action Report` pasó los controles en dos repositorios. `Format-ObservationReport -Summary $s` produjo 2/2 finalizaciones, un caso desconocido y aprobaciones de 1/2 y 2/2. [Detalle T07](verification.md)
- [x] T08 · @test-developer · Cubrir el informe y el ciclo de los agregados: Añadir a `verify-observability.ps1` escenarios focalizados que ejecuten el lector e informe reales con Git desechable. Contrastar lotes con aprobación inmediata y tras correcciones, espera humana, origen incierto, series concurrentes y registros anteriores. Verificar filtros, conservación al retirar un worktree, relectura, vencimiento y borrado con las fuentes presentes.
  - Check: SC-002 da 1/2 al primer intento y 2/2 al final. SC-006 muestra dos cierres y un desenlace desconocido. Comprobar base vacía, cero frente a métrica ausente, tokens incompatibles y exclusión de versiones desconocidas. Detectar pérdida o doble cómputo del histórico.
  - Evidence: Windows PowerShell 5.1.26100.10248, `.github/scripts/verify-observability.ps1` con filtro `^Report `, 5/5 casos aprobados. Parser y `git diff --check` correctos. [Detalle T08](verification.md)

## Lote 3 · Activación, validación integrada y entrega

- [x] T09 · @code-developer · Conectar instalación, activación posterior e informe: En `setup-ai.md` y sus lanzadores detectar la primera instalación antes de escribir. Ofrecer FR-010 una vez en entornos compatibles. Incorporar el comentario de FR-011 en `ai-toolkit/instructions/agents-block.md`. Adaptar `setup-observability.md` para reutilizar decisiones explícitas e instalar ambos scripts verificados. Documentar la actualización de instalaciones previas y las peticiones de informe y borrado en la guía y los README.
  - Check: Rechazo, incompatibilidad o actualización permiten terminar sin activación nueva. El bloque respeta permisos e importación. La guía permite activar más tarde, mantiene la verificación de descargas y comunica el estado real de la captura.
  - Evidence: [T09 · Instalación y activación voluntaria](verification.md#t09--instalación-y-activación-voluntaria)
- [x] T10 · @tester · Ejecutar los controles integrados de Windows: Aplicar el comando del alcance a `verify-observability`, `verify-execution-record`, `verify-aisy-install-matrix` y `verify-aisy-prefix`. Registrar revisión candidata, entorno, comandos, resultados y límites en `verification.md`.
  - Check: Los cuatro controles deben finalizar con éxito. Identificar cualquier fallo por escenario y diferenciar resultados sintéticos de las sesiones interactivas.
  - Evidence: [T10 · Controles integrados de Windows](verification.md#t10--controles-integrados-de-windows)
- [x] T13 · @code-developer · Integrar las señales de invocación con Codex restringido: Corregir la detección del escritor y la captura explícita de las skills en Codex con workspace-write. Conservar el almacenamiento en Git común, el consentimiento, las exclusiones y la compatibilidad. Actualizar los pines LF y la guía de activación. Ampliar verify-observability.ps1 para cubrir el fallo observado y repetir los controles afectados.
  - Check: El canal local valida cada señal sin ejecutar contenido recibido, registrar datos sensibles ni ampliar permisos. Distingue invocaciones, rechaza señales ajenas o inválidas, evita duplicados y permite continuar si falla la captura.
  - Evidence: [T13 · Señales de Codex con workspace-write](verification.md#t13--señales-de-codex-con-workspace-write)
- [blocked] T11 · @tester · Comprobar la experiencia real en Codex: En un clon aceptar desde el instalador y en otro posponer desde el lanzador, activar por petición en una nueva sesión y actualizar. Verificar la ubicación real y el consentimiento. Ejercitar el flujo de especificación, planificación e implementación en un caso desechable y contrastar el informe con la copia instalada y los artefactos producidos. Registrar evidencia saneada y límites de la sesión.
  - Check: Observar SC-005, el comentario gestionado y la trazabilidad hasta los resultados reales de las tres skills. Registrar versiones y huellas. Identificar la validación real de Claude Code como pendiente en #111.
  - Reason: Codex en Windows con workspace-write deniega la escritura de señales v2 en el Git común tanto con unelevated como con MXC. Informe del reintento: 117 hooks v1 y cero invocaciones v2. [Contraste de motores](verification.md#reanudación-de-t11--contraste-de-motores-windows)
- [ ] T12 · @code-developer · Alinear las especificaciones de la entrega: En la rama de la feature y antes de publicar, contrastar lo implementado y verificado con el inventario Spec impact, `specs/product-spec.md`, `specs/tech-spec.md`, F3.11 de `specs/roadmap.md`, `specs/ui-spec.md` y demás especificaciones afectadas. Actualizar lo necesario y reflejar la entrega en el ítem vinculado.
  - Check: La evidencia identifica cambios y documentos ya alineados, el ítem de roadmap o la ausencia del vínculo si corresponde, el alcance verificado en Codex y las pruebas pendientes en Claude Code.
