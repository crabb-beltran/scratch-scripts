# repo: <repo-data-models> y scratch
# Reemplazar antes de correrlo: <ruta-repos> · <repo-data-models> · <dbt-proyecto> · <dominio> · <ruta-scratch> · <sis> · <texto> (texto a buscar en out/<sis>/)
cd "<ruta-repos>/<repo-data-models>"
git checkout -- <dbt-proyecto>/models/std_<dominio>/__sources.yml
git status --short
cd "<ruta-scratch>/scripts"
grep -rn '<texto>' out/<sis>/ | cut -c1-160
