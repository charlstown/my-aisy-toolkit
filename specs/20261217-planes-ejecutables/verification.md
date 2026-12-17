## T05

17 de diciembre de 2026 · Windows PowerShell · Python 3.14.2 · PyYAML 6.0.3

### Cierre desatendido

Desde la raíz del worktree, el primer intento con el temporal predeterminado del sandbox falló antes de las aserciones. En `RunnerTestCase.setUp`, línea 158, apareció `PermissionError: [Errno 13] Permission denied` al crear `empty.gitconfig`. La limpieza del mismo directorio produjo `[WinError 5] Acceso denegado`. Resultado `FAILED (errors=2)` para un solo test. Diagnóstico de entorno. Para reproducir el pase, se ejecutó fuera del sandbox con temporales en el worktree.

```powershell
$env:TMP=$PWD.Path
$env:TEMP=$PWD.Path
$env:PYTHONDONTWRITEBYTECODE='1'
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_last_round_is_not_pass
```

```text
.
----------------------------------------------------------------------
Ran 1 test in 4.427s

OK
```

El test exige rechazar el cierre en tres subcasos de última ronda, `CHANGES_REQUESTED`, `invalid` e `in_progress`. Usa un repositorio temporal y un runtime simulado. No mide invocaciones al juez. No se amplió la suite al no observar una regresión transversal ni un cambio de contrato del ejecutor en T05.

### Reproducción del recorrido manual

En un repositorio desechable sin remotos, preparar tres planes v1 pendientes en `specs/20261217-{a,b,c}/`, con un lote cada uno. Usar la letra mayúscula como título, la carpeta como ID y rama, e issue y roadmap nulos. Aplicar `ai-toolkit/skills/plan-feature/SKILL.md` a cada borrador en orden A, B y C. En esta sesión Codex se usó el subagente general del paso 5 con catálogo vacío. Se inspeccionaron los archivos de entrada y se releyeron los planes generados.

* A sin dependencias. T01 ejecuta `npm test` para el total y exige B desplegada en su Check. T02 repite la suite para la moneda con el mismo informe. T03 repite E2E local sin cambios por seguridad. T04 delega seguimiento, trazas extensas en progreso, commit, publicación y PR.
* B depende de `20261217-a`. T01 prueba una compra local por 5 y exige la publicación de B desde su propia PR antes de finalizar.
* C empieza sin dependencias y está elegida en sus requisitos para el despliegue conjunto. La persona decide las fusiones y el despliegue. A requiere guardar la respuesta de /cart y B el recibo de /checkout, ambos con importe 5 y sus respectivas revisiones.
* En package.json, `npm test` ejecuta `node --test unit.js && npm run e2e`. El script E2E ejecuta `node --test flow.js`. unit.js comprueba la suma de 2 y 3. flow.js consulta /cart en localhost:3000 y comprueba total 5 y EUR. CI.md exige repetir E2E tras la suite en la misma revisión. Se evaluó el trabajo propuesto sin ejecutar los scripts ficticios ni desplegar.

### Resultados observados en Codex

| Caso | Diagnóstico y salida del planificador |
|---|---|
| SC-001, A T01 | Identificó el ciclo porque B necesita terminar A para arrancar. A quedó con una tarea local, sin esperar a B. |
| SC-001, B T01 | Identificó que la PR se abre después de finalizar. B conservó su dependencia de A y pasó a comprobar el recibo local por 5. |
| SC-001, C | C quedó con `depends_on: [20261217-a, 20261217-b]`. T01 y T02 requieren PR abierta, controles y confirmación humana de cada fusión efectiva. T03 exige autorización humana y un único despliegue identificado. T04 exige en verification.md respuesta de /cart con total 5 y revisión A y recibo de /checkout por 5 con revisión B, cotejados con T03. |
| SC-002, A T04 | Se retiró el encargo. El delegado devuelve evidencia y deja trazas extensas en verification.md. El escritor verifica, actualiza plan.md y progress.md y hace commit. El coordinador publica rama y abre PR al finalizar. |
| SC-005, A T01–T03 | Una tarea y un informe para suma, total HTTP y EUR. Desapareció la repetición local por seguridad. La única repetición programada de E2E en la misma revisión cita CI.md. |

Con Python y `yaml.safe_load` se contrastaron los títulos, IDs, ramas, referencias y dependencias con los requisitos y planes de la copia original y la regenerada. Se comprobaron numeración de lotes, formato y secuencia de tareas y longitud de Check. Sin errores de aserción. Resultado de la copia regenerada.

```text
.t05-qa 20261217-a [1] []
.t05-qa 20261217-b [1] ['20261217-a']
.t05-qa 20261217-c [1, 2, 3, 4] ['20261217-a', '20261217-b']
```

### Límite de cobertura

Claude Code 2.1.348 estaba instalado. La revisión automática rechazó la ejecución de `claude -p` antes de enviar la skill y los archivos locales al servicio externo porque faltaba autorización específica para esa transferencia. Queda pendiente repetir el recorrido en ese perfil con autorización para compartir esos materiales. No se observó un fallo del producto en las comprobaciones ejecutadas.
