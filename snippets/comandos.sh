# repo: <repo-data-models> (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-data-models> · <modelo-1> <modelo-2> (nombres de los modelos .sql a inspeccionar en co-dev)
cd "<ruta-repos>/<repo-data-models>"
git fetch -q origin
for m in <modelo-1> <modelo-2>; do
  f=$(git ls-tree -r --name-only origin/co-dev | grep -E "/$m\.sql$")
  echo "== $f"
  git show "origin/co-dev:$f" | grep -n -iE 'extraction_date|ref\(|source\(|from|with |qualify|partition by|unique_key|on_schema_change|is_incremental'
done
