# T05

**Resultado satisfactorio** el 17 de diciembre de 2026. Windows PowerShell, Python 3.14.2 y Git 2.52.0.windows.1. SHA-256 de `ai-toolkit/skills/implement-feature/SKILL.md` calculado con `Get-FileHash` igual a `3388587691A4E5DBF021C7CE3D6FB8D89DD6ACE3A0BEEB6608FE30CF7162B125`.

## Límite desatendido

```powershell
$env:PYTHONDONTWRITEBYTECODE=1
python -m unittest discover -s tools/unattended -p test_aisy_unattended.py -k test_plan_in_main_checkout_or_outside_git_is_rejected
```

Primer intento en sandbox, `FAILED (errors=2)`. En el montaje, línea 158, apareció `PermissionError: [Errno 13] Permission denied` al escribir `empty.gitconfig` en el temporal recién creado. La limpieza dio `[WinError 5] Acceso denegado`. Fallo de permisos del entorno antes de las aserciones. Al repetir el mismo selector con permisos fuera del sandbox se obtuvo salida 0, `Ran 1 test in 1.480s`, `OK`. Los dos subcasos exigen código 2, última línea del error con `--plan` y cero lanzamientos para copia principal y carpeta sin repositorio. Si se reproduce, verificar acceso al temporal desde el proceso de prueba y repetir con permisos suficientes.

## Ejecución interactiva

Ejecuté las instrucciones de la skill en esta sesión de Codex. Usé subagentes nativos generales con roles de tarea y un subagente independiente que leyó y aplicó `ai-toolkit/agents/codex/judge.toml`. La interfaz de despacho no ofrece selector de perfil. La reanudación fue una nueva entrada al paso 0a en la misma conversación, con procesos nuevos y relectura de disco. No se probó reiniciar Codex. Las decisiones estaban preautorizadas.

Para reproducir, usar un temporal independiente como `%TEMP%\qa81-7dc5`. En `libre`, preparar dos planes v1 en `specs/<id>/plan.md`, con rama igual al ID, requisitos adyacentes, un lote y `Batch review: required`. El primero, `20261217-dos`, tiene dos tareas independientes de escritura ASCII sin salto. El segundo, `20261217-fin`, declara `depends_on: [20261217-dos]`. Una primera preparación en `local` se descartó antes del despacho porque PowerShell sustituyó los separadores por `?`. Repetí con `$OutputEncoding=[Text.UTF8Encoding]::new()` y comprobé los separadores en disco.

1. En `libre`, `git rev-parse --is-inside-work-tree` devolvió 128 y `fatal: not a git repository (or any of the parent directories): .git`. Con Python comprobé `Path.cwd()`, sus ancestros hasta la raíz, entradas ocultas mediante `iterdir()`, enlaces, uniones, indicadores de repositorio bare y `GIT_DIR`. Ocho niveles accesibles y sin indicios. Antes del descubrimiento y del primer despacho avisé en el chat de que faltaban observabilidad local y paralelización mediante worktrees y de que ejecutaría en serie. Al cierre `Path('.aisy').exists()` devolvió `False`.
2. Tras T01 guardé plan, progreso e inventario. Reinicié la selección de entorno con `$py=(Get-Command python).Source` y `$env:PATH=''` en el proceso, invocando Python por ruta absoluta. `shutil.which('git')` devolvió `None`. Repetí la inspección y el aviso. El plan mostraba T01 completada y T02 pendiente. La comparación con la instantánea de T01 devolvió `disco coincide True`. Solo entonces registré el inicio de T02 y la despaché.
3. Tras el primer PASS comprobé otra vez la identidad, las evidencias, los archivos y el registro de inicio de ronda. Guardé una copia en `diverge` antes de iniciar el dependiente. En `libre` se ejecutó el dependiente y recibió su propio PASS.

| Despacho nativo | Inicio registrado | Resultado registrado | Archivo | Bytes |
|---|---|---|---|---|
| /root/uno | 01:45:05.951 | 01:45:32.467 | uno.txt | 75-6E-6F |
| /root/dos | 01:45:42.416 | 01:46:07.896 | dos.txt | 64-6F-73 |
| /root/fin | 01:46:49.234 | 01:47:15.572 | fin.txt | 66-69-6E |

Los agentes ejecutaron `[BitConverter]::ToString((Get-Content -Encoding Byte -Raw uno.txt))` con el nombre correspondiente. Verifiqué cada salida con `Path.read_bytes()`. El primer cierre fue a las 01:46:42.592, con 2/2 tareas. El segundo fue a las 01:47:46.922, con 1/1. Cero descartes, pendientes o bloqueos en la ruta válida. El estado final leído fue `[b'dos', b'fin', b'uno']`.

## Evidencia de revisión

Inventarios ordenados de rutas, modos con tipo y SHA-256 de archivos, excluido el progreso del plan activo. Guardé copias externas al directorio de trabajo, comprobadas por digest en cada transición. El juez comparó las versiones reales. Registré cada inicio como `in_progress` y comprobé su integridad antes de incorporar el dictamen. Ambos informes empezaron por `VERDICT: PASS`, lote 1, ciclo 1, ronda 1.

| Plan | Base | Punta | Requisitos |
|---|---|---|---|
| 20261217-dos | `c556e18799ff123d00d101bea75e367188713447401d2e7d9d7b92da74994bad` | `54a48ca86342debe36e6d023ba38ffdb81100d37e4b70665a715c0e2ba4afda0` | `fa31efd9f97165a850594a5c4e5f0ed2ccb094e4084f53e1a2a2a7f0dc02b1c6` |
| 20261217-fin | `a68eb5698ef3a7c1e7ad947cc2d518d85a203f2aac47fbeaf14d8141033b2b46` | `3b5de281007b5239b256ee8d8cc49b6dfeb85c3e1b8ddcaec624f1ca1e9c2985` | `953d677f19bd54c13797c533ec9ed4d4828c49eab8dd068382b4ed8d5d405a7d` |

## Paradas esperadas

- **Divergencia**. En la copia verificada `diverge` ejecuté `Path('uno.txt').write_bytes(b'UNO')` y reanudé sin Git en PATH. Tras el aviso y la relectura obtuve `disco coincide False`. Solo cambió `uno.txt`, de SHA-256 `bf0ec3694e122e067d9964a38ec7d8415781df4b24f442ad767b4621fb98f8c5` a `623e7bd038ba0758dfb131ca1c55207cc222320d0542e73af115b8c2a74d59ba`. Detuve la ejecución para revisión sin reutilizar el PASS. Verifiqué progreso idéntico al aprobado, bytes `UNO` y `dos`, dependiente pendiente y ausencia de `fin.txt` y de su progreso. Ningún redespacho. En un caso real se debe revisar el cambio antes de continuar.
- **Ancestro con repositorio**. Preparé `git init -q "$env:TEMP\qa81-7dc5\padre"` y entré en `padre\hija` con PATH vacío. La búsqueda de Git devolvió `None`. El listado dio `hija False` y `padre True` para la presencia de `.git`. Detuve ese escenario antes de descubrir planes o despachar tareas. Para continuar allí habría que restablecer Git y verificar el repositorio.

Sin defectos de producto observados en T05. Los escenarios de copia actual y aislamiento con Git quedan fuera de esta tarea.
