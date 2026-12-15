# Instalar instrucciones del toolkit en AGENTS.md y CLAUDE.md sin pisar lo del usuario
Feature Branch: 20261214-instrucciones-agents-md
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/82
Roadmap Item: F3.1

Created: 2026-12-14

Status: Draft

Input: User description: "issue 82"

## User Scenarios & Testing (mandatory)

### User Story 1 - El agente sabe qué ofrece el toolkit sin perder lo que el repo ya tenía (Priority: P1)

Al instalar el toolkit, el repositorio recibe un `AGENTS.md` con un bloque gestionado que explica qué se ha instalado y que existe observabilidad local opcional: la persona decide si activarla y sus datos quedan en el repositorio. Si no había `AGENTS.md`, se crea. Si ya lo había, se ofrece añadir solo el bloque al final.

Why this priority: es el objetivo de la feature, y no puede lograrse a costa del contenido escrito por la persona.

Independent Test: instalar en un repositorio de prueba sin `AGENTS.md` y en otro con uno propio, y comparar los bytes antes y después.

Acceptance Scenarios:

1. Given un repositorio sin `AGENTS.md`, When termina la instalación, Then existe un `AGENTS.md` cuyo SHA-256 coincide con el de la fuente declarada en el catálogo.
2. Given un `AGENTS.md` sin bloque gestionado, When la persona acepta añadirlo, Then el bloque queda insertado al final y no cambia ningún byte anterior.
3. Given un `AGENTS.md` sin bloque gestionado, When la persona lo rechaza, Then no se modifica ningún fichero de instrucciones.
4. Given un `AGENTS.md` con solo uno de los dos marcadores, o con marcadores duplicados o anidados, When se instala, Then no se escribe en él y el informe explica la causa.
5. Given un repositorio sin `AGENTS.md` y con un `CLAUDE.md` sin import, When la persona rechaza el import, Then no se crea ni se modifica ningún fichero de instrucciones.

### User Story 2 - Claude Code carga el bloque (Priority: P2)

Cuando el destino incluye Claude Code, `CLAUDE.md` importa `AGENTS.md` con `@AGENTS.md`, sin alterar lo que la persona tuviera escrito. Una ejecución solo de Codex no toca `CLAUDE.md`.

Why this priority: sin el import, un `CLAUDE.md` existente impide que Claude Code cargue `AGENTS.md`, y el bloque no sirve.

Independent Test: abrir una sesión real de Claude Code en un repositorio instalado, con y sin `CLAUDE.md` previo, y comprobar que el bloque está cargado.

Acceptance Scenarios:

1. Given un repositorio sin `CLAUDE.md` y destino Claude Code, When se instala el bloque, Then se crea `CLAUDE.md` solo con el import y una sesión real carga el bloque.
2. Given un `CLAUDE.md` que no importa `AGENTS.md`, When la persona acepta, avisada de que Claude cargará todo `AGENTS.md`, Then se añade el import sin alterar el resto y una sesión real carga el bloque.
3. Given un `CLAUDE.md` que ya importa `AGENTS.md`, When se instala, Then `CLAUDE.md` no cambia.
4. Given un destino solo Codex, When se instala, Then `CLAUDE.md` no se lee ni se escribe.

### User Story 3 - Reinstalar pone al día el bloque sin perder lo añadido (Priority: P3)

Al repetir el setup, si el bloque difiere de la fuente (porque la persona lo editó o porque hay una versión nueva), se pregunta antes de tocarlo. El resto de cada fichero se conserva.

Why this priority: mantiene las instrucciones actuales sin riesgo para el contenido propio; depende de que la instalación inicial funcione.

Independent Test: reinstalar sobre un bloque idéntico, uno desactualizado y uno con líneas propias, y comparar los ficheros.

Acceptance Scenarios:

