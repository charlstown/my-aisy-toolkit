# Verificación

## T08

El ensayo se realizó con Git 2.52.0.windows.1 y el tablero real de aisy-tasker en un pane desechable de Herdr. Las ramas y la fusión de prueba se publicaron únicamente en un remoto Git local.

### Selección y generación

- Se crearon tres proyectos independientes. `empty` tenía cero archivos `specs/*/requirements.md`, `delivery` tenía exclusivamente `specs/20261217-acceso/requirements.md` y carecía inicialmente de `plan.md`, y `multiple` tenía los requisitos de Acceso e Informes. La ruta explícita a `specs/20261217-informes/requirements.md` existía en el proyecto con varios candidatos. La enumeración con `Path.glob('*/requirements.md')` y las aserciones de cardinalidad salieron con código 0.
- Se contrastaron esos casos con el paso 1 de la skill. El paso usa el candidato único sin pregunta, pide una selección con varios, deja actuar primero a una ruta explícita y termina sin candidatos. El paso 1 de `implement-feature` aplica una selección equivalente a los planes ofrecidos y continúa con las comprobaciones posteriores.
- Se intentó invocar la skill con `codex exec --ignore-user-config --ephemeral -s workspace-write` y también con la configuración de aprobación `approval_policy="never"` dentro del mismo sandbox. Codex rechazó incluso los comandos locales de descubrimiento con `blocked by policy`; sus respuestas quedaron en `uno-final.txt`, `varios-final.txt` y `cero-final.txt` dentro del directorio temporal. Como alternativa se intentó `claude --print --bare` con herramientas nativas de archivos y el CLI devolvió `Not logged in` en los tres casos. La ausencia de pregunta y la generación automática quedan cubiertas por inspección del contrato y el fixture, no por una ejecución completa de esos CLIs.
- El plan de Acceso del ensayo declara `Spec alignment: required` y contiene una última tarea de alineación que contrasta el producto, la técnica y el roadmap. Es un fixture construido siguiendo las reglas de la skill. En una segunda escritura del fixture se cambió el título de una tarea de Acceso y se afirmó que `id`, `title`, `branch` y `depends_on` seguían idénticos. Esta escritura modela la regeneración. No se atribuye al planificador.

### Tablero real

Se abrió un pane desechable que ejecutó `aisy-tasker.exe (binario de desarrollo)` con `HERDR_PLUGIN_CONTEXT_JSON` apuntando a `multiple` y un directorio de estado en el fixture. En el pane de ensayo, dos pulsaciones `g` llevaron a la agrupación `Feature`. `herdr pane read --source visible` mostró `f01-Acceso` con dos tareas, `f02-Informes` con dos tareas y `Histórico` sin prefijo con una tarea. Se comprobó un total de cinco tareas.

Tras la segunda escritura del fixture se cerró y volvió a abrir el proceso del tablero. La pantalla mostró de nuevo los tres grupos y el mismo total. Solo el grupo `f01-Acceso` mostró el texto nuevo `T01 Crear la salida regenerada`. Las capturas de texto son `board-before.txt` y `board-after.txt` en el directorio temporal. Se cerró el pane de ensayo al terminar.

Extracto de la pantalla después de reabrir, con el espaciado reducido:

```text
Group: Feature
Total progress 0/5
Histórico 0/1
f01-Acceso 0/2
T01 Crear la salida regenerada
f02-Informes 0/2
```

### Entrega y punto de partida para T09

Directorio temporal de este ensayo: `%TEMP%/aisy-t08-ud4emg0e`. Se conservan `delivery` (checkout de integración), `feature-worktree` (rama `20261217-acceso`), `origin.git` (remoto bare local) y `fixture-commits.txt`. T09 puede partir de `delivery` y su rama `main` y usar los clones o ramas temporales necesarios para aislar las decisiones incompatibles.

| Revisión | Commit |
|---|---|
| Base de integración | `d9247da0a2519afd7697b71ef34392025d6e4c4a` |
| Punta de la entrega | `9993e47e0a55a39d41a460a6a42cbad301643602` |
| Fusión de ensayo | `28187e22f4b1101ffd8f52c3029debdec9bc576f` |

- Se creó el worktree de la feature con `git worktree add`, se implementó `feature.txt` y se registró la alineación en un segundo commit. `git diff --name-only HEAD^ HEAD -- specs` devolvió el plan de Acceso y los tres documentos raíz. `git show 9993e47:feature.txt` confirmó el contenido de Acceso.
- `git push -u origin 20261217-acceso` publicó en el remoto local. `git ls-remote origin refs/heads/20261217-acceso` confirmó la punta y `git worktree list --porcelain` confirmó el worktree en esa fase. `delivery-body.txt` conserva el cuerpo de ejemplo con `Closes #1`. No se utilizó un PR real.
- `git merge --no-ff 20261217-acceso` en `delivery` y `git push origin main` integraron el ensayo. Se comparó mediante `git show` el contenido de producto, técnica y roadmap en la punta de feature y en la fusión. Los tres coincidieron, el remoto apuntó a la fusión y el worktree siguió registrado.
- La selección del destino real, la asociación de `Closes` a una issue y el cierre en GitHub requieren el ensayo remoto que se aplazó al elegir el remoto local. Para retomarlo, repetir esta entrega con una issue y una PR propias en un repositorio de pruebas autorizado, comprobar las referencias de cierre antes de fusionar y consultar el estado después con `gh issue view`. El alcance original está registrado en [my-aisy-toolkit #98](https://github.com/charlstown/my-aisy-toolkit/issues/98).
