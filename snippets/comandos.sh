# Reemplazar antes de correrlo: <col_partition> / <col_carga> (alias calculados en DL 1.0) y <tabla_origen> (parte del nombre
# de la carpeta/archivo de DL 1.0 que se quiere acotar). Requiere $R (ruta del repo de DL 1.0) del bloque anterior:
#   R=$(python -c "import yaml;c=yaml.safe_load(open('in/cliente.yaml'));print('../../'+c['repos_raiz']+'/'+c['dir_legacy'])")
# Ejecutar desde scripts/. Cuenta cuántas veces aparece cada expresión (uniq -c) en la rama productiva, sin checkout.
git -C "$R" grep -hoiE "[^,]{0,90} AS (<col_partition>|<col_carga>)" "$(python -c "import yaml;print(yaml.safe_load(open('in/cliente.yaml'))['rama_prd_legacy'])")" -- '*<tabla_origen>*' | sort | uniq -c
