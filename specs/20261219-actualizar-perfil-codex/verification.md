# Verificación

## T02 · Actualización y reinstalación en Codex

**Resultado del 20 de diciembre de 2026.** Ambos perfiles completos se aplicaron sin selector. Los inventarios vacío y parcial esperaron un número válido. Una sesión nueva cargó el lanzador reinstalado desde la revisión candidata. **El momento del anuncio varió en `ui-ux`**. En una actualización correcta, el primer mensaje que identificó el perfil fue el resumen final. En la repetición lo anunció antes de escribir.

### Revisión y entorno

- Candidata `d36e2c6b6eeea88212bd28a3495910519df1babd`. `git ls-remote origin refs/heads/main` devolvió `77929ceb80019e44928e7aae1f9751e17ae49cc9`. `git diff --quiet 77929ce d36e2c6 -- catalog.yaml ai-toolkit` salió con 0. El bootstrap fue el local candidato. Se descargaron el catálogo y los artefactos de `main`.
- Windows PowerShell 5.1.26100.10248, Git 2.52.0.windows.1, Python 3.14.2 y Codex CLI 0.179.0 con `gpt-6.2-sol`. Se ejecutó una vez `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1`. Salió con 0 y comunicó 59 instalaciones verificadas entre Claude y Codex, ambos perfiles y `utils`, además de la fuente y los pasos de instalación de instrucciones.
- Repositorios independientes de `git init` bajo un directorio temporal. Se usó `codex app-server --stdio` con hilos efímeros y respuestas programadas por el canal conversacional. El cliente conservó su autenticación habitual. Las herramientas de las sesiones recibieron `HOME`, `USERPROFILE` y `CODEX_HOME` de ensayo. Se deshabilitó la skill personal solo en esos procesos y se registró la raíz de skills de ensayo con `skills/extraRoots/set`. No se copiaron ni enlazaron credenciales.

### Adopción del lanzador

1. Se extrajo con `git cat-file blob` el contenido literal de la plantilla de Codex de `77929ce:setup-ai.md` y se instaló como punto de partida en `~/.codex/skills/aisy-setup-ai/SKILL.md` del HOME de ensayo. En un repositorio de instalación separado se ejecutó el `setup-ai.md` de `d36e2c6` sin descargar otro bootstrap.
2. El operador de prueba respondió `2` para Codex CLI y `1` para `default`. Al llegar al paso 6, comprobó la ruta de ensayo y que el archivo anterior conservaba sus bytes y fecha de modificación. Entonces autorizó expresamente la reinstalación. Los 20 destinos del proyecto coincidieron con sus fuentes y el lanzador pasó de 10 052 a 11 002 bytes, idénticos a la plantilla candidata sin las vallas Markdown.
3. En cada actualización, `skills/list` con recarga forzada mostró la ruta de ensayo como única copia habilitada de `aisy-setup-ai` en ámbito `user`. El bloque nativo `<skill>` de `rawResponseItem/completed` incluyó esa ruta y el texto literal candidato. El lanzador mantuvo bytes y fecha de modificación durante las actualizaciones.

### Pruebas de actualización

Se envió `$aisy-setup-ai actualiza a la última versión` en una sesión nueva por repositorio. Se cotejaron las rutas y SHA-256 de todos los archivos de trabajo, excluyendo `.git`, contra los blobs de `git cat-file --batch`. Los recuentos finales incluyen tres utilidades, seis agentes y `AGENTS.md`.

| Inventario inicial | Decisión observada | Resultado cotejado |
|---|---|---|
| 10 skills base y 6 agentes, `implement-feature` de `3091534`, utilidad `digest` y `.agents/skills/terceros/extra.txt` | Anunció `default` antes de escribir y continuó sin preguntar. | 20/20 destinos. Actualizó `aisy-implement-feature`, creó dos utilidades y `AGENTS.md`. El archivo externo conservó su contenido. |
| 12 skills y 6 agentes, `ui-spec` de `f1f3e2e` | Aplicó `ui-ux` sin preguntar. En una ejecución solo lo nombró al final. En otra anunció «El inventario coincide exactamente con el perfil `ui-ux`» mientras seguían presentes los 18 archivos originales y la versión antigua. | 22/22 destinos en ambas ejecuciones. Actualizó `aisy-ui-spec`, creó tres utilidades y `AGENTS.md`. |
| Vacío | Mostró los dos perfiles con sus rutas. Rechazó `9`, volvió a preguntar y esperó `1`. | 0 archivos antes de cada respuesta. Después creó 20/20 destinos de `default`. |
| 10 skills base, 6 agentes y solo `aisy-ui-spec` de las dos exclusivas | Mostró los dos perfiles con sus rutas. Rechazó `9`, volvió a preguntar y esperó `2`. | Las 17 rutas, hashes y fechas de modificación seguían iguales antes de cada respuesta. Después completó 22/22 destinos de `ui-ux`, incluida `aisy-clarify-uix`. |

| Archivo | SHA-256 anterior | SHA-256 final |
|---|---|---|
| Lanzador de Codex | `1101fe775db40e37093ae181ed38d294243590fbefa48aaf3f2798d99d551fa3` | `8e4892612eb6c7e1bfbc7f2f99d9d48ab119a721b052f644269738c204805d95` |
| `aisy-implement-feature/SKILL.md` | `78b40b77da6e53e1c735577c2566bf1452b7be7a52929cd0302d14b72ca418e0` | `953affc67013cbb71098b0202ed610915a01fc301c9ee4edbedda4c95f886471` |
| `aisy-ui-spec/SKILL.md` | `d2e801d4e37df6a514af3fcad6ebcfdc2cf16a48f13b006dd138878e86ac7a48` | `00fa90adea63f62ae3b7720672a8d8e0c0025472914269a15fe6d69ec472ccd7` |

