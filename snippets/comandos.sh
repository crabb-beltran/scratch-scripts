# Reemplazar antes de correrlo: <col_partition> / <col_carga> (alias calculados en DL 1.0) y <tabla_origen> (parte del nombre
# de la carpeta/archivo de DL 1.0 que se quiere acotar). Requiere $R (ruta del repo de DL 1.0):
#   R=$(python -c "import yaml;c=yaml.safe_load(open('in/cliente.yaml'));print('../../'+c['repos_raiz']+'/'+c['dir_legacy'])")
# Ejecutar desde scripts/. Imprime la expresión TO_CHAR(...) completa de cada alias y cuántas veces aparece (rama productiva,
# sin checkout). -P = regex PCRE: el lookahead evita que el match arranque en un TO_CHAR anterior de la misma línea.
B=$(python -c "import yaml;print(yaml.safe_load(open('in/cliente.yaml'))['rama_prd_legacy'])")
git -C "$R" grep -hoiP "TO_CHAR\((?:(?!TO_CHAR\().){0,80}?\) AS (<col_partition>|<col_carga>)" "$B" -- '*<tabla_origen>*' | sort | uniq -c
