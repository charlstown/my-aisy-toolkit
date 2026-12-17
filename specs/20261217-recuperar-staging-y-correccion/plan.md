---
aisy_plan: 1
id: 20261217-recuperar-staging-y-correccion
title: 'Recuperar fallos de staging y correcciones pendientes del juez'
requirements: specs/20261217-recuperar-staging-y-correccion/requirements.md
issue: 88
roadmap: F3.4
branch: 20261217-recuperar-staging-y-correccion
depends_on: []
---

# Plan · Recuperar fallos de staging y correcciones pendientes del juez

### Decisiones de cobertura

| Grupo | Evidencia actual | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001 a FR-003, SC-001 y SC-003 | El paso 4d de `ai-toolkit/skills/implement-feature/SKILL.md` detiene cualquier fallo de staging. Sin prueba interactiva localizada. | Manual | Repetir un comando denegado, agotar el límite entre sesiones o registrar contenido distinto. |
| FR-004 a FR-007, SC-002 | Los pasos 4 y 4e recuperan resultados con el plan modificado o correcciones ya confirmadas. Falta cobertura del intervalo entre la aprobación y la verificación del commit. | Manual | Perder la atribución, duplicar el trabajo o ignorar un fallo de hook. |
| FR-007, salida desatendida | `tools/unattended/test_aisy_unattended.py`, `ValidFinalResultTests.test_blocked_exits_3_reports_reason_and_stops` comprueba código 3, motivo visible y un solo lanzamiento. | Reuse | Protege la reacción del ejecutor al bloqueo. El reintento interactivo queda fuera de esta prueba. |
| Contrato del escritor y compatibilidad | Pasos 2b, 4d y 4e y protocolo desatendido de la skill. | Review | El juez nativo del lote cotejará los permisos, comandos, hooks y salida, la conservación de evidencias y la coherencia con ADR-013 y ADR-015. |

### Alcance de validación

Probar las instrucciones modificadas con un plan de muestra en un worktree desechable y Git real. Para aislar la escritura, usar un fallo transitorio controlado del sistema de archivos o un inyector temporal que interrumpa una escritura de Git. Registrar la causa observada y el comando autorizado. Si el entorno impide reproducir un caso, identificar el límite y dejar pendiente su comprobación. El texto `Permission denied` aislado no acredita transitoriedad.

Comparar la instantánea aprobada y el estado tras cada recorrido con `git status --porcelain=v1 -uall`, `git ls-files --stage`, `git diff --raw --no-abbrev`, las huellas de los archivos y `git log --format="%H %P %T %s"`. Contrastar el historial con los despachos y el informe de la ronda. La recuperación puede ir seguida de una revisión ordinaria cuando corresponda.

La lógica reside en las instrucciones compartidas. Las comprobaciones manuales ejercitan el comportamiento del escritor y evitan fijar el texto de la skill en pruebas. Ampliar a `python -m unittest discover -s tools/unattended` si cambia el contrato del ejecutor o aparece una regresión relacionada. Mantener los controles de `.github/workflows/verify.yml` para observabilidad, matriz de instalación y prefijos en CI, sin repetirlos por tarea.

Batch review: required

## Lote 1 · Registro interactivo y recuperación verificable

- [x] T01 · @code-developer · Acotar el reintento de staging por resultado aprobado: En los pasos 2b y 4d de la skill compartida, exigir prueba de ejecución de Git y E/S transitoria. Persistir atómicamente por copia y resultado el intento antes de lanzarlo y su desenlace. Permitir repetir una vez el comando autorizado idéntico tras cotejar rama, base, rutas, blobs, modos, bajas e índice previo o parcial aprobado. Aplicar FR-003 ante divergencias, denegación, incertidumbre o segundo fallo.
  - Check: El presupuesto sobrevive a la sesión. Se conservan el árbol validado, los hooks y la verificación posterior de padre, árbol, asunto, índice y archivos. Los comandos desatendidos mantienen su protocolo.
  - Evidence: [T01, dos intentos idénticos y un commit](verification.md)
- [x] T02 · @code-developer · Recuperar el hallazgo antes de despachar y conciliar el historial: Integrar en los pasos 4 y 4e la evidencia de FR-004 en el directorio obtenido con git rev-parse --absolute-git-dir antes del staging. Priorizar su cotejo con el informe confirmado y el historial antes de la parada genérica por plan intacto. Resolver primero cualquier intento de commit, reutilizar el índice aprobado y retirar el registro solo tras verificar el commit. Actualizar Error Handling, ADR-013 y ADR-015 en specs/tech-spec.md.
  - Check: La corrección conserva el asunto del hallazgo y excluye plan.md y progress.md. Una atribución ambigua, fallo de hook o resultado incierto conserva el estado para revisión. La recuperación respeta los intentos consumidos y la ronda original.
  - Evidence: [T02, tres recuperaciones y cuatro paradas con Git real](verification.md)
- [x] T03 · @tester · Contrastar reintento y paradas en una copia desechable: Ejercitar el flujo interactivo con un fallo transitorio y un índice parcial aprobado. Verificar dos invocaciones idénticas y un único commit correcto. En recorridos separados comprobar denegación del entorno, diagnóstico genérico, fallo persistente al reanudar, conflicto, cambio concurrente y entrada del índice divergente. Usar una variación por causa y comparar el estado al detectar el fallo con el estado de salida.
  - Check: Cada parada identifica el motivo y conserva archivos, índice e historial. Reabrir tras el segundo fallo no habilita otro intento.
  - Evidence: [T03, reintento con índice parcial y seis paradas verificadas](verification.md)
- [x] T04 · @tester · Comprobar la continuidad de la corrección y el límite desatendido: Interrumpir una corrección verificada con plan intacto antes del staging, con el árbol ya preparado y tras crear el commit. Reanudar en otra sesión desde cada corte. Contrastar con un hallazgo ambiguo, un hook que rechaza y un historial incierto. Ejecutar python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_blocked_exits_3_reports_reason_and_stops.
  - Check: Un solo commit por hallazgo, sin repetir staging completo, encargo ni ronda por recuperación. Los casos dudosos conservan la evidencia y solicitan revisión. Confirmar que el selector ejecuta la prueba prevista y que pasa.
  - Evidence: [T04, seis recorridos de corrección y una prueba desatendida superada](verification.md)
