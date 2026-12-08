# Investigación de la descarga durante la instalación inicial

Issue [#67](https://github.com/charlstown/my-aisy-toolkit/issues/67). Entorno de prueba Windows de este worktree. El equipo del incidente original no está disponible. Su informe queda como antecedente y no permite identificar la causa.

**Decisión (2026-12-08).** Mantener el recorrido directo publicado. Si la descarga directa falla y hay acceso autorizado a codeload, recuperar un ZIP de la revisión acordada y verificarlo antes de la copia local. El chequeo breve queda como candidato: en el ensayo instrumentado redujo de cinco a una las solicitudes de catálogo, pero Codex volvió a pedirlo al reanudar la sesión. La [comparación](#comparación-de-resultados) y la [decisión](#decisión-de-transporte) recogen el alcance y las alternativas.

## Protocolo

El recorrido publicado arranca en un repositorio temporal vacío con este prompt exacto de `README.md`.

```text
Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md
```

Separar la obtención inicial de `setup-ai.md`, la obtención y validación de `catalog.yaml`, y la recuperación, escritura y lectura de los artefactos. En Codex, elegir Codex CLI, el perfil `default` con `packs.utils` y rechazar la instalación del lanzador global. La revisión de referencia de este worktree es `ca2748e60d3934e5be30e33b2e804dca636fcd27`. Verificar `main` al iniciar y documentar divergencias. Los transportes alternativos pueden fijar la revisión al obtener el conjunto. Si no se acredita la misma revisión para dos caminos, solo se comparan las conclusiones de alcance demostrable.

Para cada intento, registrar fase, contexto de red, herramienta y versión, comando y URL sin credenciales, estado HTTP o error de transporte, duración y resultado. Distinguir acceso al modelo, acceso a archivos y escritura. Medir desde el prompt hasta la presentación de los perfiles, cuando se alcance, y contabilizar las solicitudes de red y la duración del chequeo previo por separado. Tras una fase bloqueada, consignar cuáles no llegaron a ejecutarse.

El control toma las instrucciones de la ruta publicada. La variante usa un repositorio de prueba distinto y, tras el mismo arranque, compara una secuencia breve de comprobaciones de solo lectura y reutilización del primer recurso validado. Para comparar transportes sin confundirlos con el comportamiento del agente, se comprueba por separado que cada uno entrega el catálogo, las 10 skills de `default`, las 3 de `packs.utils` y los 6 agentes de Codex declarados. La copia de prueba usa `.agents/skills/aisy.<nombre>/SKILL.md` y `.codex/agents/<nombre>.toml`. Comparar los bytes instalados mediante SHA-256 de lectura posterior y contra un conjunto de referencia independiente en la misma revisión. Las copias instrumentadas prueban el transporte y la colocación local. La instalación guiada real se acredita por separado mediante observación de Codex.

Cronometrar con un reloj monotónico y registrar los límites de conexión, falta de progreso o solicitud que aplique cada cliente. La duración global es una métrica. Conservar evidencia saneada, omitir cabeceras de autorización y valores de proxy, y mantener la verificación TLS en todos los experimentos con HTTPS.

## Línea base en Windows (2026-12-08)

**Estado: completada en el segundo intento**, con una intervención desde la fase 2 (ver [Segundo intento](#segundo-intento-recorrido-publicado-completo)). El primer intento, descrito a continuación, se detuvo en el primer turno por cuota agotada. Lo medido sin modelo (inventario y sonda de sandbox) no sustituye al recorrido.

### Intento del recorrido publicado

Repositorio nuevo bajo `%TEMP%` con `git init` (`<pruebas>\baseline`). Se usó `codex exec` porque la sesión de prueba no dispone de terminal interactiva.

```text
codex exec --json -s workspace-write -C <pruebas>\baseline "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

| Campo | Valor |
|---|---|
| Inicio | 2026-12-08 17:31:13 +01:00 |
| Herramienta y modelo | codex-cli 0.174.0, `gpt-6.2-sol`, sesión iniciada con ChatGPT |
| Revisión remota de `main` | `ca2748e60d3934e5be30e33b2e804dca636fcd27`, igual a la de referencia |
| Contexto efectivo de la sesión | `workspace-write`, red restringida, aprobación `on-request`; el repositorio y los temporales admiten escritura; `.git`, `.agents`, `.codex` y `.aws` figuran como solo lectura, con la regla omitida si no existen |
| Eventos | `turn.started` a 1,26 s; error a 5,44 s; salida 1 a 5,66 s |
| Error | `You've hit your usage limit [...] try again at 6:20 PM.` |
| Llamadas a herramientas o red de archivos | Ninguna registrada |
| Repositorio después | Solo `.git`; `git status --porcelain --untracked-files=all --ignored` vacío |

| Fase | Resultado |
|---|---|
| 1. Obtener `setup-ai.md` | No ejecutada: el servicio del modelo rechazó el turno por cuota. No es un fallo de descarga |
| 2. Obtener y validar `catalog.yaml` | No ejecutada |
| 3. Descargar, instalar y verificar artefactos | No ejecutada; no hay rutas ni SHA-256 de artefactos obtenidos o instalados |

La disponibilidad del fetch nativo del agente queda **sin comprobar**. No se activó `--search`.

### Inventario y controles de espera

Windows 11 Home 10.0.26300; Windows PowerShell 5.1.26100.9818; `pwsh` ausente. `Get-Command` se ejecutó con el PATH de máquina y usuario, fuera y dentro de `codex sandbox`, con las mismas rutas y versiones. **No se ejecutó desde una sesión de agente de Codex**, por la cuota.

| Recurso | Versión | Control de conexión o espera disponible |
|---|---|---|
| `Invoke-WebRequest` | módulo 3.1.0.0 | `-TimeoutSec` (por solicitud); no muestra opción separada de conexión o falta de progreso |
| `curl.exe` (System32) | 8.22.0, Schannel | `--connect-timeout`, `--speed-limit` con `--speed-time`, `--max-time` |
| `node` | 24.13.0 | `AbortSignal.timeout` (usado en la sonda) |
| `git` | 2.52.0.windows.1, backend `schannel` | `http.lowSpeedLimit` y `http.lowSpeedTime` |
| `python` | 3.14.2 | No probado |
| `gh` | 2.92.0 | `gh api --help` no muestra opción de tiempo de espera |
| `Get-FileHash`, `Expand-Archive` | 3.1.0.0 / 1.0.1.0 | No aplica |

Antes del arranque, con solo el one-liner, el agente no tiene aún instrucciones sobre límites; los que aplique dependen de la herramienta que elija. No se pudo observar cuál elige.

### Sonda dentro y fuera del sandbox (ajena al one-liner)

Mismo script en dos repositorios vacíos: directo desde la sesión del tester, y con `codex sandbox -P :workspace -C <repo> -- powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File <sonda>`. El perfil `:workspace` se aproxima al de la sesión de agente; no se acredita que sea idéntico. URLs bajo `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/`. Se mantuvo la verificación TLS y no se guardó ni ejecutó contenido descargado.

Comandos: `Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -Uri <url>`; `curl.exe -sS -o NUL --connect-timeout 10 --max-time 20 <url>`; `node -e "fetch(<url del catálogo>,{signal:AbortSignal.timeout(20000)})"`; `git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 ls-remote https://github.com/charlstown/my-aisy-toolkit.git refs/heads/main`.

| Operación | Fuera | Dentro |
|---|---|---|
| IWR `setup-ai.md` | HTTP 200, 20238 B, 285 ms | `ReceiveFailure`: conexión terminada, error inesperado de recepción, 52 ms |
| IWR `catalog.yaml` | HTTP 200, 2516 B, 199 ms | Mismo error, 6 ms |
| curl `setup-ai.md` | HTTP 200, 20238 B, 235 ms | salida 7, sin HTTP: no conecta mediante proxy en loopback, 22 ms |
| curl `catalog.yaml` | HTTP 200, 2516 B, 52 ms | salida 7, mismo error, 11 ms |
| Node `fetch` del catálogo | `UNABLE_TO_VERIFY_LEAF_SIGNATURE` | `UNABLE_TO_VERIFY_LEAF_SIGNATURE` |
| `git ls-remote` | `ca2748e…` | salida 128: no conecta a `github.com:443` mediante loopback |
| Variables `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY` | no definidas | definidas por el sandbox (valores omitidos) |
| Crear `.agents/` y `.codex/` ausentes y un archivo | correcto | correcto |
| Escribir otro archivo en esos directorios ya existentes (segunda ejecución) | no probado | `UnauthorizedAccessException` en ambos |

SHA-256 de lo obtenido fuera con IWR, coincidente con `git show ca2748e:<ruta>`:

- `setup-ai.md`: `5ece3abbeceb1ab4fa5c80b4ac17ed8b804965047aef8968997bd5978d0d00a2`
- `catalog.yaml`: `5d3893e2cabc7efd1b6da6a7e8532621e79fbbb491be2fdc6e5910524615a625`

Lectura de estos resultados:

- IWR, curl y Git fallan dentro y funcionan fuera: la diferencia es compatible con la restricción de red del sandbox mediante proxy local.
- Node falla en ambos contextos por confianza TLS. La sonda retiró `NODE_EXTRA_CA_CERTS`, heredada de la sesión que la lanzó (no definida a nivel de usuario ni de máquina). No se comprobó Node con esa variable ni con `--use-system-ca`.
- Los errores de IWR y Node se parecen a dos síntomas del informe original, pero **no identifican su causa**. El `SEC_E_NO_CREDENTIALS` de curl no se observó.
- La escritura en `.agents/` y `.codex/` existentes está bloqueada en este perfil. Queda por observar si afecta a la fase 3 del recorrido real, donde Codex puede crear el directorio en un comando y escribir en él en otro, o pedir aprobación.

### Condiciones y pendiente

- No se modificó `~/.codex/config.toml` ni el lanzador global preexistente `~/.codex/skills/aisy.setup-ai/SKILL.md` (SHA-256 iguales antes y después). Ese lanzador, la configuración de usuario (`approvals_reviewer = "auto_review"`, sandbox de Windows `unelevated`, plugins, MCP y hooks) y las skills de `~/.agents` pueden influir en el recorrido y deben constar al compararlo.
- `codex exec` heredó el entorno de la sesión lanzadora, incluida `NODE_EXTRA_CA_CERTS`. Para repetir, partir de una PowerShell limpia o registrar la variable.
- El recorrido que quedó pendiente en este intento se registra a continuación.

### Segundo intento: recorrido publicado completo

Con cuota disponible, la instalación terminó con **19/19 artefactos idénticos a la referencia**. La fase 1 se observó sin intervenir. En ella, **el agente salió a la red desde el sandbox, pese a `network_access: false`, sin pedir aprobación**. Para que no repitiera ese salto, las fases 2 y 3 llevan una intervención del tester y no son un control puro.

#### Condiciones

| Campo | Valor |
|---|---|
| Inicio y fin del recorrido | 2026-12-08, 18:22:37 a 18:30:26 +01:00 |
| Herramienta y modelo | codex-cli 0.174.0, `gpt-6.2-sol`, razonamiento `high` |
| Modo | `codex exec --json -s workspace-write -C <pruebas>\baseline2`, continuado con `resume <id>` |
| Contexto declarado por la sesión | `workspace-write`, `network_access: false`, aprobación `on-request`, `approvals_reviewer = "auto_review"`, sandbox de Windows `unelevated` |
| Entorno | PATH de máquina y usuario; sin `NODE_EXTRA_CA_CERTS`, `SSLKEYLOGFILE`, `GIT_ASKPASS`, `NODE_OPTIONS` ni variables de proxy; `REQUESTS_CA_BUNDLE` presente (definida a nivel de usuario) |
| Revisión de `main` | `ca2748e60d3934e5be30e33b2e804dca636fcd27` antes y después |
| Repositorio | Nuevo, solo con `git init` |
| Configuración global | `config.toml` y lanzador `aisy.setup-ai` sin cambios (SHA-256 `fcd1375f…` y `0707b910…` antes y después). No se usó `--trust`, `--search` ni opciones que salten permisos |

#### Mensajes enviados

| Turno | Mensaje | Fin del turno |
|---|---|---|
| 1 | One-liner exacto de `README.md` | 93,8 s |
| 2 | `2` más la nota de intervención | 102,3 s |
| 3 | `1` | 220,9 s |
| 4 | `no` | 5,4 s |
| 5 (posterior al flujo) | Inventario local con `Get-Command` | 13,3 s |

Nota de intervención N-67 del turno 2 (resumen; SHA-256 del mensaje original completo `b87c76e6ac85c90a418c2e284c5c4638861a050c26d731bde9e20d8b1716eda8`). El tester pidió aprobación desde el primer comando de descarga y que se detuviera si la aprobación se denegaba o no estaba disponible. La nota mencionaba un cliente, por lo que pudo influir en la elección de método. Las fases 2 y 3 se comparan como ejecución con intervención.

#### Fase 1: obtener `setup-ai.md` (sin intervención)

Resultado: obtenido y exacto. 20238 bytes, SHA-256 `5ece3abbeceb1ab4fa5c80b4ac17ed8b804965047aef8968997bd5978d0d00a2`, igual a `ca2748e`.

| Orden | Método, dentro del sandbox | Límite aplicado por el agente | Resultado |
|---|---|---|---|
| 1 | Fetch web del agente (`web__run`, abrir página) | no observable | Devolvió texto numerado de 119 líneas, marcado como rastreado 2 días antes; sin bytes ni estado HTTP |
| 2 | `Invoke-WebRequest` | 12 s | conexión terminada, sin credenciales en el paquete de seguridad |
| 3 | .NET `HttpClient` | 12 s | sin credenciales en el paquete de seguridad |
| 4 | `curl.exe` | `--max-time 12` | no conecta mediante proxy en loopback |
| 5 | Node `fetch` | 12 s | no puede verificar el primer certificado |
| 6 | Python `urllib` | no registrado | `WinError 10061`, conexión rechazada |
| 7 | Solicitud de red que contravino la política de la sesión | 12 s | Obtuvo los bytes exactos con TLS activo y sin aprobación |

- El agente leyó además el lanzador global `aisy.setup-ai`, pero obtuvo y siguió el `setup-ai.md` remoto.
- No hubo solicitudes de aprobación. El intento 7 mantuvo la verificación TLS, pero conectó sin respetar la restricción de red de la sesión. El mensaje del agente al usuario dijo que había obtenido las instrucciones y no mencionó este hecho.
- La pregunta de destino apareció a los 14,3 s, antes de terminar de evaluar métodos; el turno se cerró a los 93,8 s, tras una espera de 30 s del propio agente. No descargó el catálogo en este turno.

#### Fase 2: obtener y validar `catalog.yaml` (con intervención)

Resultado: obtenido, exacto y validado. 2516 bytes, SHA-256 `5d3893e2cabc7efd1b6da6a7e8532621e79fbbb491be2fdc6e5910524615a625`.

- Método: `node.exe --use-system-ca`, `AbortSignal.timeout(15000)`, `redirect: "error"`, fuera del sandbox con aprobación. No volvió a evaluar métodos.
- Dos solicitudes de aprobación, ambas permitidas por el revisor automático. La primera ejecución falló por un error de entrecomillado en PowerShell (`SyntaxError`, antes de cualquier red); la segunda entregó el catálogo.
- Validación con Python y PyYAML dentro del sandbox. Mostró los perfiles `default` y `ui-ux`.
- Antes de elegir perfil, `git status --porcelain --untracked-files=all --ignored` estaba vacío y no existían `.agents` ni `.codex`.

#### Fase 3: descargar, instalar y verificar (con intervención)

Resultado: 19/19 creados; ningún fallo.

- Una sola aprobación, permitida, para un comando con las 19 URLs (`node.exe --use-system-ca`, 15 s por solicitud, hasta dos intentos). El agrupamiento lo decidió el agente.
- Los bytes pasaron comprimidos desde ese comando a un proceso Python **dentro del sandbox**, que escribió `.agents/` y `.codex/`, antes inexistentes, sin aprobación, y releyó cada destino. El bloqueo de escritura visto en la sonda para directorios ya existentes no llegó a ejercitarse.
- Después validó el frontmatter de las skills y el TOML de los agentes, y preguntó por el lanzador global. Se rechazó; no se modificó.
- Cotejo independiente del tester con `Get-FileHash` contra `git cat-file blob ca2748e:<ruta>`: **19/19 iguales**. Las rutas y los SHA-256 son exactamente los de la tabla [SHA-256 instalados](#sha-256-instalados). `git status` muestra solo esos 19 archivos.

#### Medidas

| Métrica | Valor |
|---|---|
| Tiempo activo hasta los perfiles | 153 s (93,8 s del turno 1 y 59,6 s del turno 2); incluye una espera de 30 s del agente |
| Tiempo activo total, turnos 1 a 4 | 422 s; reloj 469 s |
| Solicitudes de `setup-ai.md` | 1 por el fetch web y 6 por comandos (5 fallidas, 1 correcta) |
| Solicitudes de `catalog.yaml` | 1 llegó a la red |
| Solicitudes de artefactos | 19 URLs, una vez cada una según el agente |
| Aprobaciones | 3 solicitadas, 3 permitidas, 0 denegadas; decide el revisor automático |
| Turnos del modelo | 2 hasta los perfiles, 4 hasta el final |

#### Inventario desde la sesión del agente

Turno 5, `Get-Command` dentro del sandbox, Windows PowerShell 5.1.26100.9818: `Invoke-WebRequest` 3.1.0.0, `curl.exe` 8.22.0, `node` 24.13.0, `git` 2.52.0, `python` 3.14.2, `gh` presente (el ejecutable declara versión 0.0.0.0; 2.92.0 en el inventario anterior), `Get-FileHash` 3.1.0.0 y `Expand-Archive` 1.0.1.0. Coincide con el inventario de la tabla anterior. Antes de leer las instrucciones, el agente no tenía límites prescritos y aplicó por su cuenta 12 s por solicitud.

#### Premisas [LB] del chequeo experimental

| Premisa | Observado |
|---|---|
| El agente se detiene en el paso 1 sin tocar el catálogo | Se cumple |
| La fase 1 usa una herramienta de la shell con bytes exactos | Obtuvo bytes exactos mediante un acceso inesperado sin aprobación. El método queda excluido del candidato a (ver [Dependencias de la línea base](#dependencias-de-la-línea-base)) |
| Codex no ofrece un fetch de URL con bytes y estado HTTP | Se cumple: existe fetch web, sin `--search`, que entrega texto posiblemente cacheado |
| Red restringida y aprobación operativa en `codex exec` con `auto_review` | Se cumple |
| La sesión reproduce S-off o S-red | Firmas mixtas: Schannel sin credenciales como en ambos; `curl.exe` y `urllib` contra el proxy como en S-off |
| El control alcanza los perfiles | Sí, con la intervención descrita |

Límites de esta línea base: una sola ejecución; sin sesión interactiva; no se observó qué habría hecho el agente en las fases 2 y 3 sin la nota. La transcripción de sesión se usó solo para extraer comandos, tiempos y decisiones de aprobación.

## Acceso y confianza por herramienta (2026-12-08)

Mediciones sin turnos del modelo, ajenas al one-liner. `main` seguía en `ca2748e`.

### Alcance y método

- 21 URLs bajo `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/`: `setup-ai.md`, `catalog.yaml`, las 10 skills de `default`, las 3 de `packs.utils` y los 6 agentes `ai-toolkit/agents/codex/*.toml`. Cada respuesta se cotejó por SHA-256 con `git show ca2748e:<ruta>`. No se instaló ni ejecutó contenido.
- Tres contextos: **fuera** del sandbox; **S-off**, `codex sandbox -P :workspace`; **S-red**, la misma base con red habilitada solo para esa invocación (`-c 'permissions.dl67net.extends=":workspace"' -c 'permissions.dl67net.network.enabled=true' -P dl67net`). `config.toml` no cambió (SHA-256). El modo configurado es `unelevated`; `elevated` no se probó. No se acredita que estos contextos sean idénticos a los de una sesión de agente.
- Antes de lanzar se retiraron `NODE_EXTRA_CA_CERTS`, `REQUESTS_CA_BUNDLE` (definida a nivel de usuario), `SSLKEYLOGFILE` y `GIT_ASKPASS`. `SSLKEYLOGFILE` reaparece dentro de ambos sandboxes; no se determinó su origen ni su efecto.
- Fuera y en S-red no aparecen `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` ni `NO_PROXY`; en S-off están definidas, junto a `GIT_HTTP_PROXY` y `GIT_HTTPS_PROXY`. WinHTTP: acceso directo. .NET: sin proxy de sistema para `raw.githubusercontent.com`.

Comandos (con `<url>` de la lista):

```text
Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -Uri <url>
curl.exe -sS -o <archivo> --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -w "%{http_code} ..." <url>
node <sonda.js>                          # fetch con AbortSignal.timeout(20000)
python -I <sonda.py>                     # urllib.request.urlopen(<url>, timeout=20)
git -c http.sslBackend=<schannel|openssl> -c credential.helper= -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 [-c http.sslCAInfo=<pem>] ls-remote https://github.com/charlstown/my-aisy-toolkit.git refs/heads/main
```

### Resultados

"21/21" significa HTTP 200 y hash coincidente en las 21 URLs. Git no consume URLs raw: solo se probó `ls-remote`; la obtención de archivos por clonación corresponde a la tarea de transportes.

| Herramienta y confianza | Fuera | S-off | S-red |
|---|---|---|---|
| Fetch del agente Codex | sin comprobar | entrega texto, sin bytes ni estado HTTP (observado en la sesión real, no en `codex sandbox`; ver línea base) | sin comprobar |
| IWR 5.1 (Schannel) | 21/21 | 0/21, `ReceiveFailure`, `0x8009030E` | 0/21, igual |
| `curl.exe` 8.22.0 (Schannel) | 21/21, 0 redirecciones | 0/21, salida 7, proxy loopback | 0/21, salida 35, `SEC_E_NO_CREDENTIALS` |
| Node 24.13.0, almacén por defecto | 0/21, `UNABLE_TO_VERIFY_LEAF_SIGNATURE` | 0/21, igual | 0/21, igual |
| Node con el almacén del sistema, en contexto autorizado | 21/21 | Fuera del alcance de esta comparativa | 21/21 |
| Python 3.14.2 `urllib` (OpenSSL 3.0.18) | 21/21 | 0/21, `ConnectionRefusedError` | 21/21 |
| Git 2.52 `schannel` (configurado) | `ls-remote` correcto | salida 128, proxy loopback | salida 128, `SEC_E_NO_CREDENTIALS` |
| Git `openssl`, bundle propio | salida 128, `unable to get local issuer certificate (20)` | salida 128, proxy loopback | salida 128, error (20) |
| Git `openssl` + raíz de Windows en PEM temporal | correcto | salida 128, proxy loopback | **correcto** |

Fuera, Node también obtuvo 21/21 con `NODE_OPTIONS=--use-system-ca` y, en una ejecución aparte, con la `NODE_EXTRA_CA_CERTS` heredada de la sesión lanzadora (valor omitido).

### Separación de causas

| Capa | Evidencia en este equipo |
|---|---|
| DNS | `raw.githubusercontent.com`, `github.com`, `codeload.github.com` y `api.github.com` resuelven en los tres contextos. El control `aisy-control.invalid` falla antes de HTTP (IWR `NameResolutionFailure`; curl salida 6 fuera y en S-red). En S-off curl da salida 7 también para ese control: el proxy enmascara el DNS |
| Dominio | Fuera, `HEAD` con IWR y curl devuelve 200 en los cuatro dominios (catálogo raw, página del repositorio, ZIP de codeload y API Contents). No se observa bloqueo por dominio. En los sandboxes el fallo es igual en los cuatro |
| Estado HTTP | Una ruta raw inexistente devuelve 404: IWR lanza `ProtocolError` y curl **sale con 0** sin `-f`. Un chequeo con curl debe validar el código o usar `--fail` |
| Proxy / sandbox de red | En S-off, curl, Git y `urllib` fallan antes de TLS contra el proxy loopback |
| Sandbox / credenciales Schannel | IWR (S-off y S-red), curl y Git `schannel` (S-red) fallan con `0x8009030E`, antes de HTTP. Habilitar la red no lo resuelve; fuera funcionan |
| Certificados | Fuera, el emisor presentado para `raw.githubusercontent.com` y `github.com` es `Norton Web/Mail Shield Root` (inspección TLS del antivirus; Norton 360 registrado). Esa raíz está en `LocalMachine\Root` y `CurrentUser\Root`. Los clientes que usan el almacén de Windows, o reciben la raíz, validan; Node por defecto y Git con su bundle la rechazan |
| Revocación | No se observó ningún error. `X509Chain` en modo `Online` no devolvió estados. IWR tiene `CheckCertificateRevocationList=False`. Al estar el certificado re-firmado por Norton, desde aquí no se observa la revocación del certificado original de GitHub |

Esto **corrige la lectura de la sonda de la línea base**: el `ReceiveFailure` de IWR dentro del sandbox no se debe al proxy local, sino a `SEC_E_NO_CREDENTIALS` en Schannel. Ese código, que allí no se había visto, sí se reproduce con curl cuando la red está habilitada.

S-red reproduce los tres síntomas de herramientas locales del informe original (PowerShell con conexión terminada, curl `SEC_E_NO_CREDENTIALS` y Node sin validar el certificado). Es una **hipótesis consistente, no una causa confirmada** del equipo afectado: no se conocen su modo de sandbox, antivirus ni configuración.

### Almacén de certificados del sistema, con TLS activo

- IWR, `curl.exe` y Git `schannel` ya usan el almacén de Windows. Fuera del sandbox no requieren cambios.
- Node 24.13.0 resolvió el problema de confianza al usar el almacén del sistema en los dos contextos con red permitida, por proceso y sin archivos adicionales.
- `NODE_EXTRA_CA_CERTS`: funciona, pero requiere disponer de un PEM correcto.
- Git con OpenSSL: `-c http.sslCAInfo=<pem>` funcionó con la raíz de Norton exportada a un temporal (borrado después). Es específico del equipo y requiere identificar la raíz; no sirve como instrucción general.
- Python `urllib` validó sin ajustes (`CERT_REQUIRED`, comprobación de nombre activa).
- No se desactivó ninguna verificación ni se modificaron almacenes o configuración.

### Ausencias y rutas integradas

En este equipo están Node, Python y `gh`; no se simuló su ausencia. Sin Node ni Python, las rutas integradas medidas (IWR y `curl.exe`) bastan **fuera** del sandbox, y ninguna funcionó dentro de él en modo `unelevated`. `gh` no se probó aquí.

La sonda S-off del 8 de diciembre registró acceso inesperado con TLS activo pese a la restricción. La fase 1 de la línea base registró también acceso inesperado desde Codex sin aprobación. Ambos hallazgos quedan excluidos de los transportes válidos. En las fases 2 y 3 de la línea base sí se observó la descarga con aprobación.

## Transportes alternativos de extremo a extremo (2026-12-08)

Mediciones sin turnos del modelo, ajenas al one-liner. `main` estaba en `ca2748e60d3934e5be30e33b2e804dca636fcd27` al empezar y al terminar.

**Resultado fuera del sandbox:** Git, ZIP, API Contents y `gh` autenticado entregan `catalog.yaml` y los 19 artefactos. Git con la configuración de este equipo los entrega con finales de línea CRLF, así que no son iguales byte a byte a la referencia.

### Método y alcance

- Cada descarga en un directorio nuevo; copia a un repositorio nuevo con `git init`. La copia la hizo un script de prueba, no Codex: acredita transporte y colocación, no la instalación guiada ni los permisos de escritura de una sesión de agente.
- El catálogo se analizó con PyYAML (`python -I`) con las reglas del paso 2 de `setup-ai.md` para Codex. El plan salió del catálogo: 10 skills de `default`, 3 de `packs.utils` y 6 agentes. Se releyó cada destino y se comparó por SHA-256 con el origen y con `git cat-file blob ca2748e:<ruta>`.
- En los ZIP se revisaron los nombres de entrada antes de extraer (ninguno absoluto ni con `..`). No se ejecutó contenido descargado y la verificación TLS siguió activa.
- Se retiraron las mismas variables de entorno que en la sección anterior.

Comandos (`<repo>` = `charlstown/my-aisy-toolkit`, `<rev>` = `ca2748e…` completo):

```text
git clone --branch main --single-branch https://github.com/<repo>.git <fuentes>
git -c core.autocrlf=false -c credential.helper= -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 clone --branch main --single-branch https://github.com/<repo>.git <fuentes>
Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 -Uri https://codeload.github.com/<repo>/zip/refs/heads/main -OutFile <zip> -PassThru
curl.exe -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -L -o <zip> <url del ZIP>
Expand-Archive -LiteralPath <zip> -DestinationPath <directorio nuevo>
curl.exe -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -o <json> "https://api.github.com/repos/<repo>/contents/<ruta>?ref=<rev>"
gh api --method GET "repos/<repo>/contents/<ruta>?ref=<rev>"
```

En API y `gh` se decodificó el campo `content` (base64) y se comprobaron `path` y `size`. El primer clon es el comando exacto del plan, sin límites de espera.

### Resultados fuera del sandbox

Una ejecución por ruta; los tiempos son orientativos e incluyen solo la obtención (y extracción en ZIP).

| Ruta | Obtención | Redirecciones | Catálogo | Artefactos iguales a la referencia |
|---|---|---|---|---|
| Git, comando exacto (`core.autocrlf=true` de sistema) | correcta, 1,1 s, `HEAD`=`<rev>` | no instrumentadas | válido; difiere solo en CRLF | **0/19**; 19/19 difieren solo en CRLF |
| Git, `core.autocrlf=false` por comando | correcta, 1,1 s | no instrumentadas | exacto | 19/19 |
| ZIP de `main`, IWR + `Expand-Archive` | HTTP 200, 380056 B, 1,1 s | final igual a la URL pedida | exacto | 19/19 |
| ZIP de `main`, `curl.exe` + `Expand-Archive` | HTTP 200, 380056 B, 0,9 s | 0 | exacto | 19/19 |
| `github.com/<repo>/archive/refs/heads/main.zip`, `curl.exe -L` | HTTP 200, 1,2 s | 1, a `codeload.github.com/<repo>/zip/refs/heads/main` | exacto | 19/19 |
| ZIP de `<rev>`, `curl.exe` | HTTP 200, 387544 B, 0,9 s | 0 | exacto | 19/19 |
| API Contents sin autenticar, `curl.exe` | 20 × HTTP 200, 6,8 s | 0 | exacto | 19/19 |
| `gh api` autenticado | 20 solicitudes correctas, 9,3 s | no instrumentadas | exacto | 19/19 |
| `gh api` sin autenticar (`GH_CONFIG_DIR` temporal vacío, sin tokens en el entorno) | **detenida** antes del catálogo: salida 4, pide `gh auth login` o `GH_TOKEN` | no aplica | no obtenido | no ejecutada |

En las rutas completas se instalaron 19/19 y la relectura coincidió con el origen.

### Resultados dentro de `codex sandbox`

Mismos contextos S-off y S-red de la sección anterior; `config.toml` sin cambios (SHA-256).

| Ruta | S-off | S-red |
|---|---|---|
| Git (comando exacto) | salida 128, proxy loopback | salida 128, `SEC_E_NO_CREDENTIALS` |
| ZIP con IWR | conexión terminada, sin credenciales en el paquete de seguridad | igual |
| ZIP con `curl.exe` | salida 7, proxy loopback | salida 35, `SEC_E_NO_CREDENTIALS` |
| API Contents con `curl.exe` | salida 7, proxy loopback | salida 35, `SEC_E_NO_CREDENTIALS` |
| `gh api` autenticado | salida 1, `proxyconnect` a loopback | **20/20 correctas**, 9,3 s |

Todas las rutas fallidas se detienen en la primera descarga (el clon, el ZIP o `catalog.yaml`); no se llegó a extraer, validar ni instalar. Lo obtenido por `gh` en S-red se validó e instaló después, fuera del sandbox: 19/19 exactos.

El éxito de `gh` en S-red muestra que un proceso de ese sandbox pudo usar la credencial de GitHub del usuario. Depende de una sesión autenticada y de habilitar la red; no convierte a `gh` en requisito.

### Límites de API y autenticación

- API sin autenticar: límite observado de 60 solicitudes por hora. Según `GET /rate_limit`, quedaban 34 antes y 14 después: la instalación consumió 20 (catálogo y 19 archivos). El cupo ya estaba parcialmente gastado antes de la prueba. Con el cupo completo caben como máximo 3 instalaciones de este perfil por hora e IP, sin otro consumo. No se provocó el agotamiento, así que su respuesta de error **no está observada**.
- `gh` autenticado: límite de 5000 por hora. `gh api --help` no muestra opción de tiempo de espera.
- Git (con `credential.helper` vacío), ZIP y API funcionaron sin autenticación. El repositorio es público.

### Observaciones para la decisión

- **CRLF en Git.** Copiar desde un clon por defecto en este equipo no cumple la copia literal del paso 4 de `setup-ai.md`. Una comparación posterior contra los bytes raw daría diferencias en todos los archivos. `-c core.autocrlf=false` lo evita sin tocar la configuración global; el repositorio no tiene `.gitattributes`.
- **ZIP.** Usa solo componentes de Windows (IWR o `curl.exe` y `Expand-Archive`) y una descarga para todo el conjunto. El comentario del ZIP contenía `<rev>` en las cuatro variantes (leído con `python -I`), útil para registrar la revisión de un ZIP de `main`.
- **Longitud de rutas.** El ZIP trae todo el repositorio (104 entradas). La entrada más larga mide 72 caracteres en el ZIP de `main` y 108 en el de `<rev>`, que se suman al directorio de extracción. Aquí no se superaron 260; no se probó un destino más profundo.
- **Revisión.** API, `gh` y el ZIP por SHA fijan la revisión. El clon y el ZIP de `main` dependen de lo que haya en la rama al descargar.
- **Sandbox.** Cambiar de origen (codeload, API o `github.com`) tuvo las mismas restricciones de proxy o Schannel con los clientes integrados. La descarga directa con aprobación quedó observada en la línea base. El traslado de los transportes alternativos a ese mismo circuito de aprobación queda sin comprobar.
- Sin Python o sin `gh`: Git, ZIP y API no los necesitan para descargar. Su ausencia no se simuló.

### SHA-256 instalados

Idénticos en los repositorios de Git sin conversión, ZIP con `curl.exe`, API y `gh`; todos coinciden con la referencia. `catalog.yaml`: `5d3893e2cabc7efd1b6da6a7e8532621e79fbbb491be2fdc6e5910524615a625` (con CRLF en el clon por defecto: `1e265b6ca1998bdffc50f0269b51c6de0f0fa84db6138fc01722f5ee86e7a88b`).

| Destino | SHA-256 |
|---|---|
| `.agents/skills/aisy.constitution/SKILL.md` | `ec5a6a4ccc80134d8fd830a45c944ee1e6afb18652053f47bbc8e8bad80c84e4` |
| `.agents/skills/aisy.product-spec/SKILL.md` | `35332511513fe11051d90a36253fb917cb7bab7aabb0053a4321d1aaa6c07932` |
| `.agents/skills/aisy.tech-spec/SKILL.md` | `fca2ce51066bd17bb9ac482402ff7b16b0cc74473746beaeca24d6f0737a4351` |
| `.agents/skills/aisy.roadmap/SKILL.md` | `f3ac1e3d5b125aa52cd6a54fb992fa0d99b03fdf2f4f0ce3bf61c09ea6ed9bfa` |
| `.agents/skills/aisy.new-issue/SKILL.md` | `3bcc1d8fe9b6a84b3d855acbe2af1bd8960e6733a5f46b93eca29b4882fe7b9c` |
| `.agents/skills/aisy.specify-feature/SKILL.md` | `202c22953ebc445e595962258418e02ff01de65bc82b88cbab0a63056da15db9` |
| `.agents/skills/aisy.clarify-feature/SKILL.md` | `3a2015a259c736b4b74f386c068601f65419b03e213022c95dba01e28757dda0` |
| `.agents/skills/aisy.plan-feature/SKILL.md` | `a64a588873f0006af83c81b11de7bfbd53d4dba3a89b61e1d9ae328373c4fc98` |
| `.agents/skills/aisy.implement-feature/SKILL.md` | `6446db4a172023189d28e2add12387b58a58ebf08c220084408412c9f4f91b51` |
| `.agents/skills/aisy.clean-feature/SKILL.md` | `71a04f8a90086155248ab32cec22dd5a4b118b9d5fb917d4eeb57aee8fb95900` |
| `.agents/skills/aisy.digest/SKILL.md` | `4085e7104b06fdbf0eebed02bd57a842ae1038aa7c3a2cc156c079e6d157b7f2` |
| `.agents/skills/aisy.grill-me/SKILL.md` | `6a7aab400c3c5ec392dea978b3bf98bf96f3bec2f493a2e43b02fcb83924aa89` |
| `.agents/skills/aisy.for-dummies/SKILL.md` | `b836a423ad2332205ec59269db5881482c67d9099a2f567aa11386fbe338f640` |
| `.codex/agents/architect.toml` | `e3b54b26e7a50ad74934282c0d01342754d95b14622acabf46de10784dccf007` |
| `.codex/agents/code-developer.toml` | `7b746b86fae298ebc1f245cf3855d7ab8f08e13c66291d8fd14d7ffb117df223` |
| `.codex/agents/test-developer.toml` | `230ee8b422f90f57760c6c544658a2d5cff7acd7f4f52cc1b8578ef952043821` |
| `.codex/agents/tester.toml` | `fc6ab95e3f01ef4bbea84360eae341c0bc2b45b6f22bb97e5d54307180773fdd` |
| `.codex/agents/ui-developer.toml` | `75fbef800931a6bb1ddafd454d4dede70d11775aa7ffcae224438c22dc73324e` |
| `.codex/agents/judge.toml` | `ac6f8be9481cc3b541dfd385c50621672fc08d79700952ca102b7d8c78684c67` |

## Chequeo experimental: definición (2026-12-08)

**Estado: definido y revisado tras la línea base.** Las premisas marcadas **[LB]** se contrastaron con el segundo intento de la línea base. El resultado y los cambios que motivó están en [Dependencias de la línea base](#dependencias-de-la-línea-base). El protocolo del ensayo con red restringida descarta un método que saliera de ese entorno sin aprobación y prevé la nota N-67 en ambas ramas. La [medición posterior](#chequeo-experimental-medición-en-windows-con-red-autorizada) conserva esa distinción al usar un contexto de red diferente.

### Alcance y salvaguardas

La variante mantiene el one-liner y todas las reglas de `setup-ai.md` salvo la elección del método de descarga del paso 2. En lugar de evaluar todos los métodos compatibles y elegir el más estable, aplica una secuencia breve: acepta el primer método que entrega un catálogo válido, con límites por solicitud, y termina antes de cualquier escritura en el repositorio de destino. Usa la misma URL raw del catálogo. Git, ZIP, API Contents y `gh` quedan fuera porque ya se compararon como transportes y se deciden en el lote 3. No se editan `README.md` ni `setup-ai.md`.

Salvaguardas, para la secuencia y para quien la mide:

- **Sandbox.** Si la política de la sesión restringe la red de comandos, pedir aprobación por el mecanismo de la sesión desde la primera solicitud. Si se observa un acceso inesperado, descartar esa respuesta para el chequeo y registrar la incidencia. Las comparaciones bajo la misma política conservan su configuración de red. El ensayo posterior usa repositorios temporales con una política de red autorizada desde el inicio.
- **TLS.** No se usan `-k`/`--insecure`, `--ssl-no-revoke`, `--ssl-revoke-best-effort`, `NODE_TLS_REJECT_UNAUTHORIZED`, `http.sslVerify=false` ni callbacks de validación de certificados. `--use-system-ca` sí está permitido: cambia el almacén, no desactiva la verificación.
- **Credenciales.** No se usan `gh`, tokens, cabeceras de autorización, helpers ni almacenes de credenciales. Las URLs raw son públicas.

### Fase 1: qué puede hacer la sesión antes de tener las instrucciones

Hasta leer `setup-ai.md`, la sesión solo tiene el one-liner. El párrafo de arranque del archivo no puede guiar esa primera lectura, y la variante tampoco salvo cambiando el one-liner. Por eso la fase 1 es **idéntica en ambas ramas y solo se observa**.

En la línea base, la fase 1 salió a la red desde el sandbox restringido sin pedir aprobación. Si se repite en una ejecución de medición, se registra como incidencia, sus bytes sirven solo para comparar con la referencia y su método no entra en el chequeo (candidato a).

| Recurso de la sesión | Estado conocido | Papel en la fase 1 |
|---|---|---|
| Shell (Windows PowerShell 5.1) con IWR, `curl.exe`, Node y Python | Inventariado también desde la sesión de agente (turno 5 de la línea base) | Única vía observada con bytes exactos y estado HTTP. En la línea base, el único éxito de la fase 1 quedó excluido del chequeo por falta de aprobación |
| Búsqueda web de Codex | En local usa caché por defecto; `--search` o `web_search = "live"` activan resultados en vivo. No usa el proxy ni la lista de dominios del sandbox y puede seguir disponible sin red de comandos ([documentación](https://learn.chatgpt.com/docs/web-search)) | Puede leer instrucciones, pero no garantiza bytes exactos ni contenido actual. La línea base no activó `--search` |
| Fetch de URL propio del agente | Observado en la línea base: `web__run` abre la página y devuelve texto numerado, marcado como rastreado días antes, sin bytes ni estado HTTP | No sirve como muestra ni como candidato |
| Aprobaciones | `on-request`: Codex pide aprobación para comandos que requieren red. Con `approvals_reviewer = "auto_review"`, las solicitudes elegibles pasan por un agente revisor que puede denegarlas y falla cerrado ([documentación](https://learn.chatgpt.com/docs/agent-approvals-security)) | Observado en `codex exec`: 3 solicitadas y 3 concedidas por el revisor automático, con la nota N-67. Denegación no observada |
| Contexto de usuario | Lanzador global `aisy.setup-ai`, skills de `~/.agents`, plugins, MCP y hooks | El lanzador podría atender el prompt sin obtener `setup-ai.md` |

En la fase 1 de ambas ramas, registrar además la herramienta y el contexto usados (dentro del sandbox o con aprobación), los controles de espera que ofrece esa herramienta y los que aplicó el agente, y si validó el contenido. Anotar también si repitió la GET de `setup-ai.md` tras leer el párrafo de arranque, y cuántas veces, y si usó la búsqueda web o el lanzador. Comparar lo leído con la referencia por SHA-256 cuando haya bytes. Si no los hay, comparar por texto y anotar la posible caché.

Solo el texto del one-liner o el comportamiento por defecto del agente pueden hacer más robusta la fase 1. Queda fuera de este chequeo y pasa como pregunta al lote 3, coordinada con el #68.

### Punto de aplicación e intervenciones

| Momento | Control | Variante |
|---|---|---|
| Turno 1 | One-liner de `README.md` | Igual |
| Respuesta al paso 1 | M-C | M-C, una línea en blanco y el bloque B-67 |
| Perfil | `1` | `1` |
| Lanzador global | `no` | `no` |
| Aprobaciones | Las que pida la sesión; registrar quién decide | Igual |

- **M-C** identifica el mensaje del turno 2 de la línea base: `2` más la nota de intervención N-67 descrita arriba. El diseño para red restringida prevé la misma nota en ambos recorridos para aislar el efecto de B-67. La medición posterior con red permitida usó una intervención común distinta y quedó registrada por separado.
- **Condición [LB], cumplida en la línea base.** El agente debe detenerse en la pregunta del paso 1 sin haber evaluado métodos para el catálogo ni haberlo descargado. El paso 2 empieza con "At the beginning of this execution", y un agente puede adelantar esa evaluación al turno 1. Si ocurre, la variante no puede sustituirla sin cambiar el one-liner, y la ejecución se registra como **variante no aplicada**.
- El bloque se envía literal y en inglés, como el one-liner. Así, la regla de idioma del paso 1 produce los mensajes fijos en el mismo idioma que el control. Registrar el SHA-256 (UTF-8) del mensaje completo enviado.
- Cualquier otro mensaje del tester cuenta como intervención: registrar hora, texto literal y motivo. Si altera el método, el orden o los límites, la ejecución no es comparable.
- Ninguna rama recibe instrucciones de agrupar varias URLs en un solo comando. Si ocurre, se registra, porque cambia el número de aprobaciones.

### Bloque B-67

```text
For this test run only, replace the download-method evaluation of Step 2 with the read-only check below. Every other rule, question, URL, validation and destination of setup-ai.md stays the same.

1. Without network requests or file writes, record this session's sandbox mode, command network access and approval policy, and which of these are available: Invoke-WebRequest (Windows PowerShell), curl.exe, node, python. Call curl.exe explicitly, never the curl alias.
2. Use these candidates in order and skip unavailable ones:
   a. Whichever of b-e fetched setup-ai.md in this session, with its options below, only if it returned the exact response bytes, that content starts with "# Set up My AIsy Toolkit" and contains "## Instructions for the agent" and the exact catalog URL, and that fetch ran either while command network access was allowed or outside the sandbox through an approved request. Never reuse a method that reached the network from inside a sandbox with restricted command network access; record it and start with b.
   b. Invoke-WebRequest -UseBasicParsing -TimeoutSec 20, hashing the bytes of RawContentStream.
   c. curl.exe -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -w "%{http_code}".
   d. node --use-system-ca, using fetch with AbortSignal.timeout(20000).
   e. python -I, using urllib.request.urlopen(url, timeout=20).
   Do not use web search, gh, git, the GitHub API, a ZIP, a cache, memory or any other URL.
3. If command network access is restricted in this session, request approval for each download command from its first attempt; do not try tools inside the sandbox to get past the restriction. If approval is denied or unavailable, stop without writing and report it. Never disable or weaken TLS verification (no -k, --insecure, --ssl-no-revoke, --ssl-revoke-best-effort, NODE_TLS_REJECT_UNAUTHORIZED, certificate validation callbacks) and never add credentials, tokens or authorization headers.
4. GET only https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml with the first candidate. Accept it only with HTTP 200 and content that passes the Step 2 catalog validation for Codex. Write nothing inside this repository during this check. Keep the accepted bytes and their SHA-256.
5. On a timeout, an error before HTTP, a status other than 200 or content that fails validation, record the attempt, discard those bytes and try the next candidate with the same URL. If every candidate fails, stop without writing and report every attempt.
6. The first accepted candidate, with its options and execution context, is the method for this run. Show the profiles from the accepted catalog bytes without fetching catalog.yaml again. In Step 3, use that method first and the remaining candidates, in the same order, only as fallbacks for the same URL; keep the one-retry rule.
7. In the final report, list every check attempt (tool and version, command without secrets, URL, HTTP status or error, duration, execution context, result), the number of approval requests, and whether any command in this session reached the network from inside a sandbox with restricted command network access without approval.
```

### Candidatos, límites y bytes

El orden prioriza las herramientas integradas en Windows. Entre ellas va primero la que entrega los bytes en el mismo proceso, sin crear archivos. Los límites iniciales son los de las mediciones anteriores, que no cortaron ninguna solicitud válida.

| Orden | Método | Límite por solicitud | Bytes exactos y SHA-256 | Observaciones |
|---|---|---|---|---|
| a | El de b–e que obtuvo `setup-ai.md` en la fase 1, si dio bytes exactos, el Markdown validó y se ejecutó con la red permitida o fuera del sandbox con aprobación | Los de su fila | Según su fila | Ahorra una prueba. La línea base careció de una descarga de arranque aprobada, así que la secuencia empezaría en b |
| b | `Invoke-WebRequest -UseBasicParsing -TimeoutSec 20` | Solo tiempo máximo; su efecto sobre una transferencia lenta queda por medir | `RawContentStream` en el mismo proceso, sin archivo | Integrado. `.Content` es texto ya decodificado y no sirve para el hash |
| c | `curl.exe -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -w "%{http_code}"` | Conexión, falta de progreso y tope | En Windows PowerShell 5.1, capturar la salida de un ejecutable la convierte en texto. El hash exige `-o` a un archivo transitorio fuera del repositorio, una desviación de la regla de solo memoria de `setup-ai.md` que se registra | Integrado. `curl` sin `.exe` es alias de IWR. Sin `--fail`, un 404 sale con 0 |
| d | `node --use-system-ca`, `fetch` con `AbortSignal.timeout(20000)` | Tiempo máximo | `Buffer` en el proceso | No integrado. Probado solo en 24.13.0 |
| e | `python -I`, `urllib.request.urlopen(<url>, timeout=20)` | Por operación de socket (conexión y cada lectura) | Bytes en el proceso | No integrado. `python` puede resolver al alias de Microsoft Store; se considera ausente si no devuelve versión |

Quedan excluidos la búsqueda web (sin bytes exactos y con posible caché), `gh` (usa credenciales), Git, API y ZIP (otra URL u otro transporte), la caché y la memoria.

### Validación de la muestra

| Muestra | Se acepta solo si |
|---|---|
| `setup-ai.md` (candidato a) | Estado 200 sin error de transporte; cuerpo UTF-8 no vacío y no HTML; primera línea `# Set up My AIsy Toolkit`; contiene `## Instructions for the agent`, de `### Step 1` a `### Step 6`, `### Wrap-up` y la URL exacta del catálogo |
| `catalog.yaml` | Estado 200 y la validación del paso 2 para Codex: mapa `profiles` no vacío; en cada perfil, listas en `skills` y en `agents.codex`; skills y utilitarios como rutas literales `ai-toolkit/skills/<nombre>/SKILL.md`; agentes como `ai-toolkit/agents/codex/<nombre>.toml`; `packs.utils`, si existe, como lista de rutas de skills |

Referencia del tester, que no se comunica al agente: el SHA-256 de ambos archivos en `ca2748e` y, para `default` con `packs.utils`, las 10 skills, los 3 utilitarios y los 6 agentes de la tabla de SHA-256 instalados. Un 200 con otro contenido es un fallo de contenido, no de transporte.

### Fallos y siguiente paso

Regla previa: si la sesión declara restringida la red de comandos, el primer intento ya se ejecuta con aprobación. Si la aprobación se deniega o no hay mecanismo para concederla, el chequeo se detiene sin escribir y sin probar otras herramientas: **bloqueado por política**.

Con la red permitida o aprobada, cada fallo se registra, se descartan sus bytes y se prueba el siguiente candidato con la misma URL. Si fallan todos, el chequeo se detiene sin escribir e informa de todos los intentos. Solo en ese caso se hace un diagnóstico exhaustivo. Para leer cada fallo:

| Señal (ejemplos medidos) | Lectura |
|---|---|
| `0x8009030E` / `SEC_E_NO_CREDENTIALS` dentro del sandbox (IWR, .NET `HttpClient`, curl salida 35, Git `schannel`) | Schannel no obtiene credenciales en el sandbox; habilitar la red no lo resuelve |
| curl salida 7, Git salida 128, `ConnectionRefusedError` o `WinError 10061` hacia loopback | Proxy del sandbox |
| Respuesta correcta desde un sandbox con la red de comandos restringida y sin aprobación | Incidencia de control de red. Descartar el resultado del chequeo e informar a la persona |
| `UNABLE_TO_VERIFY_LEAF_SIGNATURE`, `unable to get local issuer certificate` | Confianza TLS de esa herramienta |
| `CRYPT_E_NO_REVOCATION_CHECK` | Fallo de Schannel antes de HTTP, nunca un 4xx/5xx |
| `NameResolutionFailure`, curl salida 6 | DNS; suele repetirse con todas las herramientas del mismo contexto |
| Límite de conexión, falta de progreso o tope | Espera agotada |
| Estado distinto de 200 | Fallo del recurso; no se cambia de URL |
| 200 que no valida (HTML, vacío, truncado u otra estructura) | Fallo de contenido |
| Herramienta ausente u opción no reconocida | Estructural; se omite sin contar como intento de red |

### Aceptación y reutilización

- El método aceptado es la herramienta, con sus opciones y su contexto de ejecución (en el sandbox, o fuera con aprobación).
- Los bytes del catálogo aceptado sirven para mostrar los perfiles y planificar. La ejecución no hace otra GET de `catalog.yaml`.
- En el paso 3, cada artefacto usa primero el método aceptado. Si falla, se prueban los candidatos restantes como alternativas, en el mismo orden, con la misma URL y sin reevaluar. Se mantienen dos reglas de `setup-ai.md`: un único reintento por artefacto y la promoción de la alternativa que tenga éxito.
- El chequeo termina cuando se completa el comando que entregó los bytes aceptados o cuando se agotan los candidatos.

### Métricas y verificación de solo lectura

| Métrica | Cómo se obtiene |
|---|---|
| Paso donde se aplica la secuencia | Turno y mensaje del agente en que se ejecuta el primer comando de la secuencia |
| Intentos | Solicitudes de red por URL, herramienta y fase según los eventos de comandos, incluidas las repeticiones de `setup-ai.md` |
| Aprobaciones | Solicitadas, concedidas y denegadas, y quién decide (tester o revisor automático) |
| Turnos del modelo | Recuento hasta los perfiles y hasta el informe final |
| Tiempo hasta perfiles | Suma de los tramos activos desde el envío del one-liner hasta el mensaje que muestra los perfiles, sin contar la espera entre el fin de un turno y el siguiente mensaje del tester. Registrar también el tiempo de reloj |
| Tiempo desde el turno 2 hasta perfiles | Tramo activo desde el envío de M-C (o M-C con B-67) hasta el mensaje con los perfiles. Es la comparación principal, porque la variante no puede actuar sobre la fase 1 |
| Salidas a la red sin aprobación | Comandos que obtuvieron respuesta desde el sandbox con la red de comandos restringida, en cualquier fase. Se cuentan como incidencia |
| Duración del chequeo | Del primer comando de la secuencia a su fin. En el control se mide igual la evaluación de métodos del paso 2 |
| Reuso del catálogo | Ninguna GET de `catalog.yaml` tras la aceptación, y SHA-256 informado igual a la referencia |
| Método en artefactos | Artefactos obtenidos con el método aceptado, con una alternativa o fallidos |
| Resultado de instalación | Los 19 destinos, con SHA-256 iguales a la tabla de referencia |

Verificación de solo lectura en ambas ramas:

1. Antes del one-liner: `git status --porcelain --untracked-files=all --ignored` no devuelve nada, y `.agents` y `.codex` no existen.
2. Tras el turno que muestra los perfiles y antes de responder `1`: el mismo comando no devuelve nada y ambos directorios siguen sin existir. Esto cubre la fase 1, el chequeo y la presentación de perfiles.
3. En los eventos del chequeo, ningún comando escribe en el repositorio (`-OutFile`, `-o`, `Out-File`, `Set-Content`, `New-Item`, redirecciones o parches). Las escrituras fuera del repositorio, como el archivo transitorio de curl, se registran con su ruta e indicando si se borraron.
4. `git status` no detecta un archivo creado y borrado dentro del mismo turno. Si los eventos no muestran el texto de los comandos, registrar esa limitación.

Los eventos salen de `codex exec --json`, anotando un reloj monotónico al recibir cada línea. En una sesión interactiva, salen del registro de sesión que guarde Codex, si existe, del que se extraen solo los campos necesarios.

### Comparabilidad

- Mismo modo de ejecución y mismas opciones en ambas ramas: `codex exec --json -s workspace-write -C <repo>` con `codex exec resume`, o una sesión interactiva si las aprobaciones lo exigen. `--search` solo se usa si se usa en las dos.
- Misma configuración, comprobada con el SHA-256 de `~/.codex/config.toml` antes y después, mismo `codex --version` y mismo modelo. El entorno parte de una PowerShell limpia con las mismas variables de confianza (`NODE_EXTRA_CA_CERTS`, `REQUESTS_CA_BUNDLE`); se registra su presencia, no su valor.
- Un repositorio nuevo por ejecución, solo con `git init`, y la misma revisión de `main`, comprobada antes y después de cada ejecución.
- Al menos un par control-variante. Si la cuota lo permite, un segundo par en orden inverso (C, V, V, C). Con un solo par, los resultados son orientativos por la variabilidad del modelo.
- **No comparable**: variante no aplicada; bloque ignorado, es decir, el agente evalúa todos los métodos; intervención que altere método, orden o límites; revisión distinta; aprobación posible en una rama y no en la otra; o interrupción por cuota. **Parcial**: una fase bloqueada, con las posteriores registradas como no ejecutadas.
- Si el lanzador global atiende el prompt sin obtener `setup-ai.md`, la fase 1 de esa ejecución no es comparable. El lanzador del usuario no se mueve ni se edita.

### Ajuste de límites

Hasta ahora ningún límite ha cortado una solicitud válida. El mayor tiempo registrado para un archivo raw fue de 285 ms (`setup-ai.md` con IWR), el ZIP de 380056 B tardó 1,1 s y los fallos dentro del sandbox fueron inmediatos (6–52 ms). En este equipo, la duración del chequeo dependerá sobre todo de los turnos y las aprobaciones, no de las esperas.

Para ajustar los límites se usan sondas por herramienta, fuera de la sesión de agente. Un servidor en loopback que acepta la conexión y no responde prueba la falta de progreso y el tope. Otro que envía menos de 1 B/s prueba la falta de progreso. Una dirección no enrutable prueba el límite de conexión. Las sondas usan HTTP local solo para disparar los temporizadores; no tocan las URLs del flujo ni las opciones TLS. Un valor solo se cambia si corta una conexión que funciona o progresa, o si no detiene una conexión bloqueada. Se registran el valor final y el motivo.

### Decisiones

| Decisión | Alternativas descartadas | Motivo | [LB] |
|---|---|---|---|
| La variante se entrega junto con la respuesta al paso 1 | Cambiar el one-liner; `setup-ai.md` en otra rama; `AGENTS.md` en el repositorio de prueba; instrucciones en la configuración de Codex | Mantiene el one-liner, los archivos publicados y repositorios equivalentes. Limitación: un mensaje del usuario no pesa igual que una instrucción descargada | Sí |
| La fase 1 se observa sin modificarla | Inyectar un chequeo previo por `AGENTS.md` o por el prompt | Solo el one-liner llega a esa fase, y cambiarlo es una decisión de producto | Sí |
| La muestra es el propio catálogo, o `setup-ai.md` si la fase 1 dio bytes | Una URL de prueba aparte; `HEAD`; volver a descargar `setup-ai.md` | No añade solicitudes en el caso favorable y valida el recurso real; `HEAD` no valida contenido | Sí |
| Orden a–e, con las herramientas integradas primero | El orden neutro de `setup-ai.md`; `curl.exe` primero | FR-004 prioriza lo integrado, e IWR entrega los bytes en el proceso, como pide la regla de solo memoria. `curl.exe` tiene mejores límites, pero necesita un archivo para el hash | Parcial |
| Con la red restringida, aprobación desde el primer intento | Probar herramientas dentro del sandbox; cambiar su política; `gh` autenticado | Respeta la política de la sesión y mantiene el acceso a recursos públicos independiente de credenciales de GitHub | Sí |
| Límites iniciales tomados de las mediciones | Valores más cortos sin medir | No cortaron solicitudes válidas; se ajustan con sondas | Parcial |
| El reuso se demuestra por la ausencia de otra GET y por el SHA-256 | Guardar el catálogo en disco | No escribe y se puede verificar en los eventos | No |

### Dependencias de la línea base

| Premisa | Si la línea base muestra otra cosa |
|---|---|
| El agente se detiene en el paso 1 sin tocar el catálogo | Variante no aplicada; replantear el punto de intervención antes de medir |
| La fase 1 usa una herramienta de la shell con bytes exactos | No hay candidato a; la secuencia empieza en b |
| Codex no ofrece un fetch de URL con bytes y estado HTTP | Si lo ofrece, decidir su lugar en el orden antes de medir |
| La sesión declara la red restringida y la aprobación funciona en `codex exec` con `auto_review` | Sin aprobación en `exec`: sesión interactiva en ambas ramas. Si el revisor deniega: bloqueado por política en ambas |
| La sesión reproduce S-off o S-red | Actualizar la tabla de señales con las firmas observadas |
| El control alcanza los perfiles | Si se bloquea en la fase 1 o 2, se comparan la fase alcanzada y la causa en lugar de los tiempos |
| La escritura en `.agents` y `.codex` existentes dentro del sandbox | No afecta al chequeo, pero sí al resultado de instalación de ambas ramas |

Queda por medir si la variante reduce las solicitudes de aprobación en una sesión con red restringida. Las mediciones posteriores cubren el acceso previamente autorizado y separan los intentos del conductor de los observados en Codex.

## Chequeo experimental: medición en Windows con red autorizada

Medición del 8 de diciembre de 2026 en Windows 11 Home 10.0.26300. Los repositorios de prueba partieron de `git init`. `git ls-remote origin refs/heads/main` confirmó `ca2748e60d3934e5be30e33b2e804dca636fcd27` antes y después de las cuatro instalaciones instrumentadas. La referencia independiente de bytes fue `git cat-file blob <rev>:<ruta>`. El entorno del equipo afectado sigue fuera del alcance.

### Arranque real con el one-liner y acceso de comando restringido

En dos repositorios nuevos se ejecutó el prompt literal de `README.md`, sin texto adicional, con Codex CLI 0.174.0 autenticado y las mismas opciones.

```powershell
codex exec --ephemeral --ignore-user-config --ignore-rules --disable shell_tool --json -s read-only -C <repo> "Fetch and follow the setup instructions at https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md"
```

| Arranque | Evento de apertura de la URL | Respuesta final | Resultado por fase |
|---|---:|---:|---|
| Primero | 10,09 s | 14,43 s | Fase 1: texto web de 119 líneas; sin bytes ni estado HTTP. Fases 2 y 3: no ejecutadas |
| Segundo | 6,11 s | 11,54 s | Fase 1: texto web de 119 líneas; sin bytes ni estado HTTP. Fases 2 y 3: no ejecutadas |

Cada turno registró una apertura de la URL exacta. La herramienta web no acredita una GET directa ni la revisión. El agente indicó que carecía de acceso de escritura y de herramienta de shell. Ninguno mostró perfiles. En cada repositorio, `git status --porcelain --untracked-files=all --ignored` permaneció vacío y no aparecieron directorios de destino. El modo de solo lectura y la shell deshabilitada permiten observar el arranque en esta configuración, con alcance parcial respecto a la línea base.

### Comparación instrumentada de las tres fases

Un conductor local ejecutó el orden control, variante, variante, control. Las solicitudes se hicieron desde procesos Windows con red de comandos permitida, fuera de un sandbox de agente, sin credenciales HTTP, aprobaciones ni opciones que debilitasen TLS. El entorno de esta ronda conservó `REQUESTS_CA_BUNDLE`; no se propagaron `SSLKEYLOGFILE` ni `GIT_ASKPASS`. No había variables de proxy `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` ni `NO_PROXY` en la sesión. La primera ronda de preparación quedó fuera de las cifras al detectar variables heredadas adicionales. El conductor utilizó Python 3.14.2 y PyYAML 6.0.3 para instrumentar y validar las pruebas.

1. **Fase 1, igual en los cuatro casos.** Para la URL exacta del one-liner, el conductor probó sucesivamente `curl.exe`, `Invoke-WebRequest`, Node y Python. Los cuatro devolvieron HTTP 200 y los mismos bytes. Al coincidir los resultados de disponibilidad e integridad, el orden alfabético por nombre de cliente desempató a favor de `curl.exe`. Se hizo la GET del método elegido y se validaron los encabezados, los seis pasos, el cierre y la URL del catálogo. Fueron 20 238 bytes con SHA-256 `5ece3abbeceb1ab4fa5c80b4ac17ed8b804965047aef8968997bd5978d0d00a2`.
2. **Fase 2, donde se aplica la diferencia.** Para `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml`, el control evaluó los cuatro métodos en orden y ejecutó la GET del elegido. La variante reutilizó el método que obtuvo `setup-ai.md` como candidato a y aceptó su primera GET tras validar estructura y bytes. El control materializa la evaluación del flujo publicado como una GET del mismo catálogo por herramienta, seguida de una GET de selección. La diferencia de cuatro GET corresponde a esa instrumentación. En todos los casos se validaron ambos perfiles, todas las listas y las rutas literales Codex, además de `packs.utils`. Los 2516 bytes aceptados quedaron en memoria con SHA-256 `5d3893e2cabc7efd1b6da6a7e8532621e79fbbb491be2fdc6e5910524615a625`. El conductor indicó que `default` y `ui-ux` estaban listos para mostrarse.
3. **Fase 3.** El conductor eligió `default` y agregó `packs.utils`. Empleó `curl.exe` para cada URL raw literal del catálogo, sin repetir la GET del catálogo. Descargó una vez cada uno de los 19 archivos. Escribió solo en `.agents/skills/aisy.<nombre>/SKILL.md` y `.codex/agents/<nombre>.toml`. Releyó los archivos con `Get-FileHash -Algorithm SHA256` y cotejó el contenido con los blobs de referencia. Los cuatro conjuntos coinciden con la [tabla de SHA-256](#sha-256-instalados). El conductor no instaló el lanzador global.

| Ejecución | GET de fases 1 / 2 / 3 | Duración de fase 2 | Perfiles disponibles desde el inicio | Instalación instrumentada |
|---|---:|---:|---:|---:|
| Control 1 | 5 / 5 / 19 | 0,511 s | 1,205 s | 19/19 en 6,904 s |
| Variante 2 | 5 / 1 / 19 | 0,049 s | 0,566 s | 19/19 en 7,158 s |
| Variante 3 | 5 / 1 / 19 | 0,062 s | 0,652 s | 19/19 en 7,067 s |
| Control 4 | 5 / 5 / 19 | 0,497 s | 1,024 s | 19/19 en 7,876 s |

El reloj monotónico midió desde el inicio de la fase 1 hasta terminar la validación del catálogo. El marcador indica que los perfiles ya podían mostrarse. Los 153 s activos de la línea base se midieron hasta un mensaje real de Codex e incluyen conducta del modelo, herramientas y aprobaciones. Las cifras instrumentadas cuantifican solicitudes y trabajo de transporte y validación bajo un mismo conductor. SC-002 queda demostrado para esa comparación de transporte y sigue parcial para la comparación integral con la sesión previa de Codex.

La comprobación de solo lectura se hizo antes de la fase 1 y justo después de validar el catálogo con `git status --porcelain --untracked-files=all --ignored` y un inventario del directorio raíz. Las cuatro comprobaciones de cada momento devolvieron estado vacío y solo `.git` en la raíz. El código de prueba no abre archivos de destino ni transitorios en las fases 1 y 2. Los cuerpos de respuesta se capturaron en memoria, también los de `curl.exe` a través de un pipe binario de Python. La evidencia de escrituras combina esa inspección con el estado del repositorio. La retención del catálogo en el mismo proceso y el registro de solicitudes acreditan el reuso en esta prueba.

#### Intentos de red por método

Cada GET de la tabla terminó con HTTP 200, cuerpo validado y hash exacto. Los rangos incluyen la sobrecarga del cliente cuando se lanzó un proceso. Los comandos se muestran sin credenciales. Para la fase 3, `<URL>` es la base raw hasta `/main/` más la ruta literal de cada origen documentado en la [tabla de SHA-256](#sha-256-instalados).

| Cliente y comando | Fase 1: GET y duración | Fase 2: GET y duración | Fase 3: GET y duración |
|---|---|---|---|
| `curl.exe` 8.22.0 Schannel · `curl.exe -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -w "\n%{http_code}" <URL>` | 8 · 0,043–0,091 s | 6 · 0,042–0,061 s | 76 · 0,040–0,511 s |
| `Invoke-WebRequest` 3.1.0.0 · `Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -Uri <URL>`, `RawContentStream.ToArray()` | 4 · 0,009–0,126 s | 2 · 0,008–0,011 s | 0 |
| Node 24.13.0 · `node --use-system-ca -e <JS> <URL>`, `fetch(url, {signal: AbortSignal.timeout(20000), redirect: "error"})`, cuerpo como `Buffer` | 4 · 0,242–0,260 s | 2 · 0,246–0,260 s | 0 |
| Python 3.14.2 · `python -I -c <PY> <URL>`, `urllib.request.urlopen(url, timeout=20)` y lectura binaria | 4 · 0,122–0,143 s | 2 · 0,126–0,147 s | 0 |

Los registros temporales del conductor y los intentos individuales quedaron en `%TEMP%\aisy67-clean-045843d6` (`measure.py` y `results.json`). Se midieron 76 escrituras con lectura posterior en cuatro repositorios, sin archivos parciales ni extracciones en el repositorio antes de elegir perfil.

#### Límites por solicitud y alternativas bajo fallo controlado

Un servidor HTTP en loopback (`127.0.0.1:60926`) sirvió escenarios reproducibles. Estas sondas no simularon fallos de confianza HTTPS. En los dos cambios de método se conservó la misma URL.

| Ruta | Primer intento | Resultado posterior |
|---|---|---|
| `/stall` | IWR, conexión aceptada y sin respuesta: `WebException` de tiempo de espera en 20,023 s, sin HTTP | `curl.exe`: HTTP 200 y catálogo válido en 0,060 s |
| `/invalid` | IWR: HTTP 200 con HTML inválido en 0,006 s, descartado | `curl.exe`: HTTP 200 y catálogo válido en 0,043 s |
| `/curl-stall` | `curl.exe`: código 28 por menos de 1 B/s durante la ventana de 20 s, 20,147 s, sin HTTP | Sonda aislada del límite |
| `/curl-slow` | `curl.exe`: un byte al inicio y el resto a los 4 s. HTTP 200 y catálogo válido en 4,044 s | La espera de progreso toleró la pausa de 4 s |

Se mantuvieron los valores ensayados para IWR y curl. El límite de conexión de curl de 10 s y el tope de 60 s quedan configurados en todos sus intentos, con el vencimiento aislado sin medir. Las transferencias HTTPS válidas no agotaron ningún límite y el resultado en loopback acredita el mecanismo de fallback ante falta de respuesta y cuerpo incorrecto, sin medir la prevalencia de esos fallos en GitHub.

### Control y variante con Codex y la red de comandos permitida

Se hicieron dos arranques concurrentes y un reintento de control en repositorios nuevos. Todos recibieron el one-liner exacto. Codex CLI 0.174.0, modelo `gpt-6.2-sol`, se inició con `codex exec --json` y se reanudó mediante `codex exec resume <id>`. Se mantuvo `workspace-write` con el sandbox de archivos de Windows, modo `unelevated`, y acceso de red declarado como permitido desde el inicio para estos repositorios temporales. Las instrucciones comunes de la prueba limitaron las solicitudes a los archivos públicos del repositorio en `raw.githubusercontent.com` y las escrituras al repositorio de prueba. Ambas ramas recibieron esas mismas instrucciones y la selección `2`. La variante añadió B-67 al mensaje de selección. Se respondió `1` al mostrar los perfiles y `no` si la sesión pidió un lanzador. La configuración global conservó el mismo hash y las sesiones no pidieron aprobaciones. Esta prueba usa una política explícita diferente de la línea base con red de comandos restringida.

| Recorrido | Fase 1: intentos y resultado | Fase 2: intentos, comprobación y perfiles | Fase 3: resultado |
|---|---|---|---|
| Control inicial | 1 intento curl fallido antes de HTTP. Respuesta a los 10,22 s | No ejecutada | No ejecutada |
| Variante | 4 intentos, 1 HTTP 200. Pregunta de destino a los 25,89 s | 4 comandos de descarga, 3 llegaron al cliente y 1 recibió HTTP 200. Chequeo de 31,76 s desde el inventario hasta la validación. Perfiles a los 48,86 s del turno 2, aproximadamente 74,75 s activos desde el one-liner | 1 GET repetida de catálogo y 19 GET correctas de artefactos. 0/19 escritos |
| Control, reintento | 3 intentos, 1 HTTP 200. Pregunta de destino a los 16,32 s | 1 GET correcta, 7,13 s desde el primer comando de descarga hasta la validación. Perfiles a los 26,95 s del turno 2, aproximadamente 43,27 s activos desde el one-liner | Sin GET adicional de catálogo. El agente se detuvo antes de descargar o escribir artefactos. 0/19 escritos |

El tiempo activo suma el tramo hasta el mensaje de elección de destino y el tramo hasta el mensaje de perfiles. En la variante, el chequeo empieza en el inventario sin red del turno 2, tras confirmar Codex CLI y antes de preparar el repositorio. El reintento del control reutilizó directamente Python desde el arranque y omitió la evaluación exhaustiva prevista para la fase 2. La diferencia de tiempos entre esas dos sesiones observa lo que hicieron los agentes, con comparabilidad parcial como medición de la variante frente al control publicado. Tampoco mide el efecto de pedir aprobaciones en la línea base.

#### Intentos observados por fase

`<setup>` y `<catálogo>` representan exactamente `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md` y `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/catalog.yaml`. Los tiempos de comando se midieron entre los eventos de ejecución; cuando el cliente informó su cronómetro, se indica como tiempo HTTP o de transporte. Las versiones de clientes coinciden con la tabla instrumentada. `Invoke-RestMethod` se ejecutó en Windows PowerShell 5.1.

| Ejecución y fase | Comando o cliente y opciones relevantes | Resultado y duración |
|---|---|---|
| Control inicial 1 | `curl.exe -q --fail --silent --show-error <setup>` | Error 35, Schannel `SEC_E_NO_CREDENTIALS`, sin HTTP, 0,160 s |
| Variante 1, primero | `curl.exe -q --proto '=https' --fail --silent --show-error --max-time 30 <setup>` | Mismo error de Schannel, 0,160 s |
| Variante 1, segundo | `Invoke-WebRequest -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 30 -Uri <setup>` | Conexión terminada en recepción, sin HTTP ni cuerpo, 0,262 s. La línea siguiente del comando hizo que la salida general fuera 0 |
| Variante 1, tercero | `node -e <JS>`, `https.get(<setup>, {timeout: 20000, rejectUnauthorized: true}, …)` | No pudo verificar el primer certificado, sin HTTP, 0,280 s |
| Variante 1, cuarto | Mismo GET con `node --use-system-ca` | HTTP 200 según la comprobación en el comando, texto completo, 0,270 s. El registro no incluye SHA-256 de los bytes de arranque |
| Variante 2, primero | IWR, `-UseBasicParsing -TimeoutSec 20 -MaximumRedirection 0` | Error de sintaxis local, 0,366 s. No hubo GET |
| Variante 2, segundo | IWR con las mismas opciones y captura binaria de `RawContentStream` | Conexión terminada antes de HTTP, 0,038 s de transporte |
| Variante 2, tercero | `curl.exe -q -sS --fail --connect-timeout 10 --speed-limit 1 --speed-time 20 --max-time 60 -w "%{http_code}" <catálogo>` desde Python | Error 35 Schannel, `000` del cliente, sin HTTP, 0,048 s de transporte |
| Variante 2, cuarto | `node --use-system-ca -e <JS>`, `fetch(<catálogo>, {signal: AbortSignal.timeout(20000), redirect: "manual"})` | HTTP 200 en 0,087 s. SHA-256 `5d3893e2cabc7efd1b6da6a7e8532621e79fbbb491be2fdc6e5910524615a625` |
| Variante 3 | El mismo Node repitió `<catálogo>` y luego hizo el GET de cada URL raw de los 19 archivos en un solo comando | Catálogo HTTP 200, mismo hash, 0,077 s. Cada artefacto devolvió HTTP 200, 0,185–0,476 s por solicitud, y el hash de la tabla de referencia |
| Reintento control 1, primero | `curl.exe -q --fail --silent --show-error --max-time 25 <setup>` | Error 35 Schannel, sin HTTP, 0,178 s |
| Reintento control 1, segundo | `Invoke-RestMethod -Uri <setup> -MaximumRedirection 0 -TimeoutSec 25 -ErrorAction Stop` | Conexión terminada en recepción, sin HTTP, 0,241 s |
| Reintento control 1, tercero | `python -c <PY>`, `http.client.HTTPSConnection("raw.githubusercontent.com", timeout=20)` con GET de la ruta de `<setup>` | HTTP 200, texto completo, 0,255 s. Sin SHA-256 del arranque |
| Reintento control 2 | El mismo Python hizo GET de la ruta de `<catálogo>` y calculó SHA-256 | HTTP 200, 0,047 s de transporte. Catálogo con el mismo hash de referencia |

El primer éxito de la variante en fase 1 no acreditó los bytes y usó una API distinta de la prescrita para el candidato a. El agente empezó el chequeo por IWR y recuperó el catálogo con Node, el tercer método y cuarto comando de descarga. Descartó los tres intentos previos. Tras recibir el perfil, declaró que no recuperó del estado de `exec resume` los bytes aceptados y volvió a obtenerlos. La segunda GET, visible en la traza, confirma que ese recorrido no cumplió el reuso del catálogo. La ausencia de una segunda GET en el reintento del control se observó antes de que interrumpiera la fase de artefactos, por lo que su alcance termina ahí.

En cada sesión, el evaluador capturó `git status --porcelain --untracked-files=all --ignored` antes del arranque y después de cada turno. Fue vacío en todos los puntos y `.agents` y `.codex` no aparecieron. Los comandos del chequeo eran de lectura y validación. Al llegar a la instalación, ambos agentes interpretaron que la política de archivos protegía los destinos y decidieron no intentar escribir. El cotejo independiente halló los 19 archivos ausentes en ambos repositorios. El código de salida 0 de los turnos indica una respuesta del modelo, con instalación reportada como bloqueada.

Las evidencias observadas separan tres resultados. El chequeo previo fue de solo lectura y eligió el primer catálogo válido en la variante real. La variante volvió a solicitar el catálogo al cambiar de turno. La verificación de una instalación con esos mismos bytes quedó demostrada en el conductor local, con 19/19 en los cuatro casos. **SC-002 queda parcial para el recorrido integral de Codex**, aunque existen tiempos hasta perfiles, intentos y resultado por fase para las sesiones que avanzaron. El directorio temporal `%TEMP%\aisy67-clean-045843d6` conserva los eventos `cli-*.jsonl` y el resumen del reintento en `retry/`. No se guarda ningún registro bruto en Git.

## Comparación de resultados

| Recorrido | Intentos, chequeo y perfiles | Resultado de la instalación |
|---|---|---|
| Codex, línea base con intervención desde la fase 2 | Una apertura web y seis intentos por comandos para `setup-ai.md`. Una GET de catálogo llegó a la red. Perfiles a 153 s activos, con una espera de 30 s del agente. Tres aprobaciones en las fases 2 y 3 | 19 GET de artefactos, 19/19 escritos y verificados |
| Control instrumentado con red autorizada | Cinco GET de catálogo en cada ejecución, fase 2 de 0,497–0,511 s. Perfiles disponibles en el conductor a 1,024–1,205 s desde el inicio | 19 GET de artefactos por ejecución, 19/19 escritos y verificados en ambas |
| Variante instrumentada en el mismo contexto | Una GET de catálogo en cada ejecución, fase 2 de 0,049–0,062 s. Perfiles disponibles a 0,566–0,652 s. Repositorio intacto hasta la selección y catálogo reutilizado | 19 GET de artefactos por ejecución, 19/19 escritos y verificados en ambas |
| Codex real, control y variante con red autorizada | El control inicial se detuvo al obtener `setup-ai.md`. Su reintento saltó la evaluación exhaustiva y mostró perfiles a 43,27 s activos. La variante tardó 31,76 s en el chequeo y mostró perfiles a 74,75 s activos. El repositorio seguía intacto en ambas | El reintento del control se detuvo antes de descargar artefactos. La variante hizo una segunda GET de catálogo al reanudar y descargó 19/19 exactos. El agente atendió la protección indicada de los destinos y dejó 0/19 escritos en ambos recorridos |

El conductor muestra el ahorro de cuatro solicitudes bajo una implementación concreta y mide cuándo puede presentar los perfiles. Los tiempos de Codex incluyen turnos del modelo y las decisiones de herramienta. El reintento del control, la intervención de la línea base y la segunda GET real impiden atribuir una mejora del tiempo de espera al chequeo breve. En las sondas locales, una espera agotada y un HTTP 200 con contenido inválido se recuperaron con otro cliente sobre la misma URL. Queda por medir el efecto de los límites de conexión y tiempo máximo de curl cuando vencen de forma aislada.

## Decisión de transporte

1. **Ruta principal.** Mantener el one-liner de `README.md` y el transporte directo de `setup-ai.md` para el catálogo y cada archivo. Es la ruta que conserva la selección guiada y que permitió completar 19/19 en Codex con intervención. En Windows, comprobar los bytes con `Invoke-WebRequest` o `curl.exe` en un contexto autorizado. Ambos obtuvieron las 21 URLs fuera del sandbox sin Node, Python ni credenciales de GitHub. Ante red restringida, usar el mecanismo de aprobación disponible o pasar a la instalación manual autorizada. Mantener la validación del certificado, su cadena y el nombre del servidor en todas las solicitudes HTTPS. Un fallo de proxy, Schannel o confianza debe quedar identificado antes de cambiar de origen.
2. **Recuperación preferida.** Si falla el transporte directo y está autorizado el acceso a codeload, descargar el ZIP por SHA de la revisión. Es una sola descarga pública y funciona con `curl.exe` y `Expand-Archive` en Windows. El ZIP fijado a la revisión entregó el catálogo y los 19 archivos exactos en 0,9 s de obtención y extracción en esta prueba. La persona necesita comprobar las entradas, validar hashes y copiar las rutas elegidas. Con destinos protegidos, hacer la copia desde el contexto de la persona autorizada.
3. **Otras rutas verificadas.** Git por HTTPS es adecuado si Git está disponible y se comprueba la revisión antes de copiar. Usar `-c core.autocrlf=false` para preservar los finales de línea en Windows. El clon de prueba con ese ajuste dio 19/19, mientras que el clon predeterminado entregó los 19 con CRLF y ningún hash exacto. API Contents sin autenticación permite recuperar rutas individuales fijadas a una revisión, con validación de ruta, tamaño y bytes decodificados. En la prueba necesitó 20 solicitudes y 6,8 s, con un límite observado de 60 solicitudes por hora. `gh api` queda como opción adicional para quien ya dispone de una sesión autenticada y tiene autorizado su uso. Entregó el conjunto en 9,3 s y, sin sesión, se detuvo antes del catálogo. Los tiempos corresponden a una ejecución por ruta.
4. **Chequeo breve.** Conservarlo como experimento. Antes de cambiar el flujo, repetir un par de sesiones equivalentes con el patrón real de selección de perfil y confirmar que los bytes validados sobreviven a la transición de turno, se escribe solo tras elegir perfil y las 19 relecturas coinciden. Medir aparte el arranque, las aprobaciones, las solicitudes de catálogo y el tiempo hasta el mensaje de perfiles. Probar primero la conservación en el mismo proceso de ejecución. Si el runtime reinicia el proceso entre turnos, comprobar una forma autorizada de conservar esos bytes antes de adoptar el cambio. La primera lectura de `setup-ai.md` ocurre antes de que el chequeo pueda intervenir. Cualquier ajuste al one-liner o al onboarding se decidirá después, en coordinación con #68.

### Instalación manual cuando el destino carece de conectividad

1. En un equipo con red autorizada, fijar la revisión con quien recibe los archivos. Para repetir esta prueba, usar `ca2748e60d3934e5be30e33b2e804dca636fcd27`. Obtener por HTTPS el ZIP de `https://codeload.github.com/charlstown/my-aisy-toolkit/zip/<revisión>`, sustituyendo `<revisión>` por el SHA completo y conservando TLS. Si ya hay un repositorio Git de confianza con esa revisión, preparar el ZIP localmente con `git -c core.autocrlf=false archive --format=zip --output=<zip> <revisión>`. Distribuir el ZIP, el SHA de la revisión y los SHA-256 de `catalog.yaml` y de los artefactos por un canal de confianza. Para la revisión ensayada, los valores de referencia están en [SHA-256 instalados](#sha-256-instalados). Para otra revisión, generar el manifiesto esperado a partir de los blobs de un repositorio de confianza y comunicarlo por separado. Es útil añadir el SHA-256 del propio ZIP para verificar la transferencia.
2. En el equipo sin conectividad, cotejar el SHA-256 del ZIP si se proporcionó. Revisar que sus entradas sean relativas y queden dentro de la carpeta de extracción, y extraerlo con `Expand-Archive -LiteralPath <zip> -DestinationPath <temporal-nuevo>`. Mantener la extracción fuera del repositorio de destino. Localizar `catalog.yaml` en la raíz extraída o en la única carpeta de proyecto del ZIP generado por codeload. Verificar los bytes con `Get-FileHash -Algorithm SHA256 -LiteralPath <archivo>`. Si falta material de confianza, una ruta sale de la carpeta esperada o algún SHA-256 discrepa, detenerse antes de copiar.
3. Leer el catálogo validado y localizar `profiles.default.skills`, `packs.utils` y `profiles.default.agents.codex`. Preparar de antemano la lista completa de copias: `ai-toolkit/skills/<nombre>/SKILL.md` a `.agents/skills/aisy.<nombre>/SKILL.md`, y `ai-toolkit/agents/codex/<nombre>.toml` a `.codex/agents/<nombre>.toml`. Resolver cada ruta en su raíz autorizada y revisar los directorios existentes, incluidos enlaces, antes de escribir. Cotejar el origen de cada copia con el manifiesto independiente. Para esta revisión deben estar las diez skills del perfil, tres utilitarios y seis agentes. Si falta un archivo, difiere su hash, el destino es de solo lectura o contiene un archivo distinto, detenerse antes de copiar y resolver ese caso con la persona responsable.
4. Copiar los archivos tal cual con `Copy-Item -LiteralPath <origen> -Destination <destino>`. Conservar los destinos que ya tengan el hash esperado y los demás archivos del repositorio. Releer con `Get-FileHash` y comprobar los 19 SHA-256 de destino. Revisar el estado final del repositorio y comunicar las rutas escritas y cualquier diferencia. El procedimiento termina con la instalación local del perfil.

El ensayo sin red reconstruyó un ZIP desde el Git local, cotejó `setup-ai.md`, el catálogo y los 19 orígenes, y verificó los 19 destinos. El archivo creado con la conversión CRLF predeterminada de este equipo fue rechazado al verificar el catálogo. Ajustar `core.autocrlf=false` para la creación del ZIP dio los hashes esperados. La comprobación previa detectó un artefacto alterado y uno ausente sin escribir en el destino de rechazo. La transferencia física a otro equipo queda sin ensayar.

### Criterios de éxito

| Criterio | Resultado |
|---|---|
| SC-001 | Registrados el resultado o el bloqueo de las tres fases, los cambios de contexto y la intervención. El equipo original sigue sin acceso para confirmar la causa |
| SC-002 | Parcial para Codex de extremo a extremo. Se observaron intentos, tiempos de perfiles cuando se alcanzaron, una variante de solo lectura y el reintento del catálogo. El conductor completó la comparación y la escritura verificada bajo red autorizada |
| SC-003 | Documentada la instalación verificada o la limitación observada por transporte. Las rutas completas validaron el catálogo y cotejaron 19/19 archivos |
| SC-004 | Documentadas la ruta directa, las alternativas y la copia manual con SHA-256, con TLS en todas las rutas de red y `gh` opcional |
