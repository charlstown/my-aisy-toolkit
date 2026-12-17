---
aisy_plan: 1
id: 20261217-planes-ejecutables
title: 'Planes ejecutables con una sola revisión inicial por lote'
requirements: specs/20261217-planes-ejecutables/requirements.md
issue: 92
roadmap: F3.2
branch: 20261217-planes-ejecutables
depends_on: []
---

# Plan · Planes ejecutables con una sola revisión inicial por lote

### Decisiones de cobertura

| Resultado | Evidencia actual | Decisión | Riesgo pendiente |
|---|---|---|---|
| SC-001, SC-002 y SC-005 | El paso 5a de `plan-feature` comprueba formato y cobertura. Sin prueba directa de viabilidad localizada. | Manual | Un plan sintácticamente válido puede bloquear su entrega, delegar actos reservados o duplicar trabajo. |
| SC-003, cierre desatendido | `tools/unattended/test_aisy_unattended.py`, `UnverifiedDoneTests.test_last_round_is_not_pass`, rechaza el cierre con cambios pendientes, respuesta inválida o revisión en curso. | Reuse | Protege la aceptación final del ejecutor desatendido. |
| SC-003, despacho y respuesta | El paso 4e de `implement-feature` interpreta el informe nativo. La prueba anterior desconoce el número de invocaciones y las correcciones. | Manual | Observar el ciclo real en Codex. |
| SC-004 | `clarify` protege tareas iniciadas. Sin prueba localizada de alternativas incompatibles tras migrar. | Manual | Verificar elección, autorización y reanudación sobre copias independientes. |
| Ejemplos y alcance del dictamen | `ai-toolkit/README.md` asigna la revisión a una tarea ordinaria. | Review | El juez del lote comprobará que los ejemplos sean ejecutables y que cada dictamen extra responda a una decisión exigida por una política o requisito. |

### Alcance de validación

Probar las skills compartidas modificadas en repositorios desechables con publicación deshabilitada. Observar los planes, despachos, cambios y veredictos efectivos. Son instrucciones interpretadas por agentes, por lo que se eligen recorridos manuales frente a pruebas de coincidencia textual. Indicar cualquier perfil inaccesible y los resultados pendientes. El escritor puede conservar evidencia extensa en `verification.md`.

Ejecutar el selector de T05 desde la raíz. Ampliar a `python -m unittest discover -s tools/unattended` si cambia el contrato consumido por el ejecutor o aparece una regresión transversal. Mantener los controles de `.github/workflows/verify.yml` de observabilidad, matriz de instalación y prefijos en CI. Repetir una comprobación superada solo ante un cambio relevante, un riesgo concreto o un control obligatorio.

