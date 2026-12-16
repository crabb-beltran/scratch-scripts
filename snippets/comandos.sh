# Reemplazar antes de correrlo: <sis>, <patron_tabla> (carpetas de ingesta que coinciden), <dominio> (std_<dominio> nuevo),
# <col_partition> (alias calculado). Ejecutar desde scripts/ (verificar_gen.py y gen_ingestas.py en la misma carpeta).
# Solo lee: verifica la huella v6.11 y revisa en out/ el filtro WHERE, el dominio agregado a dbt_project.yml, la columna
# `filtro` de tablas.csv y la expresión del alias. Las consultas pueden traer nombres reales: no pegarlas en el repo.
python verificar_gen.py gen_ingestas.py
grep -n "WHERE" out/<sis>/out/artifacts/co/data_source/<sis>/<patron_tabla>*/*.yaml
grep -n -A5 "std_<dominio>:" out/<sis>/out/models/dbt_project.yml
grep -n "filtro" out/<sis>/in/<sis>_tablas.csv | head -2
grep -n "AS <col_partition>" out/<sis>/out/artifacts/co/data_source/<sis>/<patron_tabla>*/*.yaml
