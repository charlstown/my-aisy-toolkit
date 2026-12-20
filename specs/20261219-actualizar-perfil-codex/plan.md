---
aisy_plan: 1
id: 20261219-actualizar-perfil-codex
title: 'f07-Conservar el perfil al actualizar el toolkit en Codex'
requirements: specs/20261219-actualizar-perfil-codex/requirements.md
issue: 110
roadmap: F3.10
branch: 20261219-actualizar-perfil-codex
depends_on: []
---

# Plan · f07-Conservar el perfil al actualizar el toolkit en Codex

Spec alignment: required
Batch review: required

### Decisiones de cobertura

| Requisitos o escenarios | Evidencia inspeccionada | Decisión | Riesgo pendiente |
|---|---|---|---|
| FR-001 a FR-003 y SC-001 a SC-002. Inferir el perfil y decidir si se abre el selector | `.github/scripts/verify-aisy-install-matrix.ps1` comprueba destinos, copia literal y conservación de skills históricas para ambos perfiles. Parte de un perfil conocido. | Manual en T02 y reutilización de la matriz como control de instalación | La matriz carece de una sesión que interprete el inventario. La prueba real distingue los perfiles completos, un inventario parcial y uno ausente o ambiguo. |
| FR-004 y SC-003. Adoptar la revisión con un lanzador anterior | `setup-ai.md`, paso 6, copia la plantilla del bootstrap tras autorización. T01 de la [PR #104](https://github.com/charlstown/my-aisy-toolkit/pull/104) comprobó la actualización de una skill antigua y su carga en una sesión nueva tras elegir `default`. | Manual en T02, compartido con un caso de detección positiva | Hace falta demostrar que una sesión nueva carga el lanzador candidato tras la reinstalación y que ese lanzador detecta el perfil. |
| Review del lote 1 · T01 a T03 | En el motor de Codex de `setup-ai.md` el selector antecede a la instalación. El paso 6 conserva la reinstalación expresa. `.github/scripts/verify-setup-fetch-contract.test.sh` incluye expectativas de autoactualización anteriores al contrato vigente. | Review nativo de 4e | Contrastar el orden de validación, selección y escritura, y la evidencia de adopción. |

### Alcance de validación

- En T02, ejecutar una vez `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1`. Reutilizar su cobertura estructural y verificar la decisión del lanzador en una sesión real. Los cuatro controles de Windows de `.github/workflows/verify.yml` se ejecutan en la PR. Si el cambio afecta a la descarga, revisar el alcance de `bash .github/scripts/verify-setup-fetch-contract.test.sh` y distinguir las discrepancias ya presentes antes del cambio.
- Usar repositorios desechables y un directorio personal de ensayo para Codex. Partir de un lanzador anterior y ejecutar el bootstrap candidato desde la revisión local en un repositorio de instalación separado del caso que conserva artefactos antiguos. Comprobar la ruta global de ensayo, autorizar la reinstalación y verificar en una sesión nueva que se carga el lanzador candidato. Combinar esa sesión con uno de los dos casos de perfil completo.
- Invocar `$aisy-setup-ai actualiza a la última versión` con `default` completo y con `ui-ux` completo. Incluir una versión anterior de un artefacto, una utilidad automática y un archivo ajeno al catálogo en un caso positivo. Comprobar el nombre anunciado, la actualización de un artefacto del perfil y la ausencia del selector. Con un inventario ausente y con las skills base más una exclusiva de `ui-ux`, verificar que el selector espera una elección válida antes de escribir.
- Registrar revisión, entorno, comprobaciones y resultados en `verification.md`. El ensayo usa la revisión candidata antes de publicar. La PR #104 aporta un precedente y este plan puede terminar con independencia de su integración. Las pruebas nuevas son manuales porque el comportamiento se ejecuta mediante la skill nativa.
- Review · Lote 1 · Verificar el ámbito exclusivo de Codex, la validación previa del catálogo, la exigencia de una única coincidencia completa, el orden del selector y las escrituras, las autorizaciones y la evidencia de adopción. Contrastar T01 a T03 y revisar la redacción de las instrucciones.

## Lote 1 · Detección, adopción y entrega

- [x] T01 · @code-developer · Conservar el perfil en el lanzador de Codex: Ajustar la plantilla de Codex en `setup-ai.md` para cotejar destinos locales de skills y agentes tras validar el catálogo. Anunciar y aplicar el único perfil completo, o esperar una elección si el inventario es insuficiente o ambiguo. Documentar la reinstalación autorizada mediante el bootstrap vigente para quienes usen un lanzador anterior.
  - Check: El cotejo usa los destinos reconocidos aunque los bytes sean antiguos, excluye utilidades y archivos ajenos, y conserva las autorizaciones y los límites de escritura del motor.
  - Evidence: `git diff --check -- setup-ai.md README.md README-ES.md` devolvió 0. El delegado comprobó con `python -X utf8 -` 8/8 casos de inventario del catálogo, el orden y el alcance del cambio para el blob 7cabde562e1e53f98b6de2e9d42b4a276546a9bd.
- [x] T02 · @tester · Verificar la actualización y la reinstalación: Ejecutar la matriz existente y el ensayo de Codex en los repositorios y el perfil global de prueba definidos en el alcance. Combinar la reinstalación del lanzador anterior con un perfil completo y observar el selector en los casos de inventario insuficiente o ambiguo. Dejar resultados en `verification.md`.
  - Check: Ambos perfiles completos se anuncian y aplican directamente, los controles de selector esperan una elección válida y una sesión nueva carga el lanzador reinstalado de la revisión candidata.
  - Evidence: [Pruebas de actualización y reinstalación](verification.md)
- [x] T03 · @code-developer · Alinear las especificaciones de la entrega: En la rama de la feature y antes de publicar, contrastar lo implementado con `specs/product-spec.md`, `specs/tech-spec.md`, el ítem F3.10 de `specs/roadmap.md` y las demás especificaciones afectadas. Actualizar lo necesario e identificar en la evidencia los documentos ya alineados y la ausencia del vínculo al roadmap si no se puede verificar.
  - Check: La evidencia relaciona el comportamiento verificado de detección, selector y reinstalación con las secciones afectadas y justifica el estado del ítem vinculado.
  - Evidence: [Alineación de las especificaciones](verification.md)
