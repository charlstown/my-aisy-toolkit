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
