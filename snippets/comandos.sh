# Reemplazar antes de correrlo: <carpeta-scratch>, <carpeta-repos>, <repo-artifacts>, <repo-models>, <dbt-proyecto> y <sis> (sigla del sistema, en los CSV de out/).
# Solo lectura: cuenta las variantes de nombre fx_netting* en los CSV de Gobierno y columnas, en origin/co-dev de ambos repos y en los DDL/textos locales. Sin fetch.
cd <carpeta-scratch>/scripts
R=<carpeta-repos>
echo "== Gobierno";     grep -oiE 'fx_netting[a-z_]*' out/<sis>/in/<sis>_gobierno.csv | sort | uniq -c
echo "== columnas.csv"; grep -oiE 'fx_netting[a-z_]*' out/<sis>/in/<sis>_columnas.csv | sort | uniq -c
echo "== artifacts";    git -C $R/<repo-artifacts> grep -ohiE 'fx_netting[a-z_]*' origin/co-dev -- co | sort | uniq -c
echo "== models";       git -C $R/<repo-models> grep -ohiE 'fx_netting[a-z_]*' origin/co-dev -- <dbt-proyecto> | sort | uniq -c
echo "== DDL y DL 1.0"; grep -rohiE --include='*.sql' --include='*.ddl' --include='*.csv' --include='*.txt' 'fx_netting[a-z_]*' . | sort | uniq -c
