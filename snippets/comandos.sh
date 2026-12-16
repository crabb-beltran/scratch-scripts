# Reemplazar antes de correrlo: <dbt-proyecto>, <dominio> (std_<dominio>), <sis> (fuente raw_<sis>), <patron_tabla>
# (texto de las tablas a no encontrar), <rama-base>. Requiere $M = ruta del repo de modelos. Solo lee: cuenta líneas que
# contienen raw_<sis> o <patron_tabla> (esperado 0 si ya se retiraron), lista los nombres de fuente del YAML (PyYAML) y corre
# los checks de CI contra origin/<rama-base>. La salida puede traer nombres reales: no pegarla en el repo.
grep -c "raw_<sis>\|<patron_tabla>" "$M/<dbt-proyecto>/models/std_<dominio>/__sources.yml"
(cd "$M" && python -c "import yaml;d=yaml.safe_load(open('<dbt-proyecto>/models/std_<dominio>/__sources.yml'));print([s['name'] for s in d['sources']])")
(cd "$M" && python ci/checks/run_checks.py --base origin/<rama-base> 2>&1 | grep -E "^\[|^\s+x" | cut -c1-140)
