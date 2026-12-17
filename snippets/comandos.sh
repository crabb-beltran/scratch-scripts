# Reemplazar antes de correrlo: <TICKET>, <sufijo> (rama feature/DL2-<TICKET>-<sufijo>), <dbt-proyecto>, <dominio1> y <dominio2> (std_<dominio>). Requiere $M.
cd "$M" && git switch -q feature/DL2-<TICKET>-<sufijo> && git pull -q
grep -rn "# dl2-gen: crear" dbt_project.yml <dbt-proyecto>/models/std_<dominio1>/__sources.yml <dbt-proyecto>/models/std_<dominio2>/__sources.yml
sed -i -E 's/[[:space:]]+# dl2-gen: crear[^\r]*//' dbt_project.yml <dbt-proyecto>/models/std_<dominio1>/__sources.yml <dbt-proyecto>/models/std_<dominio2>/__sources.yml
git diff --stat && git diff -U0 | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)'
