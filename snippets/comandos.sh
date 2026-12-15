# Reemplazar antes de correrlo: <col_partition> / <col_carga> (alias de las columnas calculadas en DL 1.0)
# Ejecutar desde scripts/ (lee in/cliente.yaml local). Busca en la rama productiva de DL 1.0, sin checkout, la expresión de
# cada alias; imprime solo el fragmento (hasta 100 caracteres antes del alias), no el archivo.
R=$(python -c "import yaml;c=yaml.safe_load(open('in/cliente.yaml'));print('../../'+c['repos_raiz']+'/'+c['dir_legacy'])"); echo "$R"
git -C "$R" grep -hoiE ".{0,100} AS (<col_partition>|<col_carga>)" "$(python -c "import yaml;print(yaml.safe_load(open('in/cliente.yaml'))['rama_prd_legacy'])")" -- | sort -u
