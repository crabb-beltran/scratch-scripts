# repo: <repo-data-models> (solo lectura; correr dentro del repo, después de un fetch)
# Reemplazar antes de correrlo: <dbt-proyecto> · <dominio> · <carpeta-modelo> · <modelo-1> · <modelo-2> (rutas de los .sql a inspeccionar en co-dev)
for f in <dbt-proyecto>/models/std_<dominio>/<carpeta-modelo>/<modelo-1>.sql \
         <dbt-proyecto>/models/std_<dominio>/<carpeta-modelo>/<modelo-2>.sql; do
  echo "== $f"
  git show "origin/co-dev:$f" | grep -n -iE 'information_date|execution_dttm|extraction|materialized|incremental_strategy|var\('
done