1. Given un bloque igual al de la fuente, When se reinstala, Then el resultado es `unchanged` y no se escribe.
2. Given un bloque distinto del de la fuente, When la persona elige sobrescribir, Then solo se reemplaza el tramo entre los marcadores, incluidos estos.
3. Given un bloque con líneas añadidas por la persona, When elige realinear, Then el bloque incorpora la versión nueva y conserva dentro lo añadido, sin cambios fuera de los marcadores.
4. Given un bloque distinto del de la fuente, When la persona no autoriza ningún cambio, Then el fichero no se modifica y el informe lo indica.

## Edge Cases

- ¿Qué pasa si los marcadores están citados dentro del texto en lugar de solos en su línea? Solo cuentan los marcadores solos en su línea, y el texto del bloque no los cita.
- ¿Qué pasa con un fichero con BOM o con un fin de línea distinto del de la fuente? Se conservan el BOM y el fin de línea, las líneas insertadas usan el del fichero y la diferencia de fin de línea no cuenta como un bloque distinto.
- ¿Qué pasa en un destino que incluye Codex con `AGENTS.override.md` o con un `AGENTS.md` de más de 32 KiB? Se avisa a la persona.
- ¿Qué pasa en la ruta Other? El bloque se copia solo si la documentación oficial de la plataforma confirma que lee `AGENTS.md`.
- ¿Cómo se informa un fallo de descarga, escritura o verificación? Como estado del fichero raíz afectado, con su causa, sin detener los artefactos independientes.

## Requirements (mandatory)

### Functional Requirements

- FR-001: System MUST tener una única fuente del bloque en `ai-toolkit/instructions/`, declarada en `catalog.yaml` bajo una clave de instrucciones.
- FR-002: El bloque MUST estar delimitado por los marcadores `aisy-toolkit:begin` y `aisy-toolkit:end`, cada uno solo en su línea, e indicar que lo gestiona el toolkit y que reinstalar pregunta antes de cambiarlo.
- FR-003: El bloque MUST explicar qué instala el toolkit (skills `aisy-*` y agentes nativos), que no se editan en el repositorio y cómo actualizarlos. El borrador de la issue #82 es la base del texto.
- FR-004: El bloque MUST describir la observabilidad local como opcional, sin darla por activa ni pedir activarla: la persona decide, el agente no la activa, desactiva ni elimina sin que se lo pidan, requiere Windows y un repositorio Git, y los datos quedan en `<git-common-dir>/aisy/observability/`. El bloque enlaza la guía de activación y la documentación, y menciona la acción `Status`.
- FR-005: System MUST crear sin preguntar `AGENTS.md` con los bytes literales de la fuente cuando no exista, salvo el caso de rechazo de FR-009.
- FR-006: System MUST pedir confirmación antes de añadir el bloque al final de un `AGENTS.md` existente y no crear ni modificar ningún fichero de instrucciones si se rechaza.
- FR-007: Cuando un bloque existente difiera de la fuente, System MUST preguntar antes de escribir y ofrecer: sobrescribirlo con la fuente, realinearlo (fusionar dentro del bloque la versión nueva conservando lo que ya contenía) o dejarlo como está. Sin una respuesta clara no se cambia. En ningún caso se altera un byte fuera del bloque, y se conservan BOM y fin de línea. Un bloque igual a la fuente, ignorando el fin de línea, queda `unchanged`.
- FR-008: System MUST no escribir e informar la causa cuando solo exista uno de los dos marcadores, o estén duplicados o anidados.
- FR-009: En destinos que incluyan Claude Code, System MUST dejar `CLAUDE.md` importando `AGENTS.md`: no tocarlo si ya lo importa, crearlo sin preguntar y solo con el import si no existe, e incluirlo en la misma pregunta de confirmación si existe sin import, avisando de que Claude cargará todo `AGENTS.md`. Si no hay `CLAUDE.md` en la raíz pero sí un `.claude/CLAUDE.md` sin import, no se crea sin preguntar: se trata como un `CLAUDE.md` existente sin import, con la misma pregunta y el mismo aviso. Lo mismo, cuando la persona ya tenía un `AGENTS.md`, si no hay `CLAUDE.md` en la raíz pero existe `CLAUDE.local.md` o un `CLAUDE.md` en una carpeta superior; solo se comprueba su presencia, sin leerlos. Si la presencia no puede comprobarse (por ejemplo, por permisos), se asume que no existen. Se considera importado si `CLAUDE.md` tiene una línea `@AGENTS.md` o `@./AGENTS.md`, o `.claude/CLAUDE.md` una línea `@../AGENTS.md`; no se siguen imports indirectos y `CLAUDE.local.md` no se lee ni se modifica (solo se comprueba si existe).
- FR-010: En destinos solo Codex, System MUST NOT leer ni escribir `CLAUDE.md`.
- FR-011: En destinos que incluyan Codex, System MUST avisar si existe `AGENTS.override.md` o si `AGENTS.md`, contando ya el bloque, supera 32 KiB, indicando que Codex puede no cargar el bloque.
- FR-012: En la ruta Other, System MUST copiar el bloque solo si la documentación oficial confirma que la plataforma lee `AGENTS.md`.
- FR-013: El informe final MUST dar el estado de cada fichero de instrucciones de la raíz.
- FR-014: El límite de escritura de la instalación MUST ampliarse a `AGENTS.md` y `CLAUDE.md`, y los contratos que lo declaran (incluidas las plantillas de lanzadores, la ruta Other y la regla de "exactly three decisions") MUST quedar coherentes con este paso. Se mantienen las tres decisiones fijas y las confirmaciones sobre ficheros de instrucciones son condicionales, como la limpieza de nombres antiguos.
- FR-015: System MUST comprobar en CI, de forma estática, que el catálogo declara una fuente existente, que sus marcadores están solos en su línea y no se citan en el texto, y que `setup-ai.md`, sus plantillas de lanzadores y `setup-other.md` incluyen este paso.
- FR-016: El informe de una instalación que no escriba el bloque o el import MUST decirlo, sin presentarlo como instalado.

