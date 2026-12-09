# repo: <repo-artifacts>
# Reemplazar antes de correrlo: <rama-fix> · <sis> (sistema de la prueba de conexión) · <cron-actual> (cron a reemplazar, con comillas simples, p. ej. '5 6 \* \* \*') · <cron-nuevo> (p. ej. '40 6 * * *')
git switch -c <rama-fix> origin/co-prd
f=co/data_source/<sis>/all_tables/<sis>_all_tables.yaml
sed -i "s/days_whitout_analyzing/days_without_analyzing/; s/<cron-actual>/<cron-nuevo>/" "$f"
git diff --ignore-cr-at-eol -U0 -- "$f" | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | cut -c1-110
