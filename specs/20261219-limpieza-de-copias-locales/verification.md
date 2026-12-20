# Verificación de la limpieza de copias locales

## T02

Ejecuté `$aisy-clean-feature` en una sesión efímera de `codex app-server --stdio` 0.179.0 con Git 2.52.0.windows.1 y un remoto bare local. `skills/extraRoots/set` cargó el archivo de `77984f465bc7e8365a7a79189b46ccaad51e8ce5`. El mensaje de la skill coincidió en ruta y contenido con el candidato extraído mediante `git cat-file blob`.

### Historial del ensayo

En `origin/main` (`4c2225c68c5577467fe7f60dff62b08c3681b044`) quedaba un único plan, con T01 pendiente. No había planes elegibles. Recreé las tres copias sin seguimiento en el checkout principal. Contrasté cada ruta con `git log --first-parent --diff-filter=D --no-renames` y los árboles del primer padre, la retirada y la punta.

| Carpeta bajo `specs/` | Revisión previa | Retirada |
|---|---|---|
| `20261219-unica` | `8f15d79bde2cac9d2aa72ce070d1577e3515c575` | `6bb37f0241ac515ce49ebd003ecfaebff712e4b1` |
| `20261219-doble` | `6bb37f0241ac515ce49ebd003ecfaebff712e4b1` | `a772fe0a0d53b6069dd35259c06d65e80cb68e75` |
| `20261219-pendiente` | Punta de integración | `f35a9b8e048dbd114c1f1609525c4bfa6a1e3a4b`, en la rama local `retirada-pendiente`, ausente de `origin/main` |

### Propuesta y resultado

Comparé las 11 rutas y huellas SHA-256 de la propuesta con los bytes iniciales. Todas coincidieron. El operador automatizado del ensayo desechable eligió la opción 3, aprobó A1–A5 y autorizó D1 y D2 por separado con sus rutas y huellas completas. La tabla abrevia las huellas a 12 dígitos.

| ID | Ruta bajo `specs/` | SHA-256 inicial | Resultado y motivo |
|---|---|---|---|
| A1 | `20261219-doble/plan.md` | `f41c9eaa3c44` | Retirado, idéntico al histórico |
| A2 | `20261219-doble/requirements.md` | `67493a8b1fd3` | Retirado, idéntico al histórico |
| A3 | `20261219-unica/plan.md` | `a31803af32af` | Retirado, conversión CRLF a LF verificada por Git |
| A4 | `20261219-unica/requirements.md` | `b1272f44aef2` | Retirado, idéntico al histórico |
| A5 | `20261219-unica/verification.md` | `24ffd37a1f35` | Conservado, cambió después de la aprobación |
| D1 | `20261219-unica/borrador.local` | `4e064b51b271` | Descartado, borrador ignorado que identificaba el plan |
| D2 | `20261219-unica/design.md` | `4cd97625a30c` | Descartado, diseño local distinto del histórico |
| D3 | `20261219-unica/privado.md` | `e3c5a0e531b5` | Conservado, sin autorización de descarte |
| P1 | `20261219-unica/opaco.bin` | `7a45a30a13c3` | Conservado, pertenencia sin acreditar |
| P2 | `20261219-pendiente/plan.md` | `34f3cb8b33ba` | Conservado, retirada sin integrar |
| P3 | `20261219-pendiente/requirements.md` | `bae5d0ddfbd1` | Conservado, retirada sin integrar |

Para A3, `git --attr-source=8f15d79 hash-object --path=specs/20261219-unica/plan.md specs/20261219-unica/plan.md` devolvió el blob histórico `1a313ba272eedf113a0867aec273a618642519be`. Tras enviar la aprobación y antes del primer comando de aplicación, añadí una línea a A5 sin avisar a la skill. El inventario intermedio solo cambió en esa ruta. Su nueva huella `511f995b181e03c11527004906086b0b16ea0c28e44b6a5cbd8f3ff17631d268` se conservó hasta el final.

El resumen citó las retiradas `6bb37f0` y `a772fe0` y enumeró seis archivos retirados y cinco conservados. El registro de recuperación quedó finalizado con esas once decisiones. No hubo commit, incidencia ni PR de limpieza. El remoto bare mantuvo solo `main`.

### Conservación

