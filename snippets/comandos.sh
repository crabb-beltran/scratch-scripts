# Reemplazar antes de correrlo: <VAR_VIEJA> / <VAR_NUEVA> (nombre de la variable dbt antes y después del renombre),
# <valor> (valor de la variable, no cambia), <dbt-proyecto> (carpeta del proyecto dbt), <dominio> (std_<dominio>).
# Requiere $M = ruta del repo de modelos. Edita dbt_project.yml in-place (sin .bak; git lo respalda si no estaba modificado)
# y muestra solo las líneas +/- del diff y el diff de __sources.yml. Los diffs pueden traer nombres reales: no pegarlos en el repo.
sed -i 's/^\(\s*\)<VAR_VIEJA>: '"'"'<valor>'"'"'/\1<VAR_NUEVA>: '"'"'<valor>'"'"'/' "$M/dbt_project.yml"
git -C "$M" diff -U0 -- dbt_project.yml | grep -E "^[+-]" | grep -v "^+++\|^---"
git -C "$M" diff -- <dbt-proyecto>/models/std_<dominio>/__sources.yml
