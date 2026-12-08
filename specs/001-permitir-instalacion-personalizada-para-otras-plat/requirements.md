# Permitir instalación personalizada para otras plataformas agénticas
Feature Branch: 001-permitir-instalacion-personalizada-para-otras-plat
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/68

Created: 2026-12-08

Status: Draft

Input: User description:

> ## Descripción
>
> Añadir al onboarding una opción de destino **Otros (instalación personalizada)** para instalar My AIsy Toolkit en la plataforma agéntica que indique el usuario. Copilot, Devin y Antigravity son ejemplos. El destino se introduce como texto libre y su compatibilidad se evalúa para el producto y la variante elegidos. Mantener los destinos existentes de Claude Code y Codex CLI, incluida la selección explícita de ambos.
>
> La instalación personalizada debe investigar la documentación oficial vigente del producto concreto y utilizarla para determinar cómo admite skills, agentes y demás artefactos, sus formatos, nombres y ubicaciones. El objetivo es adaptar la instalación a la plataforma seleccionada sin suponer que todas tienen las mismas capacidades.
>
> ## Comportamiento deseado
> 1. El usuario elige **Otros (instalación personalizada)** e indica el producto y, cuando afecte a la instalación, la variante o versión que utiliza.
> 2. El agente consulta la documentación oficial vigente del producto concreto y recoge enlaces a las instrucciones pertinentes sobre configuración, descubrimiento y uso de skills y agentes.
> 3. Antes de escribir, se muestra una vista previa de la instalación en el repositorio. Para cada artefacto se indica la ruta, el nombre, el formato, los requisitos del destino y si puede copiarse tal cual, necesita una adaptación verificable o queda fuera por incompatibilidad o falta de evidencia.
> 4. Se escriben los archivos compatibles y se informa por separado de cuáles se han escrito, cuáles detecta la plataforma y cuáles se han podido ejecutar. Cuando la sesión no permita comprobar alguna de esas fases, se indica que queda sin verificar.
> 5. Si la documentación es inaccesible, insuficiente o la plataforma no admite alguna capacidad, se explica la limitación sin inventar rutas, formatos ni compatibilidad.
>
> ## Criterios de aceptación
>
> - [ ] La opción **Otros (instalación personalizada)** acepta el producto y la variante en texto libre. Los destinos Claude Code, Codex CLI y Ambos siguen disponibles.
> - [ ] Antes de instalar se consultan fuentes oficiales relevantes y se indican sus enlaces; se identifican versión o variante cuando sean necesarias.
> - [ ] Se documentan rutas, nombres, formatos, mecanismos de descubrimiento y capacidades disponibles o ausentes, distinguiendo lo confirmado de lo desconocido.
> - [ ] Se comprueba antes de escribir si el destino admite el prefijo `aisy.` y exige que el nombre del frontmatter coincida con el directorio. Si requiere una adaptación, se define y verifica en la salida de instalación, incluyendo las referencias entre skills que puedan verse afectadas. Se conserva la fuente única distribuible. Si la adaptación no se puede validar, se omite el artefacto y se explica el motivo.
> - [ ] La vista previa muestra las rutas, los formatos y los límites antes de escribir. El informe final distingue **escrito**, **detectado** y **ejecutado** e indica las comprobaciones pendientes.
> - [ ] Cuando falten documentación o acceso suficientes, el flujo se detiene o limita a lo verificable e informa claramente de qué falta.
> - [ ] Se especifican pruebas representativas de nombres y formatos compatibles y con adaptación, de detección y ejecución, y de documentación inaccesible o capacidades no admitidas.
>
> ## Contexto y decisiones pendientes
>
> Actualmente `setup-ai.md` contempla Claude Code, Codex CLI y ambos, con artefactos y destinos específicos. Las skills del toolkit usan `name: aisy.*`. La [especificación Agent Skills](https://agentskills.io/specification#name-field) no admite puntos en `name` y pide que coincida con el directorio. La [guía de integración](https://agentskills.io/client-implementation/adding-skills-support#lenient-validation) contempla clientes con validación más permisiva, por lo que la comprobación corresponde al destino elegido. La propuesta se centra en instalar en el repositorio. El lanzador global para **Otros** queda para una fase posterior.
>
> El discovery sobre conectividad y métodos de descarga se sigue por separado en #67. Esta propuesta no implica implementar todavía el flujo.

## User Scenarios & Testing (mandatory)

### User Story 1 - Instalar el toolkit en la plataforma elegida (Priority: P1)

Como persona que usa otra plataforma agéntica, quiero indicar qué producto utilizo, revisar cómo se instalará el toolkit en mi repositorio y saber qué quedó escrito, detectado y ejecutado.

Why this priority: El valor de **Otros** depende de que la instalación se ajuste al destino concreto y de que el informe refleje lo que la sesión pudo comprobar.

Independent Test: En un repositorio de prueba, elegir **Otros**, indicar un producto y su variante en texto libre y contrastar la vista previa con las fuentes oficiales, los archivos resultantes y las comprobaciones disponibles en ese destino.

Acceptance Scenarios:

1. Dado un destino documentado que admite el nombre y formato de un artefacto tal cual, cuando se elige **Otros** y se indica el producto y la variante pertinente, entonces la vista previa enlaza la evidencia, identifica la ruta y el formato y muestra el artefacto como copia directa antes de escribir.
2. Dada una variante con reglas de nombre distintas para la que existe una adaptación verificable, cuando se instala una skill con referencias afectadas, entonces la vista previa anticipa los cambios y la salida instalada cumple las reglas documentadas de nombre, directorio y formato, con las referencias coherentes y la fuente distribuible intacta.
3. Dada una instalación en una sesión con acceso a detección y ejecución, cuando se comprueban los archivos en el destino, entonces el informe registra los resultados de escritura, detección y ejecución de forma independiente.
4. Dado un destino cuya documentación no es accesible o no aporta evidencia suficiente para un artefacto, cuando se prepara la instalación, entonces el artefacto queda fuera con un motivo visible y la escritura se limita a los artefactos verificables.
5. Dada una variante cuya documentación confirma que carece de una capacidad necesaria, cuando se prepara la instalación, entonces se identifica esa capacidad como no admitida y se omiten los artefactos que dependen de ella.

### User Story 2 - Invocar la skill sugerida desde el agente actual (Priority: P2)

Como usuario del toolkit, quiero que la sugerencia del siguiente paso muestre cómo invocar la skill en la sesión que estoy usando.

Why this priority: La sintaxis de invocación permite pasar al siguiente paso directamente desde la sugerencia.

Independent Test: Completar un flujo que recomiende `aisy.plan-feature` en Codex CLI y en Claude Code. En cada sesión, usar la vía indicada para acceder a la skill instalada.

Acceptance Scenarios:

1. Dada una sesión de Codex CLI donde se ha comprobado que `aisy.plan-feature` se puede invocar desde el selector, cuando el toolkit recomienda planificar, entonces indica escribir `$` y elegir `aisy.plan-feature`.
2. Dada una sesión de Claude Code con la misma skill instalada, cuando el toolkit recomienda planificar, entonces muestra `/aisy.plan-feature` en el mensaje.
3. Dada una sesión de Codex CLI donde la invocación de `aisy.plan-feature` desde el selector falla o está sin verificar, cuando el toolkit recomienda planificar, entonces identifica la skill por su nombre en lenguaje natural e indica la ruta de su `SKILL.md` si la conoce.

## Edge Cases

- Si la variante o versión condiciona las capacidades, se identifica antes de evaluar la compatibilidad. Si la información disponible no permite resolverla, las capacidades afectadas quedan sin confirmar.
- Si identificar o invocar un artefacto requiere acceso que la sesión no tiene, la fase correspondiente queda sin verificar aunque el archivo se haya escrito.
- Si una adaptación no permite verificar una referencia obligatoria afectada entre skills, es decir, necesaria para completar la skill, se omite el artefacto afectado y se explica la limitación.
- Una referencia obligatoria escrita sin prefijo, como `product-spec` en `aisy.constitution`, se satisface con el artefacto instalado correspondiente (`aisy.product-spec` o el nombre mapeado). La diferencia de nombre no justifica omitir la skill.
- Si una referencia opcional, que sugiere una siguiente acción, no está disponible, se trata igual en copia directa y en adaptación: se conserva la sugerencia y se lista como no disponible con su motivo. El mapeo de nombres no modifica una copia directa: si un artefacto necesita cambiar una referencia, es una adaptación.

## Requirements (mandatory)

### Functional Requirements

- FR-001: El onboarding debe ofrecer **Otros (instalación personalizada)** y aceptar en texto libre el producto y, cuando afecte a la instalación, su variante o versión. Claude Code, Codex CLI y la selección explícita de Ambos deben seguir disponibles.
- FR-002: El flujo personalizado debe consultar antes de escribir la documentación oficial vigente del destino concreto, registrar los enlaces pertinentes e identificar las rutas, los nombres, los formatos, el descubrimiento y el uso de los artefactos candidatos. Debe evaluar la compatibilidad de cada skill y agente candidato del catálogo y aplicar la misma comprobación a los demás recursos que el catálogo incorpore en el futuro. Debe distinguir las capacidades confirmadas, ausentes y desconocidas.
- FR-003: Antes de escribir cualquier artefacto, el flujo debe mostrar una vista previa de la instalación en el repositorio de destino. Debe incluir la ruta, el nombre, el formato y los requisitos de cada candidato, indicar si corresponde copiarlo tal cual, adaptarlo de forma verificable u omitirlo, y explicar el motivo de las omisiones.
- FR-004: Antes de escribir, el flujo debe comprobar si el destino admite el prefijo `aisy.` y si exige que `name` en el frontmatter coincida con el directorio. Si se requiere una adaptación, debe definirla y comprobar en la salida el nombre, el formato y las referencias entre skills afectados, conservando la fuente única distribuible. Antes de la vista previa, ninguna salida adaptada, frontmatter incluido, debe conservar el nombre original de una skill renombrada, tampoco en autorreferencias ni en formas con `/`. Cada adaptación debe registrar sus transformaciones con su evidencia y listarlas en la vista previa. Antes de esta y en la relectura, toda diferencia respecto a la fuente debe pertenecer a una de ellas; antes de la vista previa, una diferencia ajena se deshace o se omite el artefacto. Sin un requisito documentado del destino no se reescribe prosa, no se borran párrafos ni se renombran herramientas.
- FR-005: El flujo debe escribir en el repositorio solo artefactos con compatibilidad sustentada o con una adaptación que pueda verificarse. Si faltan documentación, acceso o capacidad, o la adaptación no se puede verificar, debe omitir el artefacto y explicar qué evidencia o capacidad falta.
- FR-006: El informe debe indicar por artefacto el resultado de escritura, detección y ejecución. Para marcar un artefacto como ejecutado, debe invocarse mediante el mecanismo documentado del destino, completar la ejecución sin error y mostrar un resultado atribuible al artefacto. Cuando una fase no pueda comprobarse en la sesión, debe quedar identificada como sin verificar.
- FR-007: Si la ruta de destino de un artefacto ya contiene un archivo diferente, el flujo debe mostrar el conflicto y pedir autorización explícita antes de sobrescribirlo. Si el usuario no la concede, debe conservar el archivo y omitir el artefacto.
- FR-008: Cuando una skill del toolkit recomiende otra skill como siguiente acción, la sugerencia debe seguir la forma de invocación de la sesión que la muestra. En Codex CLI debe indicar escribir `$` y seleccionar `aisy.<nombre>` cuando se haya comprobado que el selector permite invocarla. Si el selector falla o esa invocación está sin verificar, la sugerencia debe indicar en lenguaje natural el nombre de la skill y la ruta de su `SKILL.md` cuando se conozca. En Claude Code debe mostrar `/aisy.<nombre>`. Si ambos destinos están instalados, la invocación sugerida sigue dependiendo de la sesión activa. La regla se define en las fuentes compartidas de las skills. [Skills de Codex](https://learn.chatgpt.com/docs/build-skills#how-chatgpt-and-codex-use-skills) · [Skills de Claude Code](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name)

### Key Entities

- Destino personalizado: producto y, cuando corresponda, variante o versión, con las capacidades y restricciones sustentadas por sus fuentes oficiales.
- Artefacto candidato: skill, agente u otro archivo con una fuente, un destino previsto y una decisión de copia, adaptación u omisión. Su resultado registra de forma independiente escritura, detección y ejecución.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: Los cuatro destinos siguen disponibles y en **Otros** el producto y la variante se pueden indicar sin recurrir a una lista cerrada.
- SC-002: Cada artefacto escrito tiene una entrada previa que permite comprobar la ruta, el nombre, el formato y el fundamento oficial de su compatibilidad. Si se adaptó, su salida y las referencias afectadas se pueden contrastar con las reglas del destino.
- SC-003: El informe permite comprobar qué artefactos se escribieron, cuáles se detectaron, cuáles se ejecutaron y qué comprobaciones siguen pendientes.
- SC-004: Cuando falta evidencia o capacidad para un artefacto, la vista previa o el informe identifica la limitación y el repositorio de prueba permite constatar su omisión.
- SC-005: Para una misma skill instalada, la sugerencia de siguiente paso permite identificarla y seguir la vía de invocación comprobada en cada sesión. Una comprobación en Codex CLI confirma si el nombre con punto se puede invocar desde el selector para decidir qué indicación mostrar.

## Assumptions

- Copilot, Devin y Antigravity son ejemplos de destinos que el usuario podría indicar.
- La instalación personalizada se limita al repositorio de destino. El lanzador global para **Otros** queda para una fase posterior.
- La investigación de conectividad y métodos de descarga se sigue por separado en el issue #67.

## Existing Behavior & Coverage

- Change boundary: Los pasos 1–5 de `setup-ai.md` seleccionan explícitamente Claude Code, Codex CLI o Ambos y planifican desde `catalog.yaml` una copia literal de skills comunes y agentes nativos. Los ADR-002 a ADR-004 de `specs/tech-spec.md` documentan el catálogo único y la separación de agentes. La ruta nueva deriva sus destinos y adaptaciones de la documentación del producto elegido.
- Related coverage: `.github/scripts/verify-aisy-install-matrix.ps1` simula la copia de las skills de `default`, `ui-ux` y `utils` para Claude y Codex, comprueba los destinos, los hashes y la conservación de una instalación anterior. `.github/scripts/verify-aisy-prefix.ps1` comprueba las rutas declaradas y busca invocaciones sin el prefijo esperado en los archivos públicos.
- Inspection limits: Las comprobaciones revisadas cubren los destinos nativos mediante contratos estáticos o copias simuladas. El alcance inspeccionado carece de comprobaciones de descubrimiento o ejecución en una plataforma elegida mediante **Otros**.
- Sugerencias de skills: Los bloques de cierre de `ai-toolkit/skills/clarify-feature/SKILL.md` y `ai-toolkit/skills/specify-feature/SKILL.md` muestran `/aisy.plan-feature` de forma fija. `README.md` ya distingue las sintaxis nativas al documentar el lanzador `aisy.setup-ai`. `.github/scripts/verify-aisy-prefix.ps1` comprueba el prefijo `aisy.` en menciones con ambos símbolos. El código publicado de Codex excluye el punto del nombre al analizar menciones de texto y valida los caracteres al vincularlas desde el selector de la terminal. La sugerencia y la invocación quedan por verificar en sesiones reales de ambos agentes. [Análisis de menciones de Codex](https://github.com/openai/codex/blob/main/codex-rs/skills/src/mentions.rs#L210-L212) · [Validación de menciones en el selector de Codex](https://github.com/openai/codex/blob/main/codex-rs/tui/src/bottom_pane/chat_composer.rs#L2901-L2918)

