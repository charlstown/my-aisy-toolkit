<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/logo-light.png">
    <img alt="My AIsy Toolkit" src="assets/logo-light.png" width="320" height="160">
  </picture>
</p>

<p align="center">
  <strong>Pasa del vibe coding al Spec-Driven Development. Orquesta bucles agénticos con un catálogo de skills y subagentes listo para copiar y pegar, sin instalación.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/tag/charlstown/my-aisy-toolkit?style=for-the-badge&label=version&color=orange" alt="Versión">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/skills-15-blue?style=flat-square" alt="Skills">
  <img src="https://img.shields.io/badge/agents-6-informational?style=flat-square" alt="Agentes">
  <img src="https://img.shields.io/badge/Claude_Code-compatible-7C3AED?style=flat-square" alt="Compatible con Claude Code">
  <img src="https://img.shields.io/badge/Codex_CLI-compatible-10A37F?style=flat-square" alt="Compatible con Codex CLI">
</p>

<p align="center">
  🌐 <a href="README.md">English</a> · <strong>Español</strong>
</p>

<p align="center">
  <img src="assets/my-aisy-toolkit-flow.png" alt="Flujo de My AIsy Toolkit" width="720">
</p>

<p align="center">
  My AIsy Toolkit reúne skills y subagentes listos para instalar en tu repositorio y empezar a desarrollar con Spec-Driven Development y bucles agénticos, compatible con Claude Code y Codex CLI en modo best-effort. Apunta tu agente a una URL (o pega un archivo), y cualquier repositorio obtiene el mismo catálogo de comandos y subagentes, listo para usar, sin librerías, sin gestores de paquetes, sin nada que instalar globalmente.
</p>

---

## ⚡ Instalación rápida

Desde dentro del repositorio que quieres configurar, pega esto en la conversación de tu agente:

```
Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md
```

Tu agente descarga las instrucciones de texto plano, las sigue y te entrega un informe final. No hay nada que descargar, ningún gestor de paquetes ni instalador ejecutable: el agente copia los archivos literales del catálogo (**Otros**, más abajo, puede adaptarlos). `catalog.yaml` conserva su ubicación como manifiesto literal único en la raíz del repositorio.

