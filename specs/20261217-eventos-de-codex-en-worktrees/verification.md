# Verificación

## T01 · Actualización de la copia efectiva de Codex

**Resultado.** En un repositorio desechable, `$aisy-setup-ai` con el perfil `default` sustituyó la copia antigua. Una nueva sesión interactiva de Codex cargó la copia del proyecto con el protocolo de registro.

El ensayo del 17 de diciembre de 2026 usó Windows PowerShell 5.1.26100.10248, Git 2.52.0.windows.1, Codex CLI 0.178.0 autenticado y Herdr 0.9.5. Se creó un repositorio independiente con `git init` bajo `%TEMP%\aisy-t01-dd42e342\repo`. `HOME`, `USERPROFILE` y `CODEX_HOME` apuntaron al entorno desechable. Se copió el lanzador global instalado al HOME de ensayo, donde Codex lo resolvió como `home\.codex\skills\aisy-setup-ai\SKILL.md`. El SHA-256 del lanzador era `02399A47C9819A012D5AECBE401D5A3FABC07AD2D210AB2CB9811583058EB8D7`.

1. Se extrajeron los bytes del archivo histórico con `git cat-file blob 3091534aa817b5b715e4c77afee727d4abad4391:ai-toolkit/skills/implement-feature/SKILL.md` y se escribieron en `.agents/skills/aisy-implement-feature/SKILL.md`. Como referencia independiente, se descargó [el artefacto de main](https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/skills/implement-feature/SKILL.md) con `Invoke-WebRequest -UseBasicParsing -OutFile`. `git ls-remote origin refs/heads/main` devolvió `ae483a8b2ee74924b12f0088f9b2addf6bcfac5c`. `git hash-object --no-filters` sobre el archivo descargado dio el blob de esa revisión, `3d0c788da873d3a8f2aaf9596913ed7328b64032`.
2. Se invocó `$aisy-implement-feature` en el panel desechable `w6:p1` para inspeccionar la copia resuelta. El bloque nativo `<skill>` del registro de sesión `01a284e2-75e1-7043-aa0c-ea4abfc6b486` apuntó a `repo\.agents\skills\aisy-implement-feature\SKILL.md` y su contenido carecía de `.aisy/execution`.
3. En el mismo panel se invocó `$aisy-setup-ai` y se eligió `1 · default` tras mostrar los perfiles. El lanzador usó `curl.exe` y reportó 18 archivos creados, 1 actualizado y 0 fallos. El recuento independiente del repositorio dio 13 skills, incluidas las utilidades, y 6 agentes. El lanzador reportó que descartó Node.js por un error de validación del certificado TLS. Sus hashes de los bytes de origen y del destino fueron iguales.
4. Después de la sustitución se inició Codex en el panel desechable `w6:p2` con `herdr agent start t01-after --kind codex --pane w6:p2 --timeout 15000 -- -s read-only -a never`. La respuesta a `$aisy-implement-feature` citó la sección «Preparar el registro de ejecución opcional». El bloque nativo `<skill>` de la nueva sesión `01a284e5-4b55-7163-9514-440c9b7cec45` identificó la misma ruta del proyecto y adjuntó el contenido que incluye `.aisy/execution`.

`Get-FileHash -Algorithm SHA256` sobre la referencia descargada y el destino:

| Momento | Origen de main | Copia del proyecto |
|---|---|---|
| Antes | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` | `78B40B77DA6E53E1C735577C2566BF1452B7BE7A52929CD0302D14B72CA418E0` |
| Después | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` | `30F48087FEEFC3FC1DE883D345374BAD7EDA4F5EAE18D8ADC58C2B25DE95BA02` |

El ensayo se limitó al perfil `default` y a la carga de la skill con el lanzador instalado. La emisión de eventos y su atribución corresponden a las verificaciones posteriores del plan.

## T03 · Consulta local de identidad del escritor

**Resultado.** En Windows con Python 3.14.2 y Git 2.52.0.windows.1, la consulta devolvió solo `{"pane_id":"writer","terminal_id":"terminal-writer"}` para el escritor activo en el checkout principal. El mismo snapshot contenía un coordinador activo en ese checkout y otro agente activo en el worktree del plan.

El ensayo ejecutó `main()` de [verify-writer-identity.py](../../tools/verify-writer-identity.py) desde un worktree vinculado desechable bajo `%TEMP%\aisy-t03-*`. Git resolvió directorios comunes reales mediante `git rev-parse --path-format=absolute --git-common-dir`, con un HOME temporal. Un fixture de `subprocess.check_output` sustituyó solo a Herdr y comprobó una llamada exacta a `fixture-herdr api snapshot` por consulta con panel indicado, y cero llamadas si faltaba `HERDR_PANE_ID`. El caso positivo también pasó con `foreground_cwd` como ruta del panel.

El escritor ausente, el panel duplicado, el terminal vacío o ausente, el agente ausente o inactivo, el clon ajeno, el snapshot malformado y los fallos de Herdr devolvieron código 1 con stdout y stderr vacíos. Ningún repositorio de ensayo adquirió un directorio `.aisy`. La compilación de Python y `git diff --check` pasaron.

La atribución presupone que Codex invoca la consulta desde la sesión del escritor. El README deja la integración desactivada para un trabajador paralelo que comparte el terminal del coordinador o hereda su ID de panel, ya que el snapshot por sí solo atribuiría esa actividad al terminal del coordinador. Esta prueba usó snapshots de fixture. La observación de actividad real y del tablero corresponde a T07 y T08.

## T05 · Validación de la identidad en los ejemplos publicados

El ensayo ejecutó `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-execution-record.ps1` sobre una copia desechable del candidato con HOME temporal y base `207a3e3bf3b2be4babf9fc100b97a149c242a048`. El SHA-256 del verificador fue `C7C569F38EA35F668EC63C2BC3116F1E8AD7E48B8DF2751184FCB04193661EA2`. Para la ejecución con UTF-8, el lanzador de ensayo configuró `[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)` antes de invocar el verificador.

| Variante | Código de salida | Resultado |
|---|---|---|
| Candidato con ejemplos publicados, consola UTF-8 | 0 | PASS de los ejemplos, el esquema v1, la derivación D1–D8, el ciclo del worktree y la independencia del consumidor. |
| Inicio publicado con solo `pane_id` | 1 | `Invalid published fixture 0001-start.json` |
| Inicio publicado con solo `terminal_id` | 1 | `Invalid published fixture 0001-start.json` |
| Inicio publicado sin `writer` | 1 | `Published start must show the writer identity` |
| Cierre publicado con `writer` | 1 | `Invalid published fixture 0001-end.json` |
| Inicio publicado con otros valores para ambos identificadores | 0 | PASS de la comprobación completa. |
| Candidato y verificador de la línea base, consola con codificación predeterminada | 1 en ambos | `D2 missing close not reconcilable from a task commit` |

La comprobación completa incluye los inicios históricos sin `writer` y la compatibilidad con campos desconocidos. Las variantes del ejemplo usan identidades de prueba. La atribución mediante Herdr y Tasker se verifica en T07 y T08.