El usuario ha limitado T07 a Codex para esta entrega. Claude Code queda pendiente de verificación con [seguimiento en el issue 90](https://github.com/charlstown/my-aisy-toolkit/issues/90#issuecomment-7799782727).

Batch review: required

## Lote 1 · Planificación y ejecución compatibles

- [x] T01 · @code-developer · Validar la viabilidad de las entregas y los encargos: En `ai-toolkit/skills/plan-feature/SKILL.md`, incorporar al encargo del planificador y al paso 5a el contraste de tareas y comprobaciones con dependencias y fases de entrega. Diagnosticar esperas imposibles, proponer un único responsable posterior con IDs verificados y mantener las aprobaciones humanas. Reasignar operaciones reservadas, agrupar por resultado verificable y justificar repeticiones de E2E.
  - Check: El diagnóstico identifica tarea, causa, responsable y momento de corrección. Si falta responsable o hay varios, queda pendiente la elección humana sin bloquear el cierre de los planes previos.
  - Evidence: git diff --check y validación Python del YAML, catálogo y estructura Markdown de plan-feature superados.
- [x] T02 · @code-developer · Proteger elecciones y planes iniciados: Coordinar `plan-feature`, `clarify` e `implement-feature` en `ai-toolkit/skills/`. Documentar alternativas en `design.md` y planificar solo la elegida. Separar migración de simplificación autorizada, conservar datos protegidos y exigir motivo y permiso para descartar. Detener el plan al alcanzar la incompatibilidad, pedir la decisión en interactivo y bloquear en desatendido.
  - Check: El trabajo independiente anterior puede acabar en orden. Los demás planes solo dependen de sus IDs explícitos. Ninguna reanudación ejecuta ambas ramas.
  - Evidence: git diff --check y comprobaciones Python de cabeceras YAML, referencias del catálogo y bloques Markdown de las tres skills sin errores.
- [x] T03 · @code-developer · Integrar los criterios del lote en la revisión nativa: En las skills compartidas de planificación e implementación, incorporar los criterios al encargo nativo del paso 4e y detectar tareas que lo dupliquen. Conservar el protocolo de resultados ordinarios, el tratamiento de VERDICT y las rondas tras correcciones. Delimitar las revisiones adicionales por requisito o política, decisión, criterios y efecto del dictamen.
  - Check: Un lote ordinario tiene una única revisión inicial. Una respuesta inválida impide aprobar y los hallazgos accionables activan correcciones.
  - Evidence: python -B - validó cabeceras YAML, bloques Markdown y referencias del catálogo en plan-feature e implement-feature.
- [x] T04 · @code-developer · Alinear ejemplos y contratos de referencia: Actualizar el ejemplo de `ai-toolkit/README.md`, Interfaces de `specs/product-spec.md` y ADR-011, ADR-012, ADR-014 y ADR-015 de `specs/tech-spec.md` con las reglas de viabilidad, responsabilidades, migración y revisión de T01 a T03.
  - Check: Los ejemplos distinguen código terminado, PR abierta, integración y servicio verificado, con criterios de revisión integrados en el lote.
  - Evidence: git diff --check → 0. Python comprobó las cuatro tareas del ejemplo, sus registros y contadores JSONL y la revisión sin tarea @judge.
- [x] T05 · @tester · Validar entregas, asignaciones y cierre desatendido: Ejecutar `python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_last_round_is_not_pass`. Usar la skill de planificación con B dependiente de A mientras A espera B desplegada y con otra tarea que espera su propia publicación. Corregir el ejemplo con una entrega C posterior. Probar encargos de seguimiento, commit y publicación, trabajo agrupable y una suite que ya incluye E2E.
  - Check: El selector pasa. Se señalan ambas esperas y se reasignan los encargos. C conserva autorizaciones y evidencias de A y B. La agrupación mantiene cobertura y toda repetición de E2E queda motivada.
  - Evidence: [Selector y comprobaciones en Codex](verification.md#t05)
- [x] T06 · @tester · Comprobar migración y selección exclusiva: Migrar con autorización un plan iniciado con dos opciones pendientes. Comparar IDs, orden, estados y evidencias. Reanudar con una decisión pendiente en interactivo y desatendido. En copias separadas elegir adoptar o retirar, autorizar el descarte motivado de la otra opción y observar los despachos.
  - Check: La migración solo diagnostica la incompatibilidad. El trabajo anterior avanza hasta la decisión. Sin elección se pregunta o bloquea y con elección se ejecuta únicamente la rama escogida.
  - Evidence: [Migración y cuatro escenarios de reanudación](verification.md#t06)
- [blocked] T07 · @tester · Observar el ciclo nativo en Codex: En Codex ejecutar un lote mínimo con la skill modificada. Contar despachos iniciales y observar PASS, CHANGES_REQUESTED accionable y respuesta inválida en ejecuciones aisladas. Para la respuesta inválida, introducir un informe incompleto en el punto de recepción del ejecutor real. Contrastar el historial de rondas con el resultado observado.
  - Check: Codex invoca al juez una vez al inicio, aprueba con PASS, corrige y vuelve a revisar ante hallazgos, y registra la respuesta inválida sin conceder aprobación.
  - Reason: Falta autorización para probar en Claude Code la skill de implementación y el juez con datos ficticios. Codex superó los tres escenarios (verification.md#t07-reintento-codex-con-git-real).