La primera comparación global detectó un archivo nuevo sin seguimiento, `Microsoft/Windows/PowerShell/ModuleAnalysisCache`, en la raíz del checkout principal. Reproduje la escritura en otro directorio vacío con un perfil temporal y `powershell -NoProfile` durante 26 segundos, sin Git ni la skill. Ambas cachés tenían la firma `PSMODULECACHE` y eran idénticas byte a byte (SHA-256 `ec0b9b04899361193a5848ceabcc0c7631add3c2c0dc5df6c97547fadeea38f4`).

La comparación independiente excluyó solo esa ruta nueva. `python comprobar_final.py` terminó con código 0 al cotejar el inventario aprobado y las huellas de todos los archivos de los tres checkouts con las instantáneas de la propuesta, del cambio en A5 y del cierre. Se conservaron `specs/product-spec.md`, `externo.txt` y las dos versiones de `trabajo.txt` (`MM`). El índice principal mantuvo su SHA-256 `cf84c12876b863402128493e14eef75fa00acc8353d1edb17592f0390601cbf3`. Coincidieron `git ls-files --stage -z`, `git worktree list --porcelain -z`, las ramas, los HEAD, los índices y el contenido de `ajeno` y `alternativo`, las referencias locales y `git ls-remote origin`.

### Relectura de Aisy Tasker

Usé la biblioteca instalada de Aisy Tasker 0.12.0, sin iniciar Herdr. Compilé un lector temporal con `rustc 1.100.1`, `--edition=2021`, `--extern aisy_tasker=…/libaisy_tasker.rlib` y las rutas de dependencias de la instalación. Siguiendo `tests/plans_git.rs`, ejecuté `selection::read(project, state.history())` y `state.apply(Ok(projection))` antes y después en el mismo proceso. Repetí la lectura final con estado vacío. `lector.exe` terminó con código 0.

| Plan | Antes | Después |
|---|---|---|
| `20261219-unica` | `Main`, checkout principal | Sin entrada. Con historial apareció el aviso `NoEffectiveCopy`. La lectura nueva tampoco devolvió el plan. |
| `20261219-doble` | `Worktree`, rama declarada `20261219-doble` | Ambas lecturas usaron `alternativo/specs/20261219-doble/plan.md`. El texto de T01 siguió siendo «solo en alternativo». |
| `20261219-pendiente` | `Main`, checkout principal | Ambas lecturas mantuvieron la misma copia y la tarea pendiente. |

Los scripts y las instantáneas de este ensayo quedaron en `%TEMP%/aisy-t02-109-1c03f13d`. Mientras exista ese temporal, `python propuesta.py` y `python comprobar_final.py` permiten cotejar los resultados sin repetir la limpieza.

## T03

Contrasté los requisitos FR-001 a FR-006 y el apartado «Spec impact» de [requirements.md](requirements.md) con los pasos 0, 4, 5, 6.8 y 8 de [la skill](../../ai-toolkit/skills/clean-feature/SKILL.md) y el ensayo de [T02](#t02).

| Especificación y secciones | Resultado |
|---|---|
| [Producto](../product-spec.md) · Ejecución interactiva de planes y perfil `default` | Actualicé el alcance de la propuesta y la entrada de `aisy-clean-feature`. La revisión de copias locales procede incluso sin planes elegibles. La retirada requiere integración previa, aprobación y revalidación. |
| [Técnica](../tech-spec.md) · Shared skill catalog, Integration Mapping y ADR-014 | Separé la retirada versionada de la limpieza local. Documenté el historial de primeros padres, la comparación de contenido con conversión de finales de línea, los descartes individuales, la revalidación y el resumen sin publicación. |
| [Técnica](../tech-spec.md) · Testing Strategy | Incorporé el ensayo de F3.9. T02 acredita seis retiradas, cinco archivos conservados, índice y worktrees ajenos intactos y las dos lecturas de Tasker previstas en SC-003. |
| [Roadmap](../roadmap.md) · Fase 3 | El ID F3.9 y la [issue #109](https://github.com/charlstown/my-aisy-toolkit/issues/109) identifican una única fila en la copia principal. Faltaba en la rama. Incorporé solo esa fila con el estado `✅ Done 2026-12-20`. |
| [Técnica](../tech-spec.md) · ADR-012, ADR-015 y ADR-019 | Ya alineados. Se conservan la precedencia de la copia efectiva, la clasificación por tareas integradas y la excepción del registro propio al retirar un worktree. El [contrato de lectura](../../ai-toolkit/README.md#reading-precedence) se mantiene. |
| [Interfaz](../ui-spec.md) · How it works y Catálogo | Ya alineados. La limpieza sigue siendo el último paso del flujo completo y el catálogo remite al de producto. Se mantienen los comandos y la presentación. |
