# Reemplazar antes de correrlo: <sis>, <TICKET>, <sufijo-rama>, <dbt-proyecto>, <dominio_viejo>, <tabla1..3>
# Requiere las variables del flujo: SCRIPTS, REPOS, DIR_ARTIFACTS, DIR_MODELS, DBT_PROYECTO (ver cabecera de flujo_ingesta.sh).
# Ejecutar desde scripts/. Salta al paso 7 (rama auxiliar -dev: merge de la feature, retiro de los modelos viejos y conflictos);
# VIEJOS_MOD = rutas de data-models a retirar con `git rm` en la rama -dev (solo las que existan).
VIEJOS_MOD="<dbt-proyecto>/models/std_<dominio_viejo>/<sis>_<tabla1> <dbt-proyecto>/models/std_<dominio_viejo>/<sis>_<tabla2> <dbt-proyecto>/models/std_<dominio_viejo>/<sis>_<tabla3>" \
bash flujo_ingesta.sh <sis> <TICKET> <sufijo-rama> 7
