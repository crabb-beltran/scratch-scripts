# Reemplazar antes de correrlo: <sis> (carpeta del sistema en co/data_source), <dbt-proyecto> (carpeta del proyecto dbt) y <dominio> (dominio del modelo std_; aparece 3 veces). Requiere $A y $M.
# Parte 1 (DESTRUCTIVO en artifacts): descarta los cambios sin commitear de co/data_source/<sis>/all_tables/ (checkout --). Luego solo lectura en models: lista archivos de std_<dominio>, comprueba que esté declarado en dbt_project.yml y busca comentarios "dl2-gen: crear".
git -C "$A" checkout -- co/data_source/<sis>/all_tables/ && git -C "$A" status -s
echo "== std_<dominio>"; find "$M/<dbt-proyecto>/models/std_<dominio>" -type f | sed "s#$M/##"
echo "== declarado en models: de dbt_project.yml"; grep -nE '^\s+std_<dominio>:' "$M/dbt_project.yml" || echo "  NO está declarado"
grep -rn "dl2-gen: crear" "$M/<dbt-proyecto>/models/std_<dominio>" "$M/dbt_project.yml" || echo "sin comentarios dl2-gen"
