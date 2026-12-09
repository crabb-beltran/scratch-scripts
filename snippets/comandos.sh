# repo: <repo-artifacts>
# Reemplazar antes de correrlo: <rama-chore> · <sis-1> <sis-2> <sis-3> (sistemas con prueba de conexión; van en una sola línea de checkout)
git fetch origin
git switch -c <rama-chore> origin/co-dev
git checkout origin/co-prd -- co/data_source/<sis-1>/all_tables co/data_source/<sis-2>/all_tables co/data_source/<sis-3>/all_tables ci/checks/known_debt.txt co/variables.yaml
git diff --cached --stat
git diff --cached -- co/variables.yaml | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sed -E 's/:.*/: …/'