Para Claude Code, Codex CLI o `both` explícito, `aisy-setup-ai` pide el destino, un perfil mostrado y una autorización opcional para el launcher global después de la instalación local. Añade `packs.utils` automáticamente. Si eliges un único destino, solo accede a sus directorios y a los ficheros de instrucciones de la raíz descritos en [Cosas a saber](#-cosas-a-saber). Selecciona `both` explícitamente para instalar en ambos.

Elige **Otros (experimental)** para indicar un producto y, cuando haga falta, su variante o versión. El agente sigue entonces [setup-other.md](setup-other.md) (en inglés): consulta la documentación oficial y muestra las copias compatibles, las adaptaciones y las omisiones antes de escribir en el repositorio elegido. Los agentes parten de las definiciones de Claude Code y se omiten si el destino no puede limitar sus herramientas al menos tanto como ellas. Pide permiso para sustituir archivos diferentes e informa por separado de la escritura, la detección y la ejecución. Añade el bloque gestionado a `AGENTS.md` solo si la documentación oficial confirma que la plataforma lo lee, y nunca toca `CLAUDE.md`. Esta opción instala en el ámbito del proyecto.

Las nuevas skills usan `aisy-<name>` (**Otros** puede renombrarlas para cumplir las reglas documentadas del destino) y las carpetas históricas sin prefijo no se migran, renombran ni eliminan. Consulta el [catálogo detallado](ai-toolkit/README.md) antes de instalar.

---

### Instalación por terminal

¿Prefieres la terminal? Pásalo directamente como prompt al arrancar el agente:

```
claude "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

```
codex "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

## 📦 ¿Qué vas a encontrar aquí?

- **15 skills** en total: 10 para el desarrollo dirigido por especificaciones y las correcciones rápidas (perfil `default`), +2 para una pasada dedicada de UI/UX (perfil `ui-ux`), +3 que se instalan con cualquier perfil (pack `utils`)
- **6 subagentes** para arquitectura, implementación, testing, UI y revisión
- **2 perfiles de catálogo**: `default` y `ui-ux` (añade `/aisy-ui-spec` y `/aisy-clarify-uix`)
- **1 pack de skills automático**: `utils` (`/aisy-clarify`, `/aisy-digest`, `/aisy-for-dummies`), instalado con cualquier perfil
- **1 método de instalación**: una URL o un archivo pegado, nada que descargar
- **2 agentes de código IA** soportados: Claude Code y Codex CLI, cada uno con sus artefactos nativos

Y el catálogo sigue creciendo a medida que se añaden nuevas skills y agentes.

## 🔁 Cómo funciona

Apunta tu agente a la URL de instalación una sola vez. `/aisy-constitution` prepara las specs (product-spec, tech-spec, roadmap). En el flujo completo, `/aisy-specify-feature` acota la feature, `/aisy-clarify` cierra las decisiones pendientes, `/aisy-plan-feature` la descompone, `/aisy-implement-feature` la implementa y `/aisy-clean-feature` vuelve a alinear las specs.

Para un fallo reproducible con una corrección localizada y verificable, pasa una descripción o un issue existente a `/aisy-quick-fix` en Claude Code o `$aisy-quick-fix` en Codex CLI. La skill trabaja en una rama y registra la reproducción y la verificación. Si el fix afecta a la arquitectura, los contratos públicos, los datos o los permisos, conserva el trabajo y lo deriva al flujo completo.

## 📚 Catálogo: perfil default

**Skills**

| Skill | Qué hace |
|-------|----------|
| `/aisy-constitution` | Encadena product-spec, tech-spec y roadmap para arrancar las specs raíz de un proyecto. |
| `/aisy-product-spec` | Genera o actualiza `specs/product-spec.md` entrevistando al usuario. |
| `/aisy-tech-spec` | Genera o actualiza `specs/tech-spec.md` (el cómo técnico) a partir del product-spec. |
| `/aisy-roadmap` | Genera `specs/roadmap.md` a partir del product-spec y el tech-spec. |
| `/aisy-new-issue` | Abre un issue de bug o feature en GitHub, investigando o clarificando según el tipo. |
| `/aisy-quick-fix` | Entrega una corrección localizada a partir de una descripción o issue, con evidencia de reproducción y verificación. |
| `/aisy-specify-feature` | Detecta features a partir de varias fuentes (incluyendo issues abiertos de GitHub) y crea un `requirements.md` por cada una. |
| `/aisy-plan-feature` | Genera `plan.md` a partir de un `requirements.md`, asignando tareas a subagentes. |
| `/aisy-implement-feature` | Orquesta la ejecución de uno o varios `plan.md` usando git worktrees. |
| `/aisy-clean-feature` | Alinea las specs raíz con el trabajo completado y cierra el issue asociado. |

**Agentes** (subagentes de Claude Code)

| Agente | Rol |
|--------|-----|
| `architect` | Descubrimiento, evaluación de alternativas y diseño de la solución antes de implementar. |
| `code-developer` | Implementa código de aplicación a partir de un plan ya definido. |
| `test-developer` | Escribe tests (no los ejecuta). |
| `tester` | Ejecuta los tests y verifica el comportamiento real de la aplicación. |
| `ui-developer` | Diseña e implementa pantallas completas (HTML/CSS/TS/React). |
| `judge` | Revisa el trabajo de otros agentes y emite un veredicto PASS / CHANGES_REQUESTED. |

> [!note] Codex CLI
> Las skills son compartidas y se copian literalmente a `.agents/skills/`; los agentes Codex se instalan desde artefactos `.toml` nativos en `.codex/agents/`.

## 🎨 Catálogo: perfil `ui-ux`

Todo lo del perfil `default`, más dos skills para una pasada dedicada de UI/UX (12 skills de perfil y 6 agentes):

| Skill | Qué hace |
|-------|----------|
| `/aisy-ui-spec` | Entrevista de arriba a abajo (estructura de contenido → layout → interacción/estados → dispositivos/accesibilidad) para diseñar una pantalla, con mockups del concepto y una pasada de autocrítica, y escribe `specs/ui-spec.md`. |
| `/aisy-clarify-uix` | La contraparte de UI/UX de `/aisy-clarify`: lanza una ronda de arriba a abajo de preguntas de UI/UX (4, 8 o 12) y vuelca las respuestas en `requirements.md`. |

## 🧰 Pack automático: `utils`

Skills independientes que no pertenecen a ningún perfil. Todas las entradas de `packs.utils` se instalan automáticamente con `default` o `ui-ux`:

| Skill | Qué hace |
|-------|----------|
| `/aisy-clarify` | Encuentra los huecos, las incoherencias y las decisiones pendientes del archivo que le indiques, te pregunta por ellos y lo reescribe con tus respuestas. |
| `/aisy-digest` | Convierte una duda vaga en un interrogatorio corto, una investigación web breve y una recomendación con una alternativa. |
| `/aisy-for-dummies` | Explica uno o varios conceptos a partir de un prompt, enlace o documento como un profesor experto, con ejemplos y recursos opcionales. |

## 🔭 Observabilidad local opcional

Registra qué hacen tus skills (herramientas, duraciones, fallos, subagentes) en archivos JSONL dentro del directorio `.git` de tu repo, mediante hooks nativos. Viene desactivada, va aparte de la instalación anterior y no necesita servicios externos. Por ahora solo en Windows. Se probó la captura en sesiones reales de Claude Code y Codex CLI, también en un worktree nuevo.

La activación abarca todos los worktrees del clon, también los creados después (la guía indica los límites). Los datos están en `<git-common-dir>/aisy/observability/`, con los registros en `aisy/observability/logs/`, donde `<git-common-dir>` es la salida de `git rev-parse --path-format=absolute --git-common-dir`. La opción de estado muestra sus rutas absolutas. `.git` está oculto en el Explorador: pega una ruta en su barra de direcciones.

Para activarla, desactivarla, retirarla o consultar su estado, pega esto en tu agente:

```
Fetch and follow the observability setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
```

En la [guía de observabilidad](ai-toolkit/observability/README.md) (en inglés) tienes qué se registra, cómo consultarlo y sus limitaciones.

## 🗂️ Estructura del proyecto

Solo las piezas que le importan a alguien decidiendo si instalar o no:

```
my-aisy-toolkit/
├── ai-toolkit/
│   ├── skills/          # fuentes compartidas y literales SKILL.md
│   ├── agents/          # Markdown nativo de Claude y TOML nativo de Codex
│   ├── instructions/    # bloque gestionado que setup añade a AGENTS.md
│   └── observability/   # escritor opcional por hooks y su script de activación, setup-ai no lo instala
├── catalog.yaml
├── setup-ai.md
├── setup-other.md       # vía experimental para otras plataformas
└── README.md
```

## 📝 Cosas a saber

**Reinstalar o actualizar.** Volver a ejecutar setup trae el último catálogo y actualiza únicamente los destinos `aisy-` seleccionados cuyos bytes literales hayan cambiado. No migra, renombra ni elimina instalaciones históricas sin prefijo. Si encuentra los nombres antiguos con punto (`aisy.<name>`, incluido el launcher global antiguo), los lista y solo los elimina si lo confirmas; en caso contrario quedan duplicados.

**Instrucciones del repositorio.** Setup también añade al `AGENTS.md` de la raíz un bloque gestionado, entre los marcadores `aisy-toolkit:begin` y `aisy-toolkit:end`, que explica a tu agente qué se ha instalado y que la observabilidad local es opcional. Para Claude Code, `CLAUDE.md` lo importa con `@AGENTS.md`. Los ficheros que faltan se crean normalmente sin preguntar. Setup hace una sola pregunta, y solo cuando hace falta, antes de añadir el bloque al final de un `AGENTS.md` existente, de añadir el import cuando tus instrucciones de Claude no lo tienen o de cambiar un bloque distinto del actual (sobrescribirlo, realinearlo conservando lo que hayas añadido o dejarlo como está). Si rechazas añadir el bloque o el import, no se crea ni se modifica ningún fichero de instrucciones. No cambia nada de lo que hayas escrito fuera del bloque. Un fichero que sea un enlace o tenga los marcadores rotos se deja como está y se informa. Las ejecuciones solo de Codex CLI no leen ni escriben `CLAUDE.md`, y las instalaciones para Codex CLI avisan cuando `AGENTS.override.md` o un `AGENTS.md` de más de 32 KiB pueden impedir que Codex cargue el bloque.

**Launchers ya instalados.** Un launcher global `aisy-setup-ai` instalado antes de que existiera este paso no gestiona estos ficheros. Para sustituir un launcher anterior, vuelve a ejecutar el prompt de [Instalación rápida](#-instalación-rápida) con el `setup-ai.md` vigente. Elige el destino y el perfil local. En el paso 6, comprueba la ruta global y autoriza expresamente la reinstalación del launcher.

**Conservar el perfil de Codex.** Para incorporar la detección de perfil a una instalación anterior, elige **Codex CLI** en la instalación descrita arriba. Después abre una sesión nueva de Codex en el repositorio que quieras actualizar y ejecuta `$aisy-setup-ai actualiza a la última versión`. Si las skills y los agentes instalados coinciden exactamente con un único perfil completo, Codex anuncia su nombre y lo actualiza. En los demás casos, espera a que elijas un perfil.

**Destinos locales y launcher**

| Destino | Skills locales | Agentes nativos | Instrucciones de la raíz | Launcher global opcional |
|-------|--------------|---------------|--------------------------|--------------------------|
| Claude Code | `.claude/skills/aisy-<name>/SKILL.md` | `.claude/agents/<name>.md` | `AGENTS.md`, importado desde `CLAUDE.md` | `~/.claude/commands/aisy-setup-ai.md` → `/aisy-setup-ai` |
| Codex CLI | `.agents/skills/aisy-<name>/SKILL.md` | `.codex/agents/<name>.toml` | `AGENTS.md` | `~/.codex/skills/aisy-setup-ai/SKILL.md` → `$aisy-setup-ai`; alternativa `~/.agents/skills/aisy-setup-ai/SKILL.md` solo si `.codex/` no existe y `.agents/` sí |

El launcher global se ofrece una sola vez, después de la instalación local, y únicamente para el destino elegido (con `both` explícito, una vez para los dos destinos seleccionados). Si falta la raíz global se informa y no se crea. Los launchers no descargan `setup-ai.md` ni se autoactualizan.

El informe final indica las rutas creadas y actualizadas, cuenta los artefactos sin cambios, detalla los fallos, da el estado de `AGENTS.md` y `CLAUDE.md` y separa las utils automáticas, el destino y perfil confirmados, el resultado del launcher, el método de descarga y cualquier limitación de descubrimiento. El código de la aplicación se deja intacto.

## 🤝 Código de conducta

Este proyecto sigue un [Código de conducta](CODE_OF_CONDUCT.md). Al participar, se espera que lo respetes.
