# Reemplazar antes de correrlo: <carpeta-repos>, <repo-artifacts>, <repo-models>, <sis> (sigla del sistema) y <dbt-proyecto>. Ambos repos deben estar en la misma carpeta.
# Solo lectura: busca fx_netting* (con su alias "as ...", si lo tiene) en co-dev y co-prd de artifacts y en co-dev de data-models. Sin fetch.
cd <carpeta-repos>/<repo-artifacts>
git grep -noiE 'fx_netting[a-z_]*( +as +[a-z_]+)?' origin/co-dev -- co/data_source/<sis>
git grep -noiE 'fx_netting[a-z_]*( +as +[a-z_]+)?' origin/co-prd -- co/data_source/<sis>
cd ../<repo-models>
git grep -noiE 'fx_netting[a-z_]*( +as +[a-z_]+)?' origin/co-dev -- <dbt-proyecto>
