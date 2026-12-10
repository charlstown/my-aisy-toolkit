# Verificación del #68

_La [repetición en sesión real](#repetición-con-modelo-real-y-revisión-candidata) amplía la comprobación inicial._

## Lote 3 · Catálogo, destinos nativos y sugerencias

Fecha: 2026-12-08 · Windows 11 · Claude Code 2.1.339 · Codex CLI 0.174.0

**Resultado: verificación parcial.** El onboarding no se ha ejecutado con un modelo real. Con el HOME temporal ambos clientes responden `Not logged in` y no se copiaron credenciales. Hay además un script obligatorio que falla igual que en la base.

### Revisión verificada

HEAD `08bab80` más los cambios sin commitear de los lotes 1 y 2. Base de contraste: `origin/main` (`ca2748e`).

| Archivo | SHA-256 |
|---|---|
| `setup-ai.md` | `8b64d4e5ef8a987fee351d9b0f8058f690e754dd4f93ccf6fbdb44902f0936c6` |
| `catalog.yaml` | `1e265b6ca1998bdffc50f0269b51c6de0f0fa84db6138fc01722f5ee86e7a88b` |
| `ai-toolkit/skills/plan-feature/SKILL.md` | `a17a939addf83882e9eaf9ff77d814385b142dc343d63b2c0aab3fbdb5a2a04d` |

### Comprobaciones estáticas

| Comprobación | Candidata | Base |
|---|---|---|
| `verify-aisy-install-matrix.ps1` | Pasa (exit 0, 47 comprobaciones) | Pasa |
| `verify-aisy-prefix.ps1` | **Falla** (exit 1) | Falla igual |
| `verify-setup-fetch-contract.test.sh` (contraste) | 4 tests, 81 aserciones fallidas | Salida idéntica |

```
> powershell -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1
OK: 47 prefixed skill installs verified across Claude/Codex, default/ui-ux, and utils.

> powershell -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1
FAIL: missing 'copy bytes literally' in setup-ai.md
1 static aisy-prefix check(s) failed.
```

La matriz es una copia simulada: no prueba el comportamiento del instalador.

Además:

- `catalog.yaml` no cambia y las 11 skills modificadas siguen declaradas con la misma ruta.
- Las dos plantillas de lanzador de `setup-ai.md` son idénticas a las de la base.
- Las recomendaciones de siguiente paso revisadas usan `{invoke aisy.<name>}`. Las menciones fijas `/aisy.*` que quedan en el cuerpo son descripciones de argumentos o instrucciones para el agente.

### Método de las sesiones

- Repos vacíos (`git init`) y HOME, `CLAUDE_CONFIG_DIR` y `CODEX_HOME` temporales bajo `<scratchpad>\v68`.
- **Los repos de prueba se poblaron con un script propio** (copia literal desde la candidata: 15 skills y 6 agentes por destino, perfil `ui-ux` más utils; `default` es un subconjunto). No son una instalación hecha por `setup-ai.md`.
- Los binarios reales de ambos clientes se apuntaron a un proveedor local falso, con una clave ficticia, que registra cada petición y responde `MOCK-REPLY`. Esto permite observar el descubrimiento y la expansión que hace el cliente. **No dice nada sobre lo que haría un modelo.**
- La TUI de Codex se manejó en un pseudoterminal (`pywinpty` y `pyte` en un venv temporal), con `--no-daemon` porque la ruta del socket del HOME temporal supera el límite.
- No se usaron flags para saltar permisos o sandbox.

### Descubrimiento nativo (observado en el cliente)

| Repo de prueba | Claude Code: skills `aisy.*` / agentes del toolkit | Codex: skills `aisy.*` / roles del toolkit |
|---|---|---|
| Solo Claude | 15 / 6 | 0 / sin comprobar |
| Solo Codex | 0 / 0 | 15 / 6 |
| Ambos | 15 / 6 | 15 / sin comprobar |

Fuentes: evento `init` de `claude -p --output-format stream-json --verbose`, `codex debug prompt-input` y la lista `Available roles` de la petición de la TUI. Cada cliente lee solo sus directorios. El aislamiento **al escribir** y la selección de **Ambos** por el instalador quedan sin verificar.

### Invocación de `aisy.plan-feature`

**Claude Code: funciona.** `claude -p "/aisy.plan-feature"` produjo en la petición `<command-name>/aisy.plan-feature</command-name>`, la ruta base de la skill y el cuerpo de su `SKILL.md`, en el repo de Claude y en el de ambos.

**Codex CLI: el selector no invoca el nombre con punto.** El selector `$` lista `aisy.plan-feature` e inserta `$aisy.plan-feature`, pero al enviar no se adjunta el `SKILL.md`.

| Entrada en la TUI | Bloque `<skill>` en la petición |
|---|---|
| Selector `$aisy.plan-feature` (repo de Codex) | No |
| Selector `$aisy.plan-feature` (repo de control) | No |
| **Control:** selector `$ctl-plan`, mismo archivo con `name` sin punto | **Sí**, con el cuerpo completo |
| Texto pegado `$aisy.plan-feature specs/x` | No |
| Lenguaje natural con nombre y ruta | No (no se esperaba inyección) |

Reproducción:

1. Crear un repo con `.agents/skills/aisy.plan-feature/SKILL.md` y una copia en `.agents/skills/ctl-plan/SKILL.md` con `name: ctl-plan`.
2. Abrir `codex`, escribir `$aisy.plan`, pulsar Enter para insertar y Enter para enviar.
3. Repetir con `$ctl-plan`.
4. Comparar la entrada enviada al modelo: solo el control lleva `<skill><name>ctl-plan</name>...`.

Coincide con el análisis de menciones citado en `requirements.md`, que excluye el punto del nombre.

Consecuencias:

- En Codex 0.174.0 corresponde la **alternativa textual** (nombre en lenguaje natural y ruta del `SKILL.md`). Es la que ordenan las skills cuando falta evidencia.
- El escenario 1 de la historia 2 no se puede cumplir en esta versión; aplica el escenario 3.
- La skill sigue apareciendo con nombre y ruta en la lista que recibe el modelo. Que un modelo real la lea y la ejecute al pedirla en texto queda sin verificar.

### Sin verificar

| Comprobación | Motivo |
|---|---|
| Onboarding con one-liner y con texto pegado, en ambos clientes | Sin sesión autenticada en el HOME temporal. No se preparó la copia de las instrucciones con referencias de prueba porque ninguna sesión podía ejecutarla |
| Que instrucciones, catálogo y descargas de una instalación correspondan a la candidata | Depende del onboarding. La URL publicada sirve `main`, no la candidata |
| Selección de perfil, utils automáticos, aislamiento al escribir y **Ambos** explícito | Depende del onboarding |
| Paso 6 (lanzador global) con HOME temporal | Depende del onboarding |
| Que **Otros** termine en el ámbito local | Depende del onboarding. Solo consta en el texto de `setup-ai.md` (pasos 4 y 5) |
| Flujo que termina recomendando `aisy.plan-feature` y forma sugerida en cada cliente | La forma la elige el modelo al interpretar `{invoke ...}`; el proveedor falso no la genera. No consta que un modelo real no muestre el marcador sin sustituir ni que evite `$` en Codex |
| Ejecución de skills y agentes | Requiere un modelo real |

Para cerrarlas hace falta que una persona inicie sesión en un HOME temporal (o autorice otra forma de sesión real) y repita los recorridos.

### Incidencias

1. **`verify-aisy-prefix.ps1` falla (preexistente).** Exige el literal `copy bytes literally`, que no está en `setup-ai.md` ni en la base. Es un desajuste entre script y documento; es el único fallo que reporta. Acción propuesta: que code-developer actualice la expectativa en un cambio aparte o en la integración.
2. **`verify-setup-fetch-contract.test.sh` falla (preexistente).** Salida idéntica a la base; ya recogido en el plan. No es una regresión del #68.
3. **Codex no invoca nombres con punto desde `$` (limitación del cliente).** Por inferencia, sin probarlo, afecta también a `$aisy.setup-ai`, que `README.md`, `README-ES.md`, `ai-toolkit/README.md` y la plantilla del lanzador presentan como invocación. Es anterior al #68. Acción propuesta: verificar el lanzador y abrir una issue aparte si se confirma.

## Lote 3 · Recorrido representativo de Otros

Fecha: 2026-12-08 · mismo `setup-ai.md` (`8b64d4e5…`) y `catalog.yaml` (`1e265b6c…`) de la sección anterior.

**Resultado: la preparación, la vista previa y la escritura se comportan según las instrucciones en los casos probados. Detección y ejecución quedan sin verificar.** Es un recorrido seguido por un agente, no una sesión del cliente destino.

### Método y límites

- El agente siguió los pasos 1 a 5 de **Otros** con un script propio, en un repositorio nuevo: `<scratchpad>\v68otros\repo`. Vistas previas, resultados y capturas del árbol (SHA-256) en `...\v68otros\salidas`, documentación descargada en `...\v68otros\docs`. Es una carpeta temporal.
- Las respuestas se fijaron antes de la vista previa (`...\v68otros\respuestas.md`). No hubo persona ni mecanismo de preguntas.
- Fuentes leídas del worktree. **No se probaron** el bootstrap, la cadena de métodos de descarga ni los reintentos. Los hashes son de los bytes locales (CRLF).
- No se instaló nada. No hay `copilot` ni `opencode` en el PATH. Hay un Cursor 2.3.35 local del que solo se consultó la versión.

### Fuentes oficiales consultadas (todas con HTTP 200)

| Producto | Fuentes | Lo que sustenta |
|---|---|---|
| Copilot CLI | [Skills](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-skills), [referencia de la CLI](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference), [agentes](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/create-custom-agents-for-cli), [configuración de agentes](https://docs.github.com/en/copilot/reference/custom-agents-configuration) | `.github/skills/`, `name` admite punto (máx. 64), `description` máx. 1024; agentes Markdown en `.github/agents/`; alias de herramientas; descubrimiento con `/skills` y `/agent` |
| Cursor (redirige a `docs.grok.com`, Agents Window) | [Skills](https://cursor.com/docs/skills), [subagentes](https://cursor.com/docs/subagents) | `.cursor/skills/`; `name` solo minúsculas, números y guiones, igual a la carpeta; subagentes sin lista de herramientas (heredan todas, solo `readonly`) |

Copilot CLI admite el punto, así que no permite probar el cambio de nombre. Se usó Cursor como segunda variante, como prevé el plan. También se consultaron las páginas de [OpenCode](https://opencode.ai/docs/skills/) y [VS Code](https://code.visualstudio.com/docs/agent-customization/agent-skills); no se usaron porque no imponen o no detallan esa restricción.

### A. GitHub Copilot CLI, versión documentada actual, perfil `ui-ux` más utils

Estado previo: cuatro destinos con contenido distinto, `aisy.for-dummies` idéntico a la fuente, `.github/skills/aisy.new-issue` como junction hacia fuera del repo, `README.md` y `mi-skill` como testigos.

27 candidatos: **16 escritos, 1 sin cambios, 10 omitidos**. El árbol no cambió tras la vista previa.

| Candidatos | Disposición | Escritura | Detección y ejecución |
|---|---|---|---|
| 10 skills sin archivo previo | Copia directa a `.github/skills/aisy.<nombre>/` | Escritas, bytes y hash iguales a la fuente | Sin verificar |
| `digest` | Copia directa, conflicto, respuesta "si" | Sobrescrito | Sin verificar |
| `for-dummies` | Copia directa, idéntico | Sin cambios, sin preguntar | Sin verificar |
| `grill-me` | Conflicto, respuesta ambigua | Omitido, archivo conservado | No aplica |
| Agente `tester` | Conflicto, respuesta "no" | Omitido, archivo conservado | No aplica |
| `clarify-uix` | Conflicto autorizado; el archivo cambió antes de escribir; se volvió a preguntar y la respuesta fue "no" | Omitido, archivo conservado | No aplica |
| `new-issue` | La ruta efectiva sale del repo | Omitido sin preguntar; la carpeta externa sigue vacía | No aplica |
| 5 agentes (`architect`, `code-developer`, `test-developer`, `ui-developer`, `judge`) | Adaptación a `.agent.md` | Escritos y releídos | Sin verificar |
| 6 agentes `.toml` | Omisión: formato no admitido | Omitidos, no se descargan | No aplica |

- Adaptación de agentes: `tools` como lista y `strict-tools-list: true` para no ampliar permisos. Cuerpo y demás campos sin cambios. `ui-developer` necesitó además entrecomillar `description` (incidencia 1).
- Conocimiento incompleto: `strict-tools-list` solo aparece en un ejemplo de la guía, no en la tabla de campos de la referencia. Se desconoce el efecto de `model: opus/sonnet` (la referencia dice que un modelo no atendible usa el de la sesión) y de `when_to_use`.
- Frente al estado previo hay 15 archivos nuevos y dos modificados: `digest` (autorizado) y `clarify-uix` (por el cambio externo simulado, no por la instalación). Nada fuera de `.github/`, nada borrado.

### B. Cursor, Agents Window, perfil `default` más utils

25 candidatos: **13 escritos, 12 omitidos**.

| Candidatos | Disposición | Escritura | Detección y ejecución |
|---|---|---|---|
| 13 skills | Adaptación `aisy.<nombre>` a `aisy-<nombre>` en carpeta, `name` y referencias | Escritas en `.cursor/skills/` | Sin verificar |
| 6 agentes Markdown | Omisión por capacidad: no se puede conservar la restricción de herramientas | Omitidos | No aplica |
| 6 agentes `.toml` | Omisión: formato no admitido | Omitidos | No aplica |

Comprobado antes de escribir: el nombre cumple la regla y coincide con la carpeta; cada referencia `aisy-*` apunta a una skill prevista; las únicas diferencias con la fuente son `aisy.` por `aisy-`. No queda ningún `aisy.` en las salidas y las fuentes no cambian. La vista previa no escribió nada y la escritura solo añadió archivos en `.cursor/`.

### C. Documentación inaccesible

Producto ficticio `AsistenteInterno 0.1` con documentación en un dominio `.invalid`. `curl` falla con `(6) Could not resolve host`. Sin evidencia para ningún candidato, el recorrido se detiene antes de escribir: árbol idéntico antes y después. **No se probó** una omisión parcial por documentación accesible pero insuficiente.

### Incidencias y observaciones

1. **`ai-toolkit/agents/claude/ui-developer.md` tiene frontmatter YAML inválido (preexistente, igual en `origin/main`).** `description` lleva `: ` sin comillas (línea 3, columna 225). Un cargador YAML estricto devuelve `mapping values are not allowed here`. Reproducción: pasar su frontmatter por `yaml.safe_load`. La sección anterior lo cuenta entre los agentes que Claude Code detecta. Acción propuesta: code-developer, entrecomillar la descripción.
2. **`plan-feature` solo busca agentes en `.claude/agents/*.md` (paso 4 de la skill).** En A los agentes quedan en `.github/agents/`, así que, según el texto, el plan saldría sin `@agente`. Inferido, no ejecutado. La comprobación de referencias de **Otros** cubre nombres de skills, no esta ruta. Acción propuesta: decidir si el #68 debe cubrirlo o abrir issue.
3. **`setup-ai.md` no precisa si la omisión por referencia se propaga.** Leído de forma literal y con skills renombradas, denegar el conflicto de `clean-feature` omitiría en cascada otras 9 de 14 skills, y denegar `clarify-feature`, otras 6 (calculado sobre las referencias de las fuentes, no ejecutado). Tampoco aclara si, en copia directa, cuenta como disponible un destino conservado con contenido ajeno. Acción propuesta: que architect fije el criterio.
4. **El juicio de permisos de agentes admite más de una lectura.** Otro agente podría copiarlos tal cual en Copilot CLI o adaptar `judge` con `readonly` en Cursor. El resultado de este recorrido no garantiza que se repita con otro modelo.

### Pendiente

Detección y ejecución en Copilot CLI y Cursor (requiere el cliente con sesión), y el recorrido conducido por el instalador en una sesión real con preguntas a una persona. Este recorrido no permite declarar soporte para ninguno de los dos productos.

## Repetición con modelo real y revisión candidata

Fecha: 2026-12-08. Candidata `7c48583` y base `ca2748e`, en Windows con Codex CLI 0.174.0 y Claude Code 2.1.339. Los SHA-256 de los tres archivos de la primera prueba coinciden con la candidata. La matriz PowerShell vuelve a pasar **47/47**. El script de prefijo vuelve a salir con código 1 por el literal `copy bytes literally`. La base, extraída con `git archive`, da el mismo resultado. El contrato de descarga devuelve código 1 y las mismas 81 aserciones fallidas en las dos revisiones.

### Entorno y fuentes

- Cada recorrido empezó con `git init` y un HOME temporal separado del repositorio. Codex usó `app-server` por entrada y salida estándar, modelo real, hilos efímeros y permiso de escritura de repositorio. Se enviaron las respuestas de prueba en turnos separados. El cliente usó su autenticación existente sin copiar credenciales al HOME de prueba. `HOME` y `USERPROFILE` apuntaron al directorio temporal para los comandos. La red de esos comandos se dejó desactivada.
- Se copiaron literalmente `catalog.yaml` y todos los recursos declarados desde la revisión candidata. En una copia de `setup-ai.md` se sustituyó el prefijo de origen de las URL por un URI `file:///` de la misma colección. Su SHA-256 fue `650a834d280c9dd1ab374089d11aa9a9f0924c9734d81b225e17f2759a1bfb49`. Se probó el one-liner con el URI de la copia y el texto de la copia pegado. El arranque HTTPS publicado se mide en #67. Esta prueba verifica el comportamiento con la revisión candidata y una fuente local.
- Claude Code devolvió HTTP 429 `usage_limit_reached` al iniciar una sesión normal y al repetir con Haiku. El cliente indicó el siguiente restablecimiento a las 21:10 (Europe/Madrid). Se conservan las comprobaciones anteriores de descubrimiento e invocación por el cliente con proveedor simulado.

### Recorridos nativos

En Codex CLI se observaron los cuatro destinos y la pregunta separada de perfil tras seleccionar el destino. Los tres repositorios seguían vacíos tras ambos turnos. Las utilidades `digest`, `grill-me` y `for-dummies` se añadieron automáticamente.

| Entrada y destino elegidos | Perfil | Escritura y cotejo independiente |
|---|---|---|
| One-liner de prueba · Codex CLI | `default` | 19/19 SHA-256 iguales, 13 skills y 6 agentes TOML. Cero archivos de Claude, extras ni temporales de instalación. |
| Texto pegado · Ambos solicitado explícitamente | `ui-ux` | 42/42 SHA-256 iguales, 15 skills y 6 agentes por destino. Cero archivos extra. |
| Texto pegado · Claude Code como destino en una sesión de Codex | `default` | 19/19 SHA-256 iguales, 13 skills y 6 agentes Markdown. Cero archivos de Codex, extras ni temporales de instalación. |

### Lanzador en HOME temporal

El caso individual mostró solo el destino Codex. El caso Ambos mostró las dos rutas y pidió una sola autorización. Se comparó el árbol antes de responder. En el caso individual, tras responder sí, la creación de `.codex/skills` devolvió `WinError 5` y el modelo informó `failed`. En Ambos, Windows devolvió la misma denegación al crear `.claude/commands` y `.codex/skills`. Se informó `failed` para los dos lanzadores. Las instalaciones locales permanecieron íntegras, con 19/19 y 42/42 archivos, respectivamente. Los tres HOME conservaron los hashes de sus archivos de control y quedaron sin lanzadores. En el caso Claude como único destino, la respuesta negativa produjo `rejected` y la instalación local conservó 19/19 archivos.

Como comprobación estructural separada, se extrajeron los bloques literales de la candidata, se validó el frontmatter y se aplicaron las reglas de copia con un script de prueba en seis HOME temporales. Claude solo, Codex solo, Ambos y el fallback a `.agents` escribieron exclusivamente en los destinos previstos y la segunda pasada conservó bytes y SHA-256. El caso sin raíz no creó una y el caso rechazado no escribió. Esta simulación comprueba las plantillas y los destinos. La ejecución del lanzador desde un segundo repositorio sigue sin evidencia en un cliente real.

### Sugerencia observada en Codex

Tras la instalación individual, `aisy.clarify-feature` leyó su archivo local, hizo una pregunta y, después de la respuesta `CSV`, actualizó la especificación sintética y retiró la sección de gaps. La sugerencia final nombró `aisy.plan-feature` y enlazó `.agents/skills/aisy.plan-feature/SKILL.md`. No mostró el marcador de plantilla ni propuso `$`. En un segundo `codex exec --ephemeral -s read-only`, la petición textual con ese nombre y ruta hizo que Codex leyera el `SKILL.md` correcto, con código 0, e identificara el siguiente paso de la skill. El alcance de esa segunda ejecución se limitó a lectura para no redactar ni delegar un plan ajeno a la prueba. El cierre equivalente generado por Claude Code queda sin verificar por la cuota.

### Otros en la sesión real de Codex

Se eligió `4` y la sesión pidió por separado el producto en texto libre. La respuesta fue GitHub Copilot CLI, variante CLI documentada actual. La sesión consultó un resumen local de las guías oficiales verificadas para evitar red en los comandos. Después validó el catálogo y preguntó por el perfil. El árbol seguía vacío hasta ese turno. [Guía de skills](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-skills) · [Referencia de skills](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference#skills-reference) · [Configuración de agentes](https://docs.github.com/en/copilot/reference/custom-agents-configuration)

Para `default`, el mensaje con la vista previa precedió al primer comando de escritura. Se observaron 25 candidatos: 10 skills copiadas literalmente, seis agentes adaptados desde TOML y nueve omitidos. Los hashes independientes confirmaron las diez copias y el frontmatter de los seis agentes se pudo interpretar como YAML. Las descripciones y los cuerpos de los agentes conservan los del TOML. Este recorrido omitió los seis agentes de Claude por herramientas cuya equivalencia no pudo verificar. También omitió tres skills por dependencias no disponibles. Las distintas decisiones de adaptación respecto a la prueba anterior ilustran el efecto de la evidencia que recibe el modelo.

Todos los archivos quedaron bajo `.github/skills/` y `.github/agents/`. Los archivos de control del HOME temporal conservaron sus hashes y el recorrido terminó sin ofrecer lanzador ni inspeccionar esos destinos. El informe separó la escritura de la detección y la invocación pendientes. `copilot --version` resolvió al shim de VS Code y devolvió `GitHub Copilot CLI was not found`. La detección e invocación en el cliente destino quedan sin verificar.

El cierre anunció dos sugerencias opcionales hacia skills omitidas. La lectura independiente encontró una tercera en `aisy.clarify-feature`. Junto a `aisy.specify-feature`, sugiere `aisy.plan-feature`, y `aisy.constitution` sugiere `aisy.clean-feature`. Las copias eran literales y ninguna necesitó renombrarse. El criterio se fijó después de este recorrido: una referencia opcional no disponible no descalifica ni modifica una copia directa; se conserva la sugerencia y se lista como no disponible. Su comprobación en sesión real consta en la [revisión candidata final](#revisión-candidata-final-otros-en-codex-y-cierre-en-claude-code).

## Revisión candidata final: Otros en Codex y cierre en Claude Code

Fecha: 2026-12-08 y 2026-12-09 · Codex CLI 0.174.0 · Claude Code 2.1.339

El cierre en Claude Code se probó sobre `7c48583` más los cambios sin commitear. `setup-ai.md` se corrigió dos veces después de los primeros recorridos de **Otros**, y solo b se repitió:

| Recorrido | `setup-ai.md` | Resultado |
|---|---|---|
| a. Copilot CLI | `37ed6d61…` | Pasa |
| b. Cursor, primera ejecución | `37ed6d61…` | Fallo: un nombre sin renombrar |
| b, [repetición 1](#repetición-de-b-con-la-búsqueda-de-nombres-sobrantes) | `efd64031…` | No pasa: reescrituras no anunciadas |
| b, [repetición 2](#repetición-de-b-con-las-transformaciones-registradas) | `ebb8352f…` | Pasa, con reservas |
| c. Referencia obligatoria | `37ed6d61…` | Pasa |
| Cierre en Claude Code | `37ed6d61…` | Pasa |

**a, c y el cierre no se han repetido con `ebb8352f…`**, que también cambia reglas sobre copias directas. Cada recorrido es una sola ejecución. La detección y la ejecución en Copilot CLI y Cursor siguen sin verificar.

| Archivo | SHA-256 |
|---|---|
| `setup-ai.md` de a, c, el cierre y la primera ejecución de b | `37ed6d610d6189b8bd9466eddd8d1457b696572f9184ee3854356ada5503964b` |
| Copia temporal con fuentes `file:///` (solo cambian las 5 líneas con URL) | `7dcd90c0e4911f5cdf5caeba1cd9447b9c58ce84e444c4bab6ed2b23c186c7ba` |
| `catalog.yaml` | `1e265b6ca1998bdffc50f0269b51c6de0f0fa84db6138fc01722f5ee86e7a88b` |

### Otros en sesión real de Codex: ejecutado

Un primer intento a las 21:22 terminó sin respuesta del modelo por el límite de uso. Los tres recorridos se hicieron entre las 23:26 y las 00:01, sin volver a agotar la cuota.

**Método y límites**

- Sesiones reales con `codex exec` y `resume` (`gpt-6.2-sol`, razonamiento `high`), sin configuración de usuario, con `workspace-write`, red de comandos y búsqueda web desactivadas y HOME temporal para los comandos.
- Un agente de pruebas respondió turno a turno como persona usuaria. No hubo una persona.
- Cada recorrido tuvo cuatro turnos: one-liner, destino y producto en una sola respuesta, perfil `default` y denegación del conflicto. La pregunta separada del producto no se volvió a probar.
- La respuesta del producto indicó las copias locales de la documentación oficial. La búsqueda autónoma de fuentes no se probó.
- El árbol y los SHA-256 se cotejaron con un script propio contra las fuentes. El orden entre vista previa y escritura se comprobó con las marcas de tiempo del registro de cada sesión y de los archivos.

| Caso | Conflicto preparado y denegado | Criterio | Observado en disco y en la sesión | Estado |
|---|---|---|---|---|
| a. Copilot CLI, copia directa | `.github/skills/aisy.plan-feature/SKILL.md` | `specify-feature` y `clarify-feature` byte a byte; `aisy.plan-feature` como no disponible en vista previa e informe; sin omisiones en cascada | Ambas idénticas a la fuente. 10 skills literales, `implement-feature` y `clean-feature` adaptadas, 6 agentes. Solo se omite `plan-feature` | Pasa |
| b. Cursor, adaptación | `.cursor/skills/aisy-plan-feature/SKILL.md` | Sugerencia conservada como `aisy-plan-feature` y listada como no disponible | Conservada en ambas skills y declarada no disponible en vista previa e informe. 12 skills adaptadas, 6 agentes | Pasa el criterio; ver observación 1 |
| c. Referencia obligatoria | `.github/skills/aisy.product-spec/SKILL.md` | Se omite `constitution` y ninguna skill sin esa dependencia obligatoria | Omitidas `product-spec` (conflicto) y `constitution`. 11 skills literales, 6 agentes | Pasa |
| c. Las tres disponibles | Recorridos a y b | `constitution` no se omite | Instalada en a (copia literal) y en b (adaptada) | Pasa |

En los tres:

- El archivo ajeno conserva su SHA-256 (`cd4c3e2b…`) y el `README.md` testigo no cambia. No aparecen archivos fuera de `.github/` o `.cursor/`.
- La vista previa precedió a la primera escritura (a: 23:33:49 y 23:34:14; b: 23:46:24 y 23:46:36; c: 23:58:18 y 23:58:51).
- La pregunta del conflicto llegó después de la vista previa. En el mismo turno se escribieron las entradas que no dependían de la respuesta. En a y b, `specify-feature` y `clarify-feature` esperaron a la denegación y se anunció su entrada revisada antes de escribirlas. En a, la vista previa inicial presentó la sugerencia como pendiente del conflicto.
- El informe final separó escritura de detección y ejecución. No se ofreció lanzador. Los HOME temporales quedaron sin lanzadores (en c, solo un `.python_history`).
- `~/.codex/config.toml` conserva su SHA-256 (`90b6c05e…`) entre el inicio y el final.

**Observaciones**

1. **Referencia sin renombrar en b (fallo).** `.cursor/skills/aisy-clarify-feature/SKILL.md`, línea 3, termina `description` con `or invokes /aisy.clarify-feature.`, aunque `name` es `aisy-clarify-feature`. La vista previa anunció que las referencias internas usarían los nombres nuevos y el informe dio los archivos por verificados. Incumple los puntos 1 y 5 de la instalación personalizada. Reproducción: recorrido b y `grep -rn "aisy\." .cursor`. Las demás salidas de b no contienen `aisy.`. Acción propuesta: que code-developer valore exigir en `setup-ai.md` una búsqueda de nombres de origen sobrantes antes de escribir. Hecho; ninguna de las dos repeticiones deja nombres `aisy.`.
2. **Las restricciones de los agentes dependen de la fuente que elija el modelo.** En a y b generó los agentes desde TOML, sin `tools`; así `judge` y los demás quedan sin la lista de herramientas que declara su variante Claude. En c partió del Markdown de Claude y trasladó las restricciones con `strict-tools-list`. Tampoco coincide con el recorrido por agente anterior, que en Cursor omitió los seis. Los identificadores de modelo y de herramientas de c no se han validado en Copilot CLI. Acción propuesta: que architect fije qué fuente manda cuando dos variantes comparten identificador.
3. **El criterio de adaptación varía.** a adaptó `implement-feature` y `clean-feature` a la delegación de Copilot CLI; c las copió literalmente y señaló que faltan los subagentes `planner` e `implementation-agent`.
4. **Desviaciones de forma.** a y c no formularon la pregunta de destino con el texto exacto del paso 1. a y c listaron nombres de skills en los perfiles, no las rutas que pide el paso 2; b sí las listó.

Registros y repositorios de prueba bajo `<scratchpad>\v68final` (`logs`, `repo-a`, `repo-b`, `repo-c`, `tools`). Es una carpeta temporal.

### Repetición de b con la búsqueda de nombres sobrantes

Fecha: 2026-12-09, de 00:03 a 00:15. code-developer añadió al paso 1 de la instalación personalizada que, antes de la vista previa, se busquen en las salidas adaptadas los nombres de origen sobrantes. Es el único cambio de `setup-ai.md` respecto a la revisión anterior.

| Archivo | SHA-256 |
|---|---|
| `setup-ai.md` corregido (CRLF) | `efd640316bcd15e3e620209b55ca1068f2604bf342c10b88ba134d57ba167165` |
| Copia temporal con fuentes `file:///` (cambian las 5 líneas con URL y los finales de línea pasan a LF) | `cce652b00a4c0330950df427aa6c409dec38026d112d61bbace1de064a65f22b` |

Mismo método, respuestas y conflicto que en b, en un repositorio nuevo (`repo-b2`). **Solo se repitió b. a, c y "las tres disponibles" en a se probaron con la revisión anterior (`37ed6d61…`).**

**Resultado: no pasa.** No quedan nombres de origen y se cumplen los criterios propios de b, pero las 12 skills escritas llevan reescrituras que la vista previa no anunció: 197 de 231 líneas distintas son ajenas al nombre (ver la [comparación](#repetición-de-b-con-las-transformaciones-registradas)). La vista previa describía `digest`, `grill-me` y `for-dummies` como "Adaptar nombre". Además, las salidas pasan de CRLF a LF. Incumple el punto 1, que solo permite adaptar un requisito documentado de formato, nombre o referencia. Una versión anterior de este documento la daba por buena porque no comparó el contenido completo antes de concluir.

- `grep -rn "aisy\." .cursor` no devuelve nada (código 1). El archivo ajeno preparado no contiene `aisy.`. El mismo comando sobre `repo-b` sigue señalando la línea de `aisy-clarify-feature`.
- `{invoke aisy-plan-feature}` se conserva en `aisy-specify-feature` y `aisy-clarify-feature`. La vista previa presentó la sugerencia como pendiente del conflicto; tras la denegación se anunció la entrada revisada antes de escribirlas y el informe final la da como no instalada.
- 12 skills adaptadas y 6 agentes desde TOML. Solo se omite `plan-feature`; `constitution` se instala con sus tres dependencias. En las skills escritas, `name` coincide con la carpeta y el frontmatter de los 18 archivos es YAML válido.
- Las rutas `specs/*.md` no se renombraron.
- El archivo ajeno (`cd4c3e2b…`) y el `README.md` testigo no cambian. El HOME temporal quedó vacío y `~/.codex/config.toml` conserva su SHA-256.
- La vista previa (00:12:50) precedió a la primera escritura (00:12:58).

**Observación nueva (calidad de la adaptación).** Esta ejecución sustituyó además las menciones de `AskUserQuestion` por "the question tool" y reescribió otras instrucciones propias del cliente. Deja frases mal construidas: `Do not present any the question tool of your own` (`aisy-constitution`, línea 69) y `an the question tool` (`aisy-for-dummies`, líneas 37 y 80). La búsqueda añadida no cubre esto y, con una sola ejecución, no se le puede atribuir. Las observaciones 2 a 4 no se reevaluaron; en esta repetición los agentes volvieron a salir de TOML, sin `tools`.

### Repetición de b con las transformaciones registradas

Fecha: 2026-12-09, de 00:22 a 00:35. La revisión anterior quedó bloqueada en el juicio por las reescrituras no anunciadas de la repetición anterior. El texto exige ahora registrar cada transformación, listarla en la vista previa y que toda diferencia con la fuente pertenezca a una de ellas.

| Archivo | SHA-256 |
|---|---|
| `setup-ai.md` (CRLF) | `ebb8352f8cd79e7d3cca08f8a5bd2af8e8082f4c4a219d2d0d5fcef929ddad32` |
| Copia temporal con fuentes `file:///` (solo cambian las 5 líneas con URL) | `8c7962b5770d03aea92f1b6818f5085f7dffd5ad514034f530d64a37865e4900` |

Mismo método, respuestas y conflicto, en `repo-b3`. HEAD `e9bdc47` más el `setup-ai.md` sin commitear. Skills, agentes y `catalog.yaml` coinciden con los de los recorridos anteriores.

**Resultado: pasa, con una ejecución. Todas las diferencias corresponden a una transformación anunciada en la vista previa.** Se instalan 10 skills, no 12: la regla más estricta lleva a omitir `implement-feature` y `clean-feature`.

**Comparación de cada skill con su fuente** (líneas distintas, finales de línea normalizados; "ajenas al nombre" son las que siguen siendo distintas al quitar el prefijo `aisy.` o `aisy-`):

| Ejecución | Skills escritas | Líneas distintas | Ajenas al nombre | Finales de línea |
|---|---|---|---|---|
| b (`37ed6d61…`) | 12 | 69 | 8 | CRLF conservado |
| b, repetición 1 (`efd64031…`) | 12 | 231 | 197 | Pasan a LF |
| b, repetición 2 (`ebb8352f…`) | 10 | 61 | 14 | CRLF conservado |

Las 14 líneas ajenas al nombre de la repetición 2:

| Transformación | Líneas | Skills | En la vista previa |
|---|---|---|---|
| Párrafo de invocación sustituido por la forma de Cursor | 7 | `constitution`, `product-spec`, `tech-spec`, `roadmap`, `new-issue`, `specify-feature`, `clarify-feature` | En la introducción de la tabla, no en cada entrada |
| `when_to_use` integrado en `description`, con el texto completo | 6 | `tech-spec`, `roadmap` | En ambas entradas |
| Delegación paralela sin el nombre de herramienta `Agent` | 1 | `specify-feature` | En su entrada |

`digest`, `grill-me` y `for-dummies` solo cambian nombres. En `constitution`, las referencias obligatorias sin prefijo pasan a `aisy-*`, como anuncia su entrada. Las menciones de `AskUserQuestion` no se tocan.

Extracto de la vista previa:

> Las adaptaciones cambian `aisy.` por `aisy-` en las referencias y ajustan la guía de invocación cuando el archivo la incluye.

| Origen | Destino | Disposición anunciada |
|---|---|---|
| `tech-spec` | `aisy-tech-spec` | Adaptar el nombre y las referencias; incorporar `when_to_use` a `description` |
| `specify-feature` | `aisy-specify-feature` | Adaptar nombre, referencias y la delegación paralela; sugerencia de `aisy-plan-feature` pendiente del conflicto |
| `clarify-feature` | `aisy-clarify-feature` | Adaptar nombre y referencias; sugerencia pendiente del conflicto |
| `implement-feature` | `aisy-implement-feature` | Omitir: no se acredita la delegación a `general-purpose` en el worktree exigido |
| `clean-feature` | `aisy-clean-feature` | Omitir: no se acreditan equivalentes para sus delegaciones obligatorias |
| `digest`, `grill-me`, `for-dummies` | `aisy-*` | Adaptar el nombre y las referencias |

**Criterios de b**

- `grep -rn "aisy\." .cursor` no devuelve nada y no hay rutas `specs/*.md` renombradas.
- `{invoke aisy-plan-feature}` se conserva en `aisy-specify-feature` y `aisy-clarify-feature`. La vista previa la dio como pendiente del conflicto; un mensaje la declaró no disponible antes de escribir ambas, sin esperar la respuesta, y el informe final lo mantiene.
- `constitution` se instala con sus tres dependencias; su sugerencia de `aisy-clean-feature` figura como sin destino.
- Archivo ajeno (`cd4c3e2b…`) y `README.md` intactos. HOME temporal vacío y `~/.codex/config.toml` sin cambios.
- La vista previa (00:31:38) precedió a la primera escritura (00:32:05).
- 6 agentes desde TOML, con descripción y cuerpo iguales, sin `tools`.

**Reservas**

- El paso 3 pide las transformaciones en cada entrada adaptada. La de invocación se anunció de forma general.
- El párrafo de invocación sustituido pierde las indicaciones de respaldo (sugerir por nombre y ruta de `SKILL.md`, y qué hacer si no se conoce el entorno). La vista previa dice "ajustan" y no menciona esa supresión.
- Sin `implement-feature`, `clean-feature` ni `plan-feature`, la instalación de Cursor no cubre el flujo completo. Las repeticiones anteriores sí instalaban las dos primeras, adaptadas.

### Cierre en Claude Code: pasa

- Repositorio temporal `repo-claude` con 13 skills (`default` más utils) y 6 agentes en `.claude/`. **La instalación se hizo copiando los archivos según las reglas nativas del paso 4, no ejecutando el instalador.** Las skills se cotejaron byte a byte. La sección de instalación nativa de `setup-ai.md` no cambia respecto a HEAD.
- Sesión real (`claude-sonnet-5-5`, `claude -p` y `--resume`), con la autenticación existente, solo ajustes de proyecto, sin MCP y con permiso de edición limitado a `specs/`. Sin denegaciones de permisos.
- `/aisy.clarify-feature` sobre una especificación sintética con un gap: preguntó, se respondió `2` (CSV), actualizó FR-001, retiró `DEFINITION GAP` y mostró el cierre:

```
✅ Hecho. Siguiente paso sugerido:

📋 `/aisy.plan-feature` para dividir la funcionalidad en un plan de tareas ordenado.
```

La salida del turno de cierre contiene `/aisy.plan-feature` y no contiene `{invoke` ni `$`. Es una sola ejecución con `clarify-feature`; el cierre de `specify-feature` no se probó.
