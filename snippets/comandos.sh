# Reemplazar antes de correrlo: <sis>, <tabla> (nombre de tabla tal cual en ESTADO.md: <sis>_<tabla>), <rama-prd> (rama productiva de DL 2.0)
# Ejecutar desde scripts/. Solo lee: muestra una línea por pendiente/aviso de la tabla en ESTADO.md (el separador <br> pasa a salto
# de línea) y oculta los AVISO de llaves que existen en <rama-prd> con otro valor (ruido esperado cuando la fuente DL 2.0 difiere).
grep -E "^\| <sis>_<tabla> " out/<sis>/out/ESTADO.md | sed 's/<br>/\n  /g' | grep -v "AVISO .* existe en <rama-prd> con otro valor"
