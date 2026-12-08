# Investigar fallos de descarga durante la instalación inicial

Feature Branch: 002-investigar-fallos-de-descarga-durante-la-instalaci
Source Issue: https://github.com/charlstown/my-aisy-toolkit/issues/67

Created: 2026-12-08

Status: Draft

Input: User description:

> ## Problema
>
> Un usuario no pudo completar la instalación inicial de Codex porque el agente no pudo obtener `catalog.yaml`. Según su informe, no se escribió ningún archivo. Investigar las causas y alternativas de instalación antes de modificar el flujo; no dar por hecho que el repositorio público o la URL estén caídos.
>
> ## Flujo actual
>
> El README pide al agente obtener y seguir `https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/setup-ai.md`. Las instrucciones y el lanzador exigen descargar el catálogo y cada archivo desde `raw.githubusercontent.com`, con métodos alternativos para la misma URL, sin sustituir el origen. El catálogo es necesario para mostrar perfiles y planificar la instalación. Véanse `README.md:43`, `setup-ai.md:3`, `setup-ai.md:41` y `setup-ai.md:51`.
>
> ## Informe original
>
> > I couldn’t complete the Codex setup because the toolkit’s catalog could not be fetched. No files were written.
> > - Web fetch: the catalog URL was inaccessible.
> > - PowerShell: the connection ended unexpectedly.
> > - curl: Windows Schannel reported SEC_E_NO_CREDENTIALS.
> > - Node: certificate verification failed.
> > - Python: the command was unavailable.
>
> El informe no incluye comandos exactos, versiones, configuración de proxy ni certificados; se desconoce la causa raíz en ese equipo.
>
> ## Pruebas iniciales de discovery
>
> En otro equipo Windows (build 26200), con acceso de red permitido, rama `main` en `ca2748e`:
>
> | Prueba | Resultado |
> | --- | --- |
> | Repositorio público y catálogo mediante herramienta web | La página indica Public; la herramienta mostró el catálogo, con posible caché. |
> | curl.exe al catálogo raw | HTTP 200, 2516 bytes. |
> | PowerShell 5.1 Invoke-WebRequest al catálogo raw | HTTP 200. |
> | Python urllib al catálogo raw | HTTP 200, 2516 bytes. |
> | Node 24.13 fetch al catálogo raw | Falló con UNABLE_TO_VERIFY_LEAF_SIGNATURE. |
> | Node 24.13 con --use-system-ca | HTTP 200, 2516 bytes. |
> | curl.exe a la API pública Contents | HTTP 200, respuesta JSON. |
> | curl.exe al ZIP de main | HTTP 200 tras redirección a codeload.github.com. |
> | git 2.52 ls-remote sobre HTTPS | Obtuvo HEAD; no equivale a probar clonación completa. |
> | gh api Contents | Obtuvo el catálogo con gh autenticado; no prueba gh sin autenticar. |
>
> Estas pruebas no reproducen íntegramente el fallo del usuario. La herramienta web que usamos tampoco pudo abrir directamente la API o el enlace github.com/raw; eso es una limitación de esa herramienta, no prueba de que esos endpoints sean inaccesibles. El entorno de ejecución aislado tenía un proxy local bloqueado, por lo que las pruebas de red anteriores se ejecutaron fuera de él; el entorno aislado no representa el equipo del usuario.
>
> ## Discovery pendiente y criterios de aceptación
>
> - [ ] **Separar las pruebas por fase.** Reproducir desde el one-liner del README en Windows y, si es posible, en el entorno afectado. Registrar por separado si (1) el agente logra leer `setup-ai.md` antes de disponer de sus instrucciones de recuperación, (2) obtiene y valida `catalog.yaml` y (3) descarga los artefactos declarados, los instala y verifica el resultado en un repositorio de prueba. Registrar versiones, comandos, URL exactas, códigos HTTP o errores TLS, y configuración relevante de proxy y confianza sin divulgar secretos.
> - [ ] **Comparar un chequeo breve con el flujo actual.** Detectar qué herramientas están disponibles sin escribir en el repositorio de destino. Hacer una descarga de prueba con tiempo de espera acotado y validar el contenido esperado antes de preparar el repositorio. Reutilizar el primer método válido para los artefactos y, si la prueba ya obtuvo un catálogo válido, reutilizar esos mismos bytes. Comparar número de intentos, tiempo hasta mostrar los perfiles y resultado de la instalación. Reservar la evaluación exhaustiva para el discovery y el diagnóstico de fallos.
> - [ ] Comparar acceso al catálogo y a los archivos necesarios con fetch del agente, PowerShell, curl, Node y Git; contemplar ausencia de Python y de gh. Distinguir restricciones de sandbox, proxy, DNS, certificados, revocación y bloqueos por dominio.
> - [ ] Probar alternativas reales de extremo a extremo: Git HTTPS, descarga y extracción del ZIP desde codeload, API Contents y gh cuando esté disponible; comprobar redirecciones, límites de la API y acceso a todos los artefactos, no solo al catálogo.
> - [ ] Evaluar uso de certificados de confianza del sistema y documentación de diagnóstico sin desactivar la verificación TLS.
> - [ ] Recomendar una ruta principal y alternativas con prerrequisitos, compatibilidad y experiencia de usuario, incorporando un procedimiento manual si no hay conectividad. No exigir GitHub CLI como dependencia general.
> - [ ] Documentar resultados y decisión antes de cambiar el instalador o el onboarding.
>
> Como referencia, [Spec Kit separa el chequeo de herramientas](https://github.github.io/spec-kit/overview/core.html#check-installed-tools) de [la preparación del repositorio y la primera invocación](https://github.github.io/spec-kit/quickstart.html). Su chequeo es local. En AIsy, la prueba también debe comprobar la ruta de descarga desde el entorno del agente.
>
> ## Hipótesis y orientación inicial
>
> La visibilidad pública no garantiza acceso desde cualquier proceso o red: sandbox, proxy y confianza TLS pueden variar por herramienta. El éxito de Node con el almacén del sistema sugiere un problema de confianza específico de Node en el equipo de prueba; no demuestra la causa en el equipo original. Evaluar primero Git HTTPS o un ZIP como transporte del conjunto completo, si se comprueba su disponibilidad real; usar gh como opción adicional. La selección final depende del discovery y debe mantener la integridad y verificación de los archivos.

## User Scenarios & Testing (mandatory)

### User Story 1 - Diagnosticar el fallo por fase (Priority: P1)

Como mantenedor, quiero comprobar en el equipo Windows actual la instalación inicial de Codex desde el comando del README e identificar en qué fase ocurre cualquier fallo observado.

Why this priority: El informe original identifica un fallo al obtener el catálogo y no aporta los datos necesarios para determinar la causa.

Independent Test: Ejecutar el flujo publicado en un repositorio de prueba y revisar el registro de las tres fases desde la sesión del agente.

Acceptance Scenarios:

1. Dada una sesión de Codex en Windows, al usar el comando del README, se registra el resultado de leer `setup-ai.md` antes de conocer sus instrucciones, obtener y validar `catalog.yaml`, y descargar, instalar y verificar los artefactos declarados. Si una fase impide continuar, las fases posteriores quedan como no ejecutadas.
2. Dado un intento de descarga fallido, al revisar la evidencia se puede identificar la herramienta, la versión, el comando, la URL, el código HTTP o error TLS y las condiciones pertinentes de la ejecución, sin divulgar secretos. El informe indica qué causas se pudieron discriminar y cuáles siguen abiertas.
3. Dada una prueba en el equipo Windows disponible, al documentar los hallazgos se identifica el entorno de prueba y se deja constancia de que el equipo afectado queda fuera del alcance.

### User Story 2 - Comparar alternativas y decidir cómo continuar (Priority: P2)

Como mantenedor, quiero comparar un chequeo inicial breve y rutas alternativas de descarga con el flujo publicado para recomendar cómo completar la instalación cuando falla el acceso habitual.

Why this priority: La recomendación depende de la evidencia de descarga e instalación y precede a cualquier cambio en el instalador.

Independent Test: Comparar en el mismo escenario de instalación el flujo publicado y el chequeo breve, y seguir el registro de cada transporte hasta la verificación de los archivos en el repositorio de prueba.

Acceptance Scenarios:

1. Dado un repositorio de prueba sin preparar, al evaluar el chequeo breve, este detecta las herramientas disponibles, obtiene y valida una muestra con límites de red por solicitud y termina sin escribir en el repositorio. La instalación posterior reutiliza el primer método válido y los mismos bytes del catálogo si la muestra fue un catálogo válido.
2. Dado un transporte alternativo, al evaluarlo se verifica si obtiene el catálogo y todos los artefactos requeridos para completar y comprobar la instalación. El registro identifica cualquier redirección, límite de API o requisito de autenticación observado que afecte al resultado.
3. Dados los resultados comparativos, al finalizar la investigación se documentan una ruta principal, alternativas y un procedimiento manual para falta de conectividad, junto con sus prerrequisitos y limitaciones.

## Edge Cases

- Si el agente no puede leer `setup-ai.md`, ¿qué opciones de recuperación tiene disponibles antes de conocer las instrucciones del archivo?
- Si una URL devuelve una respuesta HTTP satisfactoria con contenido inválido o incompleto, el chequeo debe descartar el resultado y registrar el motivo.
- Si una herramienta funciona fuera del sandbox y falla dentro, se registran ambos contextos de ejecución y la evidencia disponible sobre la diferencia.
- Si Python o GitHub CLI no están disponibles, se registra su ausencia y se evalúan las rutas que pueden ejecutarse en ese entorno.
- Si un método recupera el catálogo pero falla con un artefacto declarado, se registra la fase y el archivo afectados y el resultado de extremo a extremo queda incompleto.

## Requirements (mandatory)

### Functional Requirements

- FR-001: El discovery debe comprobar en el equipo Windows actual el recorrido publicado para Codex. Debe documentar por separado la lectura inicial de `setup-ai.md`, la descarga y validación de `catalog.yaml` y la descarga, instalación y verificación de artefactos en un repositorio de prueba.
- FR-002: El discovery debe registrar versiones, comandos, URLs exactas, respuestas HTTP o errores de transporte y condiciones pertinentes de proxy y confianza sin exponer secretos. Debe distinguir, cuando la evidencia lo permita, restricciones del sandbox, proxy, DNS, confianza TLS, revocación y bloqueos por dominio.
- FR-003: La comparación debe incluir un chequeo previo de solo lectura para el repositorio de destino. El flujo empieza con el one-liner del README, y el agente sigue una secuencia breve y explícita con las herramientas ya disponibles. La secuencia debe indicar qué comprobar y cómo validar el contenido de una descarga de prueba. El agente registra los resultados observados. El usuario puede iniciar el flujo sin descargar archivos manualmente ni instalar herramientas adicionales. En la instalación de prueba, se debe reutilizar el primer método válido para los artefactos y conservar los bytes del catálogo si ya se obtuvo y validó durante el chequeo. La evaluación exhaustiva se reserva para la investigación y el diagnóstico de fallos.
- FR-004: El discovery debe comparar el acceso al catálogo y a los artefactos, dando prioridad a las herramientas disponibles de serie en un equipo Windows estándar y comprobando cuáles están accesibles para el agente. Debe considerar el fetch del agente, PowerShell, curl, Node y Git según disponibilidad. Debe probar Git HTTPS, descarga y extracción del ZIP de codeload, API Contents y GitHub CLI cuando esté disponible, desde la obtención de archivos hasta la verificación de una instalación de prueba. Debe considerar redirecciones, límites de la API, autenticación e integridad de archivos, además de los entornos sin Python o GitHub CLI.
- FR-005: El discovery debe evaluar el uso del almacén de certificados de confianza del sistema y documentar opciones de diagnóstico que mantengan activa la verificación TLS.
- FR-006: El informe debe comparar el flujo actual y el chequeo breve por número de intentos, tiempo hasta mostrar perfiles y resultado final de instalación. La duración total del chequeo se registra como métrica de comparación. Los límites se aplican a las solicitudes de red individuales.
- FR-007: El informe debe documentar resultados y decisión antes de modificar el instalador o el onboarding. Debe recomendar una ruta principal y alternativas con sus prerrequisitos, compatibilidad y experiencia de uso, además de un procedimiento manual para falta de conectividad. GitHub CLI debe quedar como opción adicional.
- FR-008: El chequeo debe acotar las solicitudes de red con los controles de la herramienta utilizada. Se usarán límites de conexión o falta de progreso cuando la herramienta los ofrezca, con valores ajustados durante las pruebas. Si vence una solicitud, el agente registra el intento y su resultado, conserva lo ya validado y, si hay otro método compatible, lo prueba para esa misma URL. En la lectura inicial de `setup-ai.md` se registran por separado los controles disponibles en la sesión.

### Key Entities

- Intento de descarga. Registro de fase, entorno, herramienta y versión, comando, URL, respuesta, resultado y evidencia de diagnóstico sin secretos.
- Resultado de instalación de prueba. Relaciona el transporte y el perfil seleccionado con el catálogo validado, los artefactos obtenidos, las verificaciones y los resultados de la comparación.

## Success Criteria (mandatory)

### Measurable Outcomes

- SC-001: El informe consigna un resultado o un motivo de bloqueo para cada una de las tres fases del flujo y distingue el entorno original de los entornos de prueba.
- SC-002: La comparación registra, para ambos recorridos, el número de intentos, el tiempo hasta mostrar perfiles cuando se alcancen y el resultado de la instalación. En el recorrido con chequeo breve se mide su duración total y se comprueba que la fase previa no escribe en el repositorio.
- SC-003: Cada transporte candidato tiene un resultado de extremo a extremo o una limitación constatada. Los resultados satisfactorios incluyen la validación del catálogo y la verificación de todos los artefactos requeridos en el perfil de prueba.
- SC-004: La recomendación documentada identifica la ruta principal, sus alternativas y el procedimiento manual, con evidencia de compatibilidad y prerrequisitos. Las rutas recomendadas mantienen la verificación TLS y GitHub CLI es opcional.

## Assumptions

- El trabajo de este issue entrega evidencia y una decisión sobre el flujo. Un cambio posterior al instalador o al onboarding depende de ese resultado.
- Los resultados iniciales corresponden a otro equipo Windows y a accesos concretos. El éxito de Node con el almacén del sistema en ese equipo es una pista para el diagnóstico. El equipo afectado no está accesible y el incidente original queda sin reproducir. Las pruebas se harán en el equipo Windows actual a partir del informe disponible.
- El flujo publicado se usa como referencia de comparación. Las rutas alternativas se evalúan experimentalmente en un repositorio de prueba. Todas las comparaciones usan solo el perfil `default`, con los utilitarios declarados en `packs.utils`.

## Existing Behavior & Coverage

- Change boundary: El README inicia la instalación pidiendo al agente que lea `setup-ai.md`. El arranque y los pasos 2 y 3 de ese archivo evalúan métodos compatibles para las URLs exactas de `raw.githubusercontent.com`, validan el catálogo antes de mostrar los perfiles y recuperan los artefactos declarados. `specs/tech-spec.md` documenta el transporte directo y la verificación manual en un repositorio de prueba. Este issue especifica una investigación por fases y la evaluación de variantes de ese recorrido.
- Related coverage: `.github/scripts/verify-setup-fetch-contract.test.sh` contiene aserciones estáticas sobre recuperación en el arranque, la descarga del catálogo y de los artefactos, y las plantillas Claude y Codex. Las expectativas de prioridad del fetch nativo y de autoactualización de los lanzadores difieren de las instrucciones actuales de `setup-ai.md`.
- Inspection limits: Se revisaron las instrucciones y las aserciones. Quedan sin verificar la ejecución del script, la conectividad real y la instalación de extremo a extremo desde el runtime de Codex.
