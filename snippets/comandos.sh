# Reemplazar antes de correrlo: <rama-feature>, <sis>, <prefijo> (prefijo común de las carpetas/tablas de ingesta, ej. el que
# antecede al nombre de tabla), y en el `for` las tablas <tabla1> <tabla2> <tabla3>. Requiere $A = ruta del repo de artifacts.
# Cambia la regex del archivo de entrada de `.*<sis>_<prefijo><T>.*\.csv$` a `.*_<sis>_<prefijo><T>_AAAA-MM-DD\.csv$` (fecha
# obligatoria). EDITA IN-PLACE (sin .bak; git es el respaldo) y hace `pull` en la rama. Imprime las regex resultantes.
git -C "$A" switch -q <rama-feature> && git -C "$A" pull -q
for T in <tabla1> <tabla2> <tabla3>; do
  sed -i "s#regex: '\.\*<sis>_<prefijo>${T}\.\*\\\\\.csv\$'#regex: '.*_<sis>_<prefijo>${T}_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\\\\.csv\$'#" "$A/co/data_source/<sis>/<prefijo>${T}/<sis>_<prefijo>${T}.yaml"
done
grep -n "regex:" "$A"/co/data_source/<sis>/<prefijo><tabla1>*/*.yaml
