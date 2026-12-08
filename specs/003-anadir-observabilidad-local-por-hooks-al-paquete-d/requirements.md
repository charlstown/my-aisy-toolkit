# Añadir observabilidad local por hooks al paquete de skills
Feature Branch: 003-anadir-observabilidad-local-por-hooks-al-paquete-d
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/65

Created: 2026-12-08

Status: Draft

Input: User description:

> ## Descripción
>
> Incorporar una capa opcional de observabilidad basada en hooks nativos de Claude Code y Codex. Debe registrar eventos estructurados localmente, para analizar costes, rendimiento, estabilidad y uso de las skills sin requerir servicios externos ni infraestructura desplegada.
>
> ## Comportamiento deseado
>
> Al ejecutar una skill, los hooks del runtime capturan los eventos disponibles y los guardan de manera no bloqueante en JSONL local con identificadores de correlación. La captura respeta niveles de detalle y sanea datos sensibles por defecto.
>
> ## Criterios de aceptación
>
> - [ ] Los hooks de cada runtime escriben eventos con un esquema común en JSONL local.
> - [ ] Cada evento incluye correlación de sesión, ejecución y skill, además de duración, resultado/error, herramienta y subagentes cuando estén disponibles.
> - [ ] Tokens, modelo y coste se registran únicamente cuando el runtime los exponga, sin estimaciones engañosas.
> - [ ] Existen niveles de captura y saneamiento que excluyen por defecto prompts, respuestas, secretos y contenido sensible.
> - [ ] La retención y rotación de logs son configurables y la instrumentación no bloquea el flujo principal si falla.
> - [ ] La solución no exige dependencias externas, servicios cloud, contenedores ni pods para la captura y análisis inicial.
>
> ## Contexto adicional
>
> La telemetría debe servir como base para analizar costes, optimización y estabilidad de las skills. OpenTelemetry o una visualización local podrán valorarse posteriormente, pero no son requisito de la primera versión.
>
> ## Rama de desarrollo
> - Base: `dev`
> - Rama sugerida: `feat/skill-hooks-observability`

## User Scenarios & Testing (mandatory)

### User Story 1 - Consultar eventos de una ejecución (Priority: P1)

Quien mantiene o utiliza el toolkit puede seguir en un registro local la ejecución de una skill en Claude Code o en Codex y consultar los datos que su runtime proporciona sobre uso, rendimiento, resultados y coste.

Why this priority: La correlación de los eventos permite atribuir los resultados y las métricas disponibles a una ejecución concreta.

Independent Test: Ejecutar una skill con la captura habilitada en cada runtime y leer los registros con el mismo esquema para reconstruir la ejecución y comprobar qué datos están disponibles.

Acceptance Scenarios:

1. Dada una sesión que ejecuta una skill con la captura habilitada, cuando el runtime emite los eventos que admite, entonces cada registro JSONL sigue el esquema común versionado y permite asociar los eventos con su sesión, ejecución y skill cuando esas asociaciones pueden establecerse con certeza. La duración, el resultado o error, la herramienta y los subagentes aparecen cuando están disponibles.
2. Dada una ejecución cuyo runtime expone solo parte de las métricas de uso, cuando se consulta su registro, entonces los valores registrados de tokens, modelo y coste proceden de los datos expuestos por el runtime y los valores ausentes quedan sin estimar.

### User Story 2 - Controlar la captura local (Priority: P2)

Quien habilita la observabilidad puede elegir el nivel de detalle y configurar cuánto conserva del historial. Los registros excluyen por defecto el contenido sensible y la skill puede completar su flujo si el registro falla.

Why this priority: La captura se puede usar de forma sostenida si su detalle y almacenamiento son configurables y un problema de escritura permite continuar la ejecución.

Independent Test: Revisar una captura con la configuración predeterminada y datos sensibles de prueba. Observar por separado la rotación y la retención configuradas y el resultado de una skill cuando falla el registro.

Acceptance Scenarios:

1. Dada una captura habilitada con el saneamiento predeterminado, cuando los eventos del runtime contienen prompts, respuestas, secretos u otro contenido sensible, entonces el JSONL excluye ese contenido.
2. Dado un nivel de captura seleccionado, cuando se ejecuta una skill, entonces el detalle de los registros corresponde al nivel activo.
3. Dadas reglas de rotación y retención configuradas, cuando los registros alcanzan sus condiciones, entonces el almacenamiento local rota y conserva el historial según esas reglas.
4. Dado un fallo del mecanismo de captura, cuando se ejecuta una skill, entonces su flujo principal puede continuar.

## Edge Cases

- Si el runtime omite un identificador, se completa solo cuando los eventos se pueden vincular con certeza. En los demás casos, el identificador queda ausente.
- Si el mensaje de un error contiene datos sensibles, el nivel diagnóstico solo puede guardarlo tras sanearlo. Si el saneamiento no se puede comprobar, el mensaje se omite.
- Si coinciden varios escritores, cada uno utiliza sus propios archivos. La limpieza se aplica solo a archivos cerrados.

