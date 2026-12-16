# Reemplazar antes de correrlo: <dominio> (std_<dominio> nuevo), <VAR1>/<VAR2>/<VAR3> (llaves de variables dbt a contar;
# el patrón es regex, ajusta los ':' finales a tu gusto). Requiere $M = ruta del repo de modelos. Solo lee: cuenta el
# dominio en dbt_project.yml, cuenta esas llaves, busca marcadores de merge y valida que el YAML parsea (PyYAML).
grep -cE "^\s+std_<dominio>:" "$M/dbt_project.yml"
grep -cE "<VAR1>|<VAR2>:|<VAR3>:" "$M/dbt_project.yml"
grep -nE "^(<<<<<<<|=======|>>>>>>>)" "$M/dbt_project.yml"
python -c "import yaml;yaml.safe_load(open('$M/dbt_project.yml'));print('yaml OK')"