### Key Entities (include if feature involves data)

- Fuente del bloque: fichero de instrucciones del catálogo, declarado en `catalog.yaml`.
- Bloque gestionado: tramo de `AGENTS.md` entre los dos marcadores, propiedad del toolkit. Lo que haya fuera pertenece a la persona, y lo que ella añada dentro se conserva al realinear.
- Import de Claude Code: línea `@AGENTS.md` en `CLAUDE.md`.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Un `AGENTS.md` creado tiene el mismo SHA-256 que la fuente del catálogo.
- SC-002: Cero bytes modificados fuera del bloque gestionado y del import aceptado, cero cambios cuando la persona rechaza y ningún contenido del bloque perdido al realinear.
- SC-003: Una sesión real de Claude Code carga el bloque, con y sin `CLAUDE.md` previo.
- SC-004: Una ejecución solo de Codex no accede a `CLAUDE.md`.
- SC-005: Ningún bloque existente cambia sin autorización.

## Assumptions

- Enfoque de la issue: un `AGENTS.md` canónico con bloque gestionado e import desde `CLAUDE.md`. Quedan descartados el symlink, las secciones duplicadas, una frase que remita al fichero, generar el fichero entero y `.claude/rules/`.
- Según la documentación, sin verificar con sesiones reales: Claude Code lee `AGENTS.md` desde 2.1.277 solo si no hay `CLAUDE.md` ni `CLAUDE.local.md`; Codex ignora `CLAUDE.md`, no expande `@` y trunca a 32 KiB. Verificarlo con sesiones reales forma parte de la feature, antes de dar por bueno el enfoque.
- La issue #82 contiene un borrador del texto del bloque, en inglés, que sirve de punto de partida.
- ADR-001 se mantiene: la instalación sigue siendo texto interpretado por el agente. La verificación de la inserción en ficheros existentes requiere un ADR nuevo.
- Los lanzadores ya instalados no harán este paso hasta que se repita el bootstrap.
- Un bloque realinado sigue siendo distinto de la fuente, así que cada reinstalación volverá a preguntar.
- Esta definición sustituye a la issue #82 en la actualización del bloque: ya no se reemplaza sin confirmación.
- Fuera de alcance: ofrecer quitar el bloque al reinstalar (se quita a mano), arreglar `verify-setup-fetch-contract.test.sh` y cambiar el `CLAUDE.md` de este repositorio.
- Decisiones delegadas en Claude y revisables: fin de línea, detección del import, aviso de Codex, mención de `Status`, alcance de CI, decisiones condicionales y exclusiones.

