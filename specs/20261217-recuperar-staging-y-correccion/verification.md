# T01 · Reintento interactivo de staging

Ensayo manual del protocolo con Git 2.52.0.windows.1 y Python 3.14.2 en repositorios desechables bajo `%TEMP%`. Se usó un plan mínimo con T01. El guion temporal simuló al escritor en dos procesos (`python check.py first` y `python check.py resume`). No se ejecutó una sesión completa del orquestador.

## Primer fallo y reanudación

En `%TEMP%\57e0a9bf-1d98-48ca-a7e0-9be327cedab4\sample` (W), el comando autorizado fue idéntico en ambos intentos.

```text
git --literal-pathspecs -C <W> add -A -- plan.md progress.md old z.txt
```

1. Se guardaron la aprobación, el índice previo y cada intento antes de invocar Git, y después su desenlace, por sustitución atómica de `.git/attempt.json`.
2. Git devolvió 128 y `fatal: z.txt: clean filter 'io' failed`. El filtro obligatorio intentó abrir para escritura un archivo temporal que el primer proceso mantenía abierto. Windows devolvió `WinError 32`. El bloqueo se liberó al cerrar el archivo. Esta inyección se produjo en el filtro, sin determinar la causa del incidente #88.
3. Tras el fallo y al releer el registro en el segundo proceso coincidieron rama, base, comando y estado aprobado. Se compararon `git status --porcelain=v1 -uall`, `git ls-files --stage`, `git diff --raw --no-abbrev`, SHA-256 de los archivos y `git log --format="%H %P %T %s"`.
4. El segundo intento salió con 0. Se contrastaron las cuatro rutas, blobs, modos y baja de `old` con el árbol de `git write-tree`. Se preparó un índice temporal con `git read-tree` y se confirmó ese árbol con el hook `pre-commit` activo. El hook se ejecutó una vez.
5. Se verificó un único commit nuevo en `sample`, con padre único, árbol y asunto esperados. El índice real produjo el mismo árbol, las huellas se conservaron y tanto el estado como el diff quedaron vacíos. Se retiró el registro tras verificarlo.

```text
199feafb83793fded7ab6b85782fc070847b5a82 eb62c53f5985ee79a89be77868c703841a0487be 15a684aff9c05e70bac1205c67234742e356634d fix: 20261217-sample T01 sample
```

## Controles de parada

En otra copia, tras el mismo fallo, se inyectó en el índice para `z.txt` el blob de `HEAD:old`. El cotejo rechazó la versión con un solo intento registrado. Las mediciones antes y después del rechazo fueron idénticas. En una segunda configuración del índice, el cotejo aceptó el blob y modo aprobados de `z.txt` junto con la baja de `old`. Solo se comprobó la admisibilidad de ese índice parcial.

Un ensayo preliminar quedó en curso al fallar la decodificación del diagnóstico y se conservó sin reintentar. La denegación del entorno, el segundo fallo y la salida desatendida se revisaron en las instrucciones, sin reproducirlos en Git. No hubo despachos ni rondas de juez en estos ensayos de T01.
