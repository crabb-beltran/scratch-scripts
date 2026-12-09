# repo: <repo-artifacts> (solo lectura; correr dentro del repo, después de un fetch)
# Reemplazar antes de correrlo: <sis-1> <sis-2> <sis-3> (sistemas con prueba de conexión)
for s in <sis-1> <sis-2> <sis-3>; do
  f=co/data_source/$s/all_tables/${s}_all_tables.yaml
  echo "===== $s"
  git diff -U0 --ignore-cr-at-eol origin/co-dev origin/co-prd -- "$f" \
    | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | cut -c1-110
done