## Existing Behavior & Coverage

- Change boundary: es nuevo escribir `AGENTS.md` y `CLAUDE.md`. Hoy `setup-ai.md` solo escribe en `.claude/`, o en `.agents/` y `.codex/`, además del lanzador global autorizado; declara tres decisiones por ejecución (destino, perfil y lanzador) y sus plantillas de lanzadores validan `profiles` y `packs.utils` del catálogo. `setup-other.md` escribe solo en destinos documentados de la plataforma. La observabilidad ya es opcional, ajena a `setup-ai`, guarda sus datos en `<git-common-dir>/aisy/observability/` y en `origin/main` ya incluye la acción `Status` (#76, PR #83).
- Related coverage: `.github/scripts/verify-aisy-install-matrix.ps1` simula la copia literal de skills por plataforma y perfil, comprueba que se conserva una skill histórica y busca tres literales de los lanzadores en `setup-ai.md`. `.github/scripts/verify-aisy-prefix.ps1` (y su variante `.sh`) comprueba por texto los destinos `aisy-` y las invocaciones con prefijo. No se ha encontrado cobertura de `AGENTS.md`, `CLAUDE.md` ni de la inserción en ficheros existentes.
- Inspection limits: no se han ejecutado las comprobaciones de CI ni sesiones reales de Claude Code o Codex. `.github/scripts/verify-setup-fetch-contract.test.sh`, fuera de `verify.yml`, falla hoy en local (81 comprobaciones fallidas), así que no sirve como evidencia del contrato actual. La inspección se hizo con `main` local 47 commits por detrás de `origin/main`; las specs raíz y la documentación de observabilidad se leyeron de `origin/main`.

## Spec impact

- `specs/product-spec.md#🏗️ Architecture`: el setup también gestiona los ficheros de instrucciones de la raíz.
- ``specs/product-spec.md#One-liner (fetch of `setup-ai`)``: el efecto secundario incluye `AGENTS.md` y `CLAUDE.md`.
- `specs/product-spec.md#Operating contract`: nueva confirmación para ficheros existentes y estado por fichero raíz en el informe.
- `specs/product-spec.md#Re-installation / update`: reinstalar pregunta antes de sobrescribir o realinear el bloque gestionado.
- ``specs/tech-spec.md#`setup-ai.md` — Installation instructions``: paso de instalación del bloque y del import.
- ``specs/tech-spec.md#`setup-other.md` — Experimental project-level installation``: copia condicionada del bloque.
- `specs/tech-spec.md#Global launcher — user-level command`: las plantillas incorporan el paso.
- ``specs/tech-spec.md#`catalog.yaml` — Catalog manifest``: clave nueva de instrucciones.
- `specs/tech-spec.md#⚠️ Error Handling`: marcadores inválidos, rechazo, bloque distinto y avisos de Codex.
- `specs/tech-spec.md#📋 Logging`: estados de los ficheros de la raíz en el informe.
- `specs/tech-spec.md#🧪 Testing Strategy`: comprobaciones del bloque y sesiones reales.
- ``specs/tech-spec.md#ADR-003: `catalog.yaml` as an explicit catalog manifest``: el manifiesto declara también las instrucciones.
- `specs/tech-spec.md#ADR-007: Target-scoped canonical launcher without self-update`: cambio en las plantillas conservadas.
- `specs/tech-spec.md#ADR-008: Experimental installation derived from official platform documentation`: regla para el bloque en Other.
- `specs/tech-spec.md#ADR: verificación de la inserción en ficheros existentes` (new)
