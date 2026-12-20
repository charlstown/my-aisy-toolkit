# Progreso

Plan: 20261219-actualizar-perfil-codex

## Tareas

### T01

Estado: x
Resumen: El lanzador de Codex coteja destinos al actualizar y las dos guías explican la reinstalación autorizada.
Evidencia: [T01](plan.md)

### T02

Estado: x
Resumen: La matriz verificó 59 instalaciones. Codex conservó ambos perfiles completos y esperó en los dos controles. El anuncio de ui-ux varió entre sesiones.
Evidencia: [Pruebas de actualización y reinstalación](verification.md)

### T03

Estado: x
Resumen: Producto y técnica describen la selección y la reinstalación. UI y guías ya estaban alineadas. F3.10 se registró como completada.
Evidencia: [Alineación de las especificaciones](verification.md)

## Lotes

### Lote 1

Tareas: T01, T02, T03
Base: 7ca6bed8246bba086c8ba9f220805ea8fd9e0337
Ciclo: 1
Estado: pending

#### Ronda 1

Punta: e33c460576a3515ee32d31cf556ec03040ccabe2
Requisitos: f881f0ba083a905c7bae89c906150b720eedef4c
Resultado: CHANGES_REQUESTED

1. T01 y T02 — `setup-ai.md:196` y `specs/20261219-actualizar-perfil-codex/verification.md:26`. En una ejecución, Codex escribió la actualización de `ui-ux` y solo identificó el perfil en el resumen final. El escenario 1 y FR-002 requieren anunciarlo al detectar la coincidencia y continuar con la actualización. Exigir un mensaje visible con el nombre del perfil antes de empezar a aplicar cambios, sin esperar al informe final. Repetir ambos casos positivos con la plantilla corregida y registrar el estado de los archivos cuando se emite el anuncio.
2. T01 a T03 — `setup-ai.md:190,197`, `specs/tech-spec.md:104` y `verification.md:38`. El selector exige un número, mientras que la instrucción general invita a responder con palabras propias. En ambos controles faltó esa invitación. Hacerla explícita en la pregunta y en cada reintento, aceptar una respuesta libre que identifique inequívocamente una opción mostrada y volver a preguntar si falta o resulta ambigua. Conservar la espera sin escrituras. Alinear la especificación técnica y verificar una elección por nombre y otra numérica tras una respuesta inválida.

Actualizar la evidencia y la justificación de F3.10 tras repetir las pruebas corregidas.

#### Ronda 2

Punta: f9f655b5d3a7598687145338914004c124b8d1e7
Requisitos: f881f0ba083a905c7bae89c906150b720eedef4c
Resultado: in_progress
