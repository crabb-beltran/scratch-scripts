# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama de ingesta, feature/DL2-<CLAVE>-<TICKET>-ingesta-<sis>). Antes definir A=<carpeta-repos>/<repo-artifacts>.
# OJO: la primera línea de git RENOMBRA la rama actual a <rama-feature>-v2.
# Crea un worktree desacoplado de la rama vieja, pone known_debt, variables y all_tables como en co-prd, hace un commit de prueba y simula el merge contra co-prd. Deja el worktree creado.
cd "$A"
git branch -m <rama-feature>-v2
git worktree add --detach ../wt-<sis> origin/<rama-feature>
cd ../wt-<sis>
git checkout origin/co-prd -- ci/checks/known_debt.txt co/variables.yaml co/data_source/<sis>/all_tables
git commit -qm "prueba local"
git merge-tree --write-tree --name-only origin/co-prd HEAD
cd "$A"
