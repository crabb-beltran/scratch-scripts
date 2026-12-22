# Reemplazar antes de correrlo: <rama-dev> (rama nueva hacia co-dev, docs/DL2-<CLAVE>-<TICKET>-<sufijo>) y <sha> (commit de docs, aparece 3 veces). Correr en la raíz del repo, con el árbol limpio.
# Crea la rama desde origin/co-dev, hace cherry-pick -x y REESCRIBE README.md: el del commit, insertando antes de "## Estructura" las secciones DMREFR de co-dev. Luego restaura una frase y verifica. No hace add, commit ni push.
git switch -c <rama-dev> origin/co-dev --no-track
git cherry-pick -x <sha>
(git show <sha>:README.md | sed '/^## Estructura/,$d'; git show origin/co-dev:README.md | awk '/^## /{p=/DMREFR/} p'; git show <sha>:README.md | sed -n '/^## Estructura/,$p') > README.md
sed -b -i 's/`main.py` ejecuta `dbt run`/`main.py` valida el costo con DMREFR y luego ejecuta `dbt run`/' README.md
git status -s
grep -c '^<<<<<<<\|^>>>>>>>' README.md
grep -c DMREFR README.md
grep -n '^## ' README.md
