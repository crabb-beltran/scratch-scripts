# repo: <repo-artifacts> (solo lectura; desde la raíz del repo)
# Reemplazar antes de correrlo: <sis-1> <sis-2> <sis-3> (sistemas cuyas pruebas de conexión se comparan; en las dos listas `for`)
# 1) lista de columnas por sistema (deben ser idénticas)
for s in <sis-1> <sis-2> <sis-3>; do
  echo "== $s"
  grep -E "^\s*columns:" co/data_source/$s/all_tables/${s}_all_tables.yaml | sed -E "s/^\s*//"
done

# 2) typo y alias viejos en español (deben dar 1 = sin residuos)
grep -rnE 'whitout|consult_date|dias_sin_analizar|fecha_consulta' co/data_source/*/all_tables/ ; echo "residuos: $?"

# 3) cada alias del columns aparece en el query_string
for s in <sis-1> <sis-2> <sis-3>; do
  f=co/data_source/$s/all_tables/${s}_all_tables.yaml
  for c in $(grep -E "^\s*columns:" "$f" | sed -E "s/.*columns:\s*'?//; s/'?\s*$//" | tr ',' ' '); do
    printf '%s %-24s %s\n' "$s" "$c" "$(grep -ci "\b$c\b" "$f")"
  done
done | awk '$3<2 {print "FALTA:", $0}' ; echo "faltantes revisados"
