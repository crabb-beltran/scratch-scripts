# desde: <ruta-scratch>/scripts
# Reemplazar antes de correrlo: <ruta-scratch> · <ruta-repos> · <repo-data-models> · <dbt-proyecto> · <dominio> · <sis> · <texto> (texto a buscar en out/<sis>/)
cd "<ruta-scratch>/scripts"
M="<ruta-repos>/<repo-data-models>"
cp "$M/<dbt-proyecto>/models/std_<dominio>/__sources.yml" out/<sis>/out/models/<dbt-proyecto>/models/std_<dominio>/__sources.yml
grep -rn '<texto>' out/<sis>/ ; echo "<texto>: $?"