## Requirements (mandatory)

### Functional Requirements

- FR-001: El toolkit debe ofrecer captura mediante hooks nativos de Claude Code y Codex, desactivada por defecto. El usuario puede habilitarla para un repositorio concreto con un booleano en un archivo de configuración local excluido de Git.
- FR-002: Cada runtime debe registrar los eventos disponibles en JSONL con un esquema común versionado, en una carpeta del proyecto excluida de Git. Debe conservar los identificadores de sesión, ejecución y skill que aporte el runtime y completar los ausentes solo cuando los eventos puedan vincularse con certeza. Los registros deben incluir duración, resultado o error, herramienta y subagentes cuando estén disponibles.
- FR-003: Los tokens, el modelo y el coste deben registrarse únicamente cuando el runtime exponga el dato correspondiente. Los datos ausentes deben quedar sin estimar.
- FR-004: La captura debe ofrecer dos niveles. El básico registra metadatos de ejecución. El diagnóstico añade el tipo y el código de error cuando estén disponibles y puede guardar su mensaje tras sanearlo. En ambos niveles, el saneamiento predeterminado excluye prompts, respuestas, secretos y demás contenido sensible antes de escribir.
- FR-005: Cada escritor debe utilizar archivos de registro separados. Por defecto, debe rotar al alcanzar 10 MB por archivo y conservar los archivos cerrados durante siete días. Ambos límites deben poder configurarse. Al iniciar una sesión con observabilidad o al rotar un archivo, el toolkit debe limpiar los archivos cerrados que hayan vencido.
- FR-006: La escritura debe ser no bloqueante y un fallo de la instrumentación debe permitir que el flujo principal continúe.
- FR-007: La captura y el análisis inicial deben poder hacerse localmente sin dependencias externas, servicios cloud, contenedores ni pods.

### Key Entities

- **Evento de observabilidad**. Registro de un evento del runtime asociado a una sesión, una ejecución y una skill. Puede llevar duración, resultado o error, herramienta, subagentes y datos de tokens, modelo y coste según disponibilidad.
- **Registro JSONL local**. Archivo que conserva eventos del esquema compartido y está sujeto a las reglas de retención y rotación.
- **Configuración de captura**. Ajustes que habilitan la observabilidad y gobiernan el nivel de detalle y el almacenamiento local.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Una ejecución observada en cada runtime produce JSONL legible con el mismo esquema versionado. Los registros permiten identificar la sesión, la ejecución y la skill cuando las asociaciones pueden establecerse con certeza.
- SC-002: Los valores de tokens, modelo y coste que figuran en el registro coinciden con los datos aportados por el runtime. Si falta un valor, no se escribe un estimado.
- SC-003: Con la captura habilitada y el saneamiento predeterminado, una captura con entradas sensibles de prueba deja el JSONL sin prompts, respuestas, secretos ni otro contenido sensible.
- SC-004: Tras alcanzar una condición configurada de rotación o retención, los archivos y el historial local reflejan la regla aplicable. Ante un fallo de captura, se puede seguir ejecutando la skill.
- SC-005: El registro local permite consultar el uso, la duración y los resultados de las skills, así como los datos de coste disponibles, sin infraestructura desplegada ni dependencias externas.

## Assumptions

- El público inicial son usuarios y mantenedores del toolkit que necesiten analizar sus ejecuciones localmente.
- La primera versión cubre la captura y el análisis inicial locales. OpenTelemetry y una visualización local quedan para una posible fase posterior.
- El detalle de la telemetría depende de los eventos y datos que exponga el runtime.
- La validación inicial usará las versiones de Claude Code y Codex disponibles en el equipo de prueba. El repositorio del toolkit documentará la versión y la fecha de cada prueba, junto con los eventos y campos observados. Las versiones probadas sirven como referencia de validación, sin fijar una versión mínima.
- La implementación partirá de `origin/main`, con una rama y un worktree por issue. Las ramas se reunirán en una rama de integración conjunta. El incremento de versión se publicará al integrar su pull request en `main`, de acuerdo con el versionado automático del repositorio.

## Existing Behavior & Coverage

- **Cambio previsto**. La observabilidad de skills sería una capacidad distribuida nueva. `.claude/settings.json` registra un hook interno `PreToolUse` para Bash que invoca `.claude/hooks/block-main-push.py`, cuya función es impedir pushes a `main`. El catálogo actual distribuye skills y agentes nativos. `specs/product-spec.md` documenta el uso interno de `.claude/` y el principio de instalar sin dependencias.
- **Cobertura relacionada**. Los scripts y flujos de CI inspeccionados no contienen pruebas de registro de skills por hooks.
- **Límites de la inspección**. Se revisó el repositorio. La disponibilidad de eventos y campos en versiones reales de cada runtime queda por verificar.
