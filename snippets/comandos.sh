# Reemplazar antes de correrlo: <rama-fix> (rama nueva), <rama-base>, <dbt-proyecto>, <dominio> (std_<dominio>), <sis>
# (la fuente se llama raw_<sis>). Requiere $M = ruta del repo de modelos. `fetch`, crea <rama-fix> desde origin/<rama-base>
# SIN upstream (el primer push necesita `-u`) y muestra desde la primera línea que contiene raw_<sis> hasta el final del
# __sources.yml. Si no hay coincidencia, `sed -n` no imprime nada (no es error). La salida puede traer nombres reales:
# no pegarla en el repo.
git -C "$M" fetch -q && git -C "$M" switch -q -c <rama-fix> origin/<rama-base> --no-track
sed -n "/raw_<sis>/,\$p" "$M/<dbt-proyecto>/models/std_<dominio>/__sources.yml"