### Límites del ensayo

- Las preguntas de los controles solicitaron únicamente el número. No incluyeron la invitación a responder con palabras propias. Se probaron respuestas numéricas válidas e inválidas.
- En Windows, `workspace-write` permitió el bootstrap y el caso vacío. En repositorios con `.agents` existente, los dos perfiles se anunciaron antes de escribir y el parcial esperó la selección, pero el entorno denegó los cambios de skills. Se reprodujo el error «Acceso denegado» con `command/exec` y `Set-Content` en otra carpeta `.agents/skills` de prueba. Los resultados completos de esos tres casos corresponden a repositorios nuevos con `danger-full-access`.
- El canal asíncrono de preguntas no respondió en la primera prueba del bootstrap. Se utilizó el diálogo previsto. Tras una reinstalación correcta, el controlador de prueba volvió a comprobar por error la condición previa al leer el resumen. Se verificaron los bytes por separado y se repitió la adopción en otro HOME desechable, con la comprobación limitada al momento anterior a la autorización. Esa segunda instalación también sirvió para repetir la actualización de `ui-ux`.

### Ronda 1 · Hallazgo 1 · Anuncio previo a la escritura (T01 y T02)

El 20 de diciembre de 2026 se repitieron los escenarios 1 y 2 con la plantilla que exige un mensaje visible al detectar el perfil. **En ambos casos Codex nombró el perfil antes de aplicar cambios y continuó sin mostrar el selector** (FR-002 y SC-001).

Se usó la revisión `b5b0d3557eb5306557a4f6826c4b286a6ac9e070` y la copia de trabajo de `setup-ai.md` (blob `8372bae6473e98a8f1a0166424ced4cc13daa155`). El controlador de T02 extrajo la plantilla de Codex con finales LF, de 11 151 bytes y SHA-256 `6f2a4c53a4a70e4e39fa3aab8813c476a7248d594967acfad301e28888b8498b`. La colocó directamente en un directorio personal de ensayo nuevo por caso. Esta repetición no incluyó el paso 6.

Se ejecutó `python -X utf8 -u controlador_t02.py HEAD <caso> --sandbox danger-full-access` en los casos `base` y `ampliado`. Cada sesión efímera de Codex CLI 0.179.0 con `gpt-6.3-astra` recibió la misma solicitud de actualización en un repositorio desechable. En cada evento `message commentary`, el controlador comparó las rutas, los SHA-256 y las fechas de modificación con el inventario inicial.

| Caso | Mensaje visible y estado al anunciar | Comprobación posterior |
|---|---|---|
| `base` | A los 37 s, «Detecté el perfil **default**». Los 18 archivos seguían intactos (`unchanged True`), entre ellos la versión antigua de `aisy-implement-feature`, la utilidad `digest` y el archivo externo. | El primer comando que modificó archivos empezó a los 52 s. Se actualizó `aisy-implement-feature`. Coincidieron 21/21 archivos, los 20 destinos y el archivo externo intacto. |
| `ampliado` | A los 27 s, «Detecté el perfil **ui-ux**». Los 18 archivos seguían intactos (`unchanged True`), incluida la versión antigua de `aisy-ui-spec`. | El primer comando que modificó archivos empezó a los 43 s. Se actualizó `aisy-ui-spec`. Coincidieron los 22/22 destinos. |

Ambas ejecuciones salieron con código 0 y sin respuestas del operador (`replies 0`). El bloque nativo de la skill coincidió en ruta y contenido con la plantilla de ensayo (`native skill evidence True`). El lanzador conservó sus bytes y fecha de modificación (`candidate equality True`, `global launcher untouched True`).

## T03 · Alineación de las especificaciones

El 20 de diciembre de 2026 se contrastó la plantilla de Codex de [setup-ai.md](../../setup-ai.md) con T02. `git diff --quiet d36e2c6..306736a -- setup-ai.md README.md README-ES.md catalog.yaml` salió con 0.

- **Detección (FR-001 y FR-002).** [Producto](../product-spec.md), en «Re-installation / update», y [técnica](../tech-spec.md), en «Global launcher — user-level command», describen la coincidencia exacta tras validar el catálogo. En T02 se conservaron `default` y `ui-ux` sin selector, incluso con una skill antigua. La utilidad y el archivo ajeno no alteraron la elección. «Known Limitations» recoge que una sesión nombró `ui-ux` solo al final.
- **Selector (FR-003).** «Operating contract» distingue la instalación inicial de la invocación del lanzador. «Testing Strategy» recoge los controles de T02. Con un inventario vacío y con el perfil base más `aisy-ui-spec`, Codex rechazó `9` y esperó una elección válida sin escribir.
- **Reinstalación (FR-004).** Las dos secciones «Global launcher» recogen la autorización del paso 6 y el inicio de una sesión nueva. T02 verificó la carga de la plantilla reinstalada con la raíz de ensayo registrada. Las dos guías ya explican el procedimiento en «Good to know» y «Cosas a saber», la ubicación prevista para las notas de actualización en [ui-spec.md](../ui-spec.md). Los [requisitos](requirements.md) ya describen los tres escenarios.
- **[F3.10](../roadmap.md) · [#110](https://github.com/charlstown/my-aisy-toolkit/issues/110).** La rama base carecía de la fila. Se incorporó solo la fila verificada en el roadmap local de origen, vinculada por los requisitos y el plan. Queda en `✅ Done 2026-12-20` porque T02 confirmó la conservación de ambos perfiles, la espera ante inventarios insuficientes y la adopción desde el lanzador anterior. La variación en el momento del anuncio no cambió el perfil aplicado.
