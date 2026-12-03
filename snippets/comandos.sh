# solo lectura · consistencia del nombre de una tabla entre artifacts, modelos y la lista del generador
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <repo-data-models> · <ruta-scratch> · <sis> · <carpeta-tabla> (carpeta de la tabla en data_source) · <dominio> (std_<dominio>) · <modelo-tabla> (carpeta del modelo) · <palabra> (texto a buscar en tablas.csv) · <dbt-proyecto>
R="<ruta-repos>"
grep -n 'raw_table' $R/<repo-artifacts>/co/data_source/<sis>/<carpeta-tabla>/*.yaml
grep -rn "source(" $R/<repo-data-models>/<dbt-proyecto>/models/std_<dominio>/<modelo-tabla>/
grep -n -i '<palabra>' <ruta-scratch>/scripts/out/<sis>/in/<sis>_tablas.csv | cut -d';' -f1-5
