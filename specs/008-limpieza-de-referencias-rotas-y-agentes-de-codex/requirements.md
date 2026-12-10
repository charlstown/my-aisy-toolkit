# Limpieza de referencias rotas y agentes de Codex
Feature Branch: 008-limpieza-de-referencias-rotas-y-agentes-de-codex

Created: 2026-12-10

Status: Draft

Input: User description: "una por hilo de tsk genera un worktree aislado por hilo" — hilo tsk b5-limpieza (T31, T32, T13)

## User Scenarios & Testing (mandatory)

### User Story 1 - Planificar con los agentes instalados (Priority: P1)

Como persona que usa Claude Code o Codex CLI, quiero que `plan-feature` reconozca los agentes del repositorio y pueda generar el plan cuando falte un agente especializado en planificación.

Why this priority: El descubrimiento actual deja fuera los agentes nativos de Codex y la ausencia de `planner` afecta al punto de entrada de la planificación.

Independent Test: Solicitar un plan en un repositorio con agentes solo en `.codex/agents/` y sin un agente específico de planificación. Revisar quién ejecuta la planificación y qué nombres aparecen en las tareas.

Acceptance Scenarios:

1. Dado un repositorio con agentes nativos de Codex y una tarea adecuada para uno de ellos, cuando `plan-feature` genera el plan en Codex, la tarea cita el nombre real de un agente disponible.
2. Dada una instalación con agentes nativos de Claude Code, cuando `plan-feature` prepara la planificación, incluye los nombres y descripciones declarados en su frontmatter.
3. Dada una instalación sin `planner`, cuando el plan está listo para generarse, `plan-feature` encarga ese trabajo a una alternativa genérica disponible.
4. Dado un agente con el mismo nombre en ambas carpetas y descripciones distintas, cuando se genera un plan en una sesión nativa, se usa la definición de esa sesión para decidir si se le asigna la tarea.

### User Story 2 - Ejecutar y cerrar la feature con referencias válidas (Priority: P1)

Como responsable de una feature, quiero que las instrucciones de implementación y limpieza funcionen con los agentes disponibles, respeten el flujo Git del repositorio y preserven mis otros procesos.

Why this priority: Las referencias no resueltas interrumpen la ejecución y las operaciones sobre ramas y procesos pueden afectar trabajo ajeno a la feature.

Independent Test: Revisar una ejecución que llega a la limpieza en un repositorio cuya rama principal es `main` y que tiene un proceso ajeno escuchando en uno de los puertos de desarrollo. Comprobar la disponibilidad de los agentes invocados, el destino de los cambios y que el proceso ajeno sigue activo.

Acceptance Scenarios:

1. Dada una instalación estándar del catálogo, cuando `implement-feature` necesita un worker en paralelo o `clean-feature` necesita actualizar una spec, la skill dispone de un agente invocable para esa tarea.
2. Dada una tarea `@human`, cuando `implement-feature` la alcanza, aplica la parada y solicita la intervención de la persona mediante instrucciones que están disponibles en la propia skill o en una referencia resoluble.
3. Dado este repositorio con `main` como rama de integración, cuando `clean-feature` publica el resultado autorizado, los cambios se proponen mediante una PR con título `chore:` y la atribución, si se incluye, corresponde a la ejecución real.
4. Dado un proceso de desarrollo que escucha en un puerto habitual, cuando `implement-feature` finaliza, la skill lo deja activo.
5. Dadas una política de integración del repositorio y una rama por defecto distinta en el remoto, cuando una de las tres skills necesita la rama de integración, usa la declarada. Si no hay política, usa la rama por defecto que pueda verificar. Si tampoco puede verificarla, pregunta antes de usar una rama.

### User Story 3 - Consultar un README fiel al catálogo (Priority: P3)

Como persona que evalúa el toolkit en inglés o en español, quiero que el resumen de skills coincida con el catálogo y que la descripción de `constitution` incluya el roadmap.

Why this priority: Las inconsistencias son visibles al consultar la documentación y se pueden verificar por separado del flujo de ejecución.

Independent Test: Comparar ambos README con los paths únicos de skills de `catalog.yaml` y con el flujo de `constitution`.

Acceptance Scenarios:

1. Dados los perfiles y el pack de utilidades actuales, cuando se leen el badge y el texto de cada README, ambos muestran el total de 14 skills únicas del catálogo.
2. Dada la ejecución de `constitution`, cuando se consulta su entrada en la tabla de cualquiera de los dos README, la descripción identifica `product-spec`, `tech-spec` y `roadmap` en su orden.

## Edge Cases

- Si el repositorio carece de definiciones nativas de agentes, el plan puede generarse con tareas sin etiquetas de agente.
- Si existen las dos carpetas de agentes y comparten un nombre con descripciones distintas, prevalece la definición del runtime activo si ese agente está disponible.
- La finalización puede ejecutarse en plataformas sin herramientas para enumerar los procesos que escuchan en un puerto.
- Si la ejecución carece de datos fiables para atribuir un commit, el mensaje se genera sin `Co-Authored-By`.

## Requirements (mandatory)

### Functional Requirements

