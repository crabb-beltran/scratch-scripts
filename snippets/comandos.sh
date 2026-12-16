# Reemplazar antes de correrlo: <sis>, <prefijo> (prefijo de las carpetas/tablas de ingesta) y en el `for` <tabla1> <tabla2> <tabla3>.
# Requiere $A = ruta del repo de artifacts. DESTRUCTIVO: el `checkout --` DESCARTA todos los cambios sin commit de
# co/data_source/<sis> (no solo las regex). Luego REEMPLAZA CUALQUIER línea `regex: ...` de cada YAML (no solo la de entrada)
# por `.*_<sis>_<prefijo><T>_AAAA-MM-DD\.csv$`. Sin .bak. Imprime las regex resultantes.
git -C "$A" checkout -- co/data_source/<sis>
for T in <tabla1> <tabla2> <tabla3>; do sed -i "s|regex: .*|regex: '.*_<sis>_<prefijo>${T}_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\\\\.csv\$'|" "$A/co/data_source/<sis>/<prefijo>$T/<sis>_<prefijo>$T.yaml"; done
grep -n "regex:" "$A"/co/data_source/<sis>/<prefijo><tabla1>*/*.yaml
