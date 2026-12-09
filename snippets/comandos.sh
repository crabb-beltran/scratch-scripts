# repo: <repo-artifacts> (solo lectura; correr dentro del repo)
# Reemplazar antes de correrlo: <ticket-num> (número del ticket, para buscar la rama) · <rama-feature> (rama de la tarea) · <sis-1> <sis-2> <sis-3> (sistemas con prueba de conexión)
git fetch --all --prune
git branch -r | grep <ticket-num> ; echo "rama remota: $?"

B=origin/<rama-feature>
# si la rama ya se borró, usa el merge commit de prd:
# B=$(git log origin/co-prd --merges --grep='<ticket-num>' -1 --format=%H)

# conflictos simulados contra co-dev (no toca nada)
git merge-tree --write-tree --name-only origin/co-dev "$B" | tail -n +2 ; echo "merge-tree: ${PIPESTATUS[0]}"

# qué difiere hoy entre dev y prd en los archivos de la prueba
git diff --stat origin/co-dev origin/co-prd -- \
  co/data_source/{<sis-1>,<sis-2>,<sis-3>}/all_tables ci/checks/known_debt.txt co/variables.yaml