- FR-001: `plan-feature` DEBE descubrir definiciones en `.claude/agents/*.md` y `.codex/agents/*.toml`, interpretar el nombre y la descripción de cada formato y atribuir tareas únicamente a nombres reales que puedan usarse en la sesión. Si el mismo nombre aparece en ambas carpetas, DEBE usar únicamente la definición nativa del runtime activo para ese nombre. Si no puede determinar cuál está activa o el agente no es invocable, puede dejar la tarea sin etiqueta.
- FR-002: Si falta `planner`, `plan-feature` DEBE usar una alternativa genérica disponible para generar `plan.md`.
- FR-003: `implement-feature` y `clean-feature` DEBEN resolver la delegación a un agente disponible en los pasos que actualmente invocan `implementation-agent`.
- FR-004: Las instrucciones DEBEN eliminar o sustituir las referencias a la skill `agentic-loop` y a la sección `Production data safety` de `CLAUDE.md`. El tratamiento de `@human` conserva la intervención exclusiva de la persona en esos pasos.
- FR-005: `clean-feature`, `implement-feature` y `new-issue` DEBEN sustituir sus referencias fijas a `dev` por la rama de integración que declare la política del repositorio anfitrión. Si no hay rama declarada, DEBEN usar la rama por defecto verificable del remoto. Si tampoco pueden verificarla, DEBEN preguntar antes de actuar sobre una rama o de indicarla en un issue. `clean-feature` DEBE respetar el flujo de publicación del repositorio, incluido el enlace al issue cuando corresponda. En este repositorio, una limpieza que cambia `main` entra por una PR con título `chore:`.
- FR-006: Las plantillas de commit de `clean-feature` solo PUEDEN incluir `Co-Authored-By` con una atribución verificable para la ejecución y permitida por la política del repositorio. Cuando falte evidencia fiable, DEBEN omitir el campo.
- FR-007: `implement-feature` DEBE retirar el paso de limpieza por puerto. La finalización debe funcionar en los entornos que admite el toolkit y dejar activos los procesos de desarrollo.
- FR-008: `README.md` y `README-ES.md` DEBEN mostrar el mismo total de skills únicas que el catálogo en el badge y en el texto.
- FR-009: Las tablas de skills de ambos README DEBEN describir la secuencia completa de `constitution`, incluido `roadmap`.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Los planes de repositorios con agentes nativos pueden asignar tareas a esos agentes desde el cliente correspondiente. La planificación sigue disponible en una instalación sin `planner`.
- SC-002: Las instrucciones de planificación, implementación y limpieza permiten resolver las referencias auditadas en la instalación estándar. La finalización preserva los procesos externos y los cambios de limpieza a `main` se proponen mediante PR.
- SC-003: Los dos README coinciden con el catálogo en el recuento y describen la misma secuencia para `constitution`.

## Assumptions

- `catalog.yaml` y las configuraciones nativas instaladas aportan las referencias de agentes y skills. `setup-ai.md`, paso 4, documenta las ubicaciones instaladas para cada cliente.
- El bloque coincide en archivos con 004 (`plan-feature`, `clean-feature`), 005 (`implement-feature`) y 006 (`clean-feature`). El alcance de 008 se centra en el descubrimiento, las referencias y la documentación que recoge su hilo.

## Existing Behavior & Coverage

- Change boundary: `ai-toolkit/skills/plan-feature/SKILL.md` descubre solo `.claude/agents/*.md` en el paso 4, invoca `planner` en el paso 5 y cita `agentic-loop` en el formato de tareas. Se confirmó que `catalog.yaml` y `ai-toolkit/agents/` carecen de `planner` e `implementation-agent` y que `agentic-loop` carece de una skill distribuida. `implement-feature/SKILL.md` usa `implementation-agent` en paralelo y `clean-feature/SKILL.md` lo usa al actualizar las specs. `CLAUDE.md` existe y remite a `AGENTS.md`. La sección `Production data safety` que cita `implement-feature` no aparece en esos archivos.
- Change boundary: `clean-feature/SKILL.md` fija `dev` en sus instrucciones de enlace, publicación y resumen, y sus dos ejemplos de commit fijan `Co-Authored-By: Claude Sonnet 4.6`. `AGENTS.md` exige PR para `main` y la referencia local `origin/HEAD` apunta a `origin/main`. Hay otras menciones fijas de `dev` en la base de PR de `implement-feature` y en la plantilla de `new-issue`. En el paso 5a, `implement-feature` identifica procesos por puerto con `Get-NetTCPConnection` y usa `Stop-Process -Force` sin comprobar el origen del proceso.
- Change boundary: Ambos README muestran 15 en el badge y 14 en el texto. El catálogo declara 14 rutas de skill únicas. El roadmap aparece en la introducción al ciclo de ambos README y falta en las entradas de `constitution` de las dos tablas.
- Related coverage: `.github/scripts/verify-aisy-prefix.ps1` comprueba prefijos de invocaciones públicas y destinos prescritos para las skills declaradas. `.github/scripts/verify-aisy-install-matrix.ps1` comprueba rutas, copia por hash y conservación de instalaciones previas al simular la instalación de skills de `default`, `ui-ux` y `utils` en ambos clientes. Esas comprobaciones no ejercitan el descubrimiento de agentes, la resolución de subagentes, la publicación, la limpieza de procesos ni el recuento del README.
- Inspection limits: Se verificaron los hallazgos del hilo por lectura de las instrucciones, el catálogo, las variantes de agentes, los README y los scripts. `planner` e `implementation-agent` podrían existir en instalaciones personalizadas fuera del catálogo. La comprobación de ejecución queda para la implementación.
