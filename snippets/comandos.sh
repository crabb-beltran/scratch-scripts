# Reemplazar antes de correrlo: <sis> (sigla del sistema), <rama-feature> (rama de ingesta), <TICKET> (<CLAVE>-<número>) y <sha> (commit con el que se compara). Antes definir A=<carpeta-repos>/<repo-artifacts>.
# En la rama original: PISA known_debt, variables y all_tables con los de co-prd y hace COMMIT. Luego compara contra <sha> y simula el merge contra co-prd. No hace push.
cd "$A"
git switch <rama-feature>
git status -s
git checkout origin/co-prd -- ci/checks/known_debt.txt co/variables.yaml co/data_source/<sis>/all_tables
git commit -qm "fix(data_source): <TICKET> alinear variables y prueba de conexión con co-prd"
git log --oneline -2
git diff --stat HEAD <sha>
git merge-tree --write-tree --name-only origin/co-prd HEAD
