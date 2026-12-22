# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama de ingesta, feature/DL2-<CLAVE>-<TICKET>-ingesta-<sis>). Antes definir A=<carpeta-repos>/<repo-artifacts>.
# Lista cambios de co-prd en co/data_source/<sis> que la rama no tiene, crea la rama -v2 desde co-prd, TRAE la carpeta de la rama vieja (PISA/BORRA lo que difiera) y deja all_tables como en co-prd. Sin commit ni push.
cd "$A"
B=origin/<rama-feature>
echo "== cambios de <sis> en co-prd que la rama no tiene"
git log --oneline --no-merges $B..origin/co-prd -- co/data_source/<sis>
git switch -c <rama-feature>-v2 origin/co-prd --no-track
git restore --source=$B --staged --worktree co/data_source/<sis>
git restore --source=origin/co-prd --staged --worktree co/data_source/<sis>/all_tables
git status -s
