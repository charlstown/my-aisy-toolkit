# Plan 009 · Vía rápida para fixes pequeños

Feature Branch: 009-via-rapida-para-fixes-pequenos

Depende de: ninguna.

Requisitos en [requirements.md](requirements.md). Actualizar la base del worktree existente a la rama de integración vigente antes de implementar. La rama de planificación antecede a la PR #71. Este plan usa el formato vigente. Si el contrato 004 ya rige al ejecutarlo, migrarlo explícitamente en la misma rama y conservar las referencias Txx.

## Alcance y decisiones

- **Entrada pública independiente.** Una fuente en `ai-toolkit/skills/quick-fix/SKILL.md` acepta una descripción directa o un issue existente. La ruta corta comparte catálogo con el flujo completo y no introduce una variante por runtime.
- **Decisión por impacto.** El alcance se comprueba con la reproducción, durante la investigación y antes de entregar. Un cambio de arquitectura, contratos públicos, datos o permisos conserva el trabajo y se deriva al flujo completo.
- **Entrega con evidencia.** La rama de trabajo y la evidencia de reproducción y verificación son obligatorias. La política anfitriona gobierna worktree, PR e issue. En este repositorio el fix a `main` requiere una PR con `fix:` y el issue asociado se gestiona después de integrar.

## Lote 1 · Skill y distribución

- [x] @code-developer · T01 Implementar la vía rápida en la skill compartida: Aceptar descripción o issue, verificar que el fallo sea reproducible y el arreglo acotado, trabajar en una rama y registrar reproducción, verificación y resultado para la entrega. Si crece el impacto, conservar el trabajo y transferirlo al flujo completo. Aplicar política de PR, issue y cierre sin saltar comprobaciones del repositorio.
  - Evidence: Skill en ai-toolkit/skills/quick-fix/SKILL.md. Contrato estático verificado y verify-aisy-prefix.ps1 con salida 0.
- [x] @code-developer · T02 Registrar y documentar la nueva entrada: Añadir la misma ruta de quick-fix a default y ui-ux, verificar utils y los destinos instalados de ambos agentes, y actualizar README.md, README-ES.md y el índice de ai-toolkit/README.md. Obtener los recuentos presentados del catálogo resultante y mostrar las formas de invocación por runtime.
  - Evidence: Catálogo y README validados: 15 skills únicas, 10 default y 12 ui-ux. YAML y git diff --check correctos.

## Lote 2 · Verificación y revisión

- [x] @tester · T03 Validar la entrega y el descarte de la vía rápida: En un repo desechable recorrer la vía corta con una descripción directa y probar en el otro runtime el traspaso al flujo completo desde un issue de prueba. Verificar por separado el estado del issue asociado antes y después de integrar un fix de prueba. Ejecutar una vez los checks de catálogo y confirmar rama, evidencia y el título de la PR a main.
  - Evidence: verify-aisy-install-matrix.ps1 (59 instalaciones) y verify-aisy-prefix.ps1 (15 skills) con salida OK. quick-fix figura en default y ui-ux. En Claude Code, la vía corta trabajó en la rama fix/subtract-difference sin requirements.md ni plan.md, registró la reproducción (exit 1) y la verificación (exit 0) y propuso la PR "fix: compute difference in subtract". El escenario de ampliación desde un issue local se detuvo sin editar y derivó a aisy-specify-feature.
  - Pendiente: el traspaso en Codex CLI no se ejecutó por cuota agotada; se probó solo en Claude Code. Falta observar la conservación del diff cuando el alcance crece a mitad de la investigación. El estado de un issue real antes y después de integrar no se observó porque no había issue de pruebas; solo se comprobó que el SKILL.md lo instruye.
- [x] @judge · T04 Revisar la delimitación del flujo y los README: Contrastar la regla de impacto, las operaciones de entrega según política y el punto de cierre del issue con los requisitos. Comparar ambos README con el cómputo de rutas únicas y revisar que las instrucciones de cada runtime señalan la misma skill compartida.
  - Evidence: Veredicto PASS en revisión estática. La regla de impacto, la entrega según política y el cierre del issue tras integrar cumplen FR-001, FR-002 y FR-003. Los tres README coinciden con el catálogo (15 rutas únicas, 10 default, 12 ui-ux, 3 utils). /aisy-quick-fix y $aisy-quick-fix apuntan a la misma fuente. Hay mejoras no bloqueantes: alinear el fallback de preguntas de Codex con el texto común y conservar el trabajo con un commit al derivar.

## Decisiones de cobertura

| Grupo de requisitos | Evidencia existente | Decisión | Riesgo a cubrir |
|---|---|---|---|
| FR-001 y SC-001, elegibilidad y cambio de alcance | `new-issue/SKILL.md` investiga bugs y propone `specify-feature`. El flujo habitual exige requisitos y plan. La CI carece de pruebas de ejecución de la vía corta. | Manual | Una sesión real debe poder entregar un arreglo localizado sin crear `requirements.md` y `plan.md` como prerrequisitos. El escenario de ampliación verifica que el diff previo se conserva y que la vía corta se detiene. |
| FR-002 y SC-002, entrega según política | `pr-title-check.yml` exige un prefijo permitido para toda PR. `AGENTS.md` requiere PR para cualquier cambio en `main`. El check de prefijos admite varios valores válidos y por sí solo no distingue un fix de otro cambio. | Reusar más manual | Verificar `fix:` en la salida destinada a `main`, la rama y evidencia que acompaña a la corrección. En el repo de pruebas observar que el issue asociado sigue abierto antes de integrar y que su cierre se gestiona según la política del repo una vez integrado. |
| FR-003, catálogo, destino y documentación | `verify-aisy-install-matrix.ps1` copia los artefactos declarados de `default`, `ui-ux` y `utils`, comprueba hashes y conserva una skill histórica. `verify-aisy-prefix.ps1` detecta invocaciones públicas sin prefijo. | Reusar más revisión | Confirmar que ambos perfiles declaran la nueva ruta y que los README muestran la instalación, invocación y total resultantes. Los checks existentes cubren la copia y el prefijo. |

## Alcance de validación

En T03 ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-install-matrix.ps1` y `powershell -NoProfile -ExecutionPolicy Bypass -File .github/scripts/verify-aisy-prefix.ps1` una vez tras el cambio del catálogo, o aprovechar sus resultados en la CI de la PR. Revisar las dos listas de perfil en `catalog.yaml`. Usar `git branch --show-current`, `git diff` y el resumen de entrega para comprobar rama, cambios conservados y evidencia. Si no se dispone de un issue de pruebas, dejar esa verificación como pendiente y registrar el motivo con el runtime probado.

La parte automatizada reutiliza los checks existentes. La comprobación de la skill se realiza en sesiones de agente. Mantener el control obligatorio de título y los checks de `verify.yml`. Ampliar la regresión local si aparecen cambios en la instalación o el flujo largo.
