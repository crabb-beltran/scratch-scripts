# Reemplazar antes de correrlo: <sis> (sigla del sistema), <rama-feature> (rama de ingesta) y <TICKET> (<CLAVE>-<número>). Antes definir M=<carpeta-repos>/<repo-models>. Requiere el worktree ../wt-<sis>-m.
# En la rama original: PISA dbt_project.yml con el de co-prd y hace COMMIT. Luego compara con el commit de prueba del worktree y simula el merge contra co-prd. No hace push.
cd "$M"
git status -s
git switch <rama-feature>
git checkout origin/co-prd -- dbt_project.yml
git commit -qm "fix(models): <TICKET> alinear dbt_project.yml con co-prd"
git log --oneline -2
git diff --stat HEAD $(git -C ../wt-<sis>-m rev-parse HEAD)
git merge-tree --write-tree --name-only origin/co-prd HEAD
