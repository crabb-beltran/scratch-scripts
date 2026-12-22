# Reemplazar antes de correrlo: <carpeta-scratch> (carpeta de trabajo) y <sis> (sigla del sistema; aparece en el find, la ruta y el nombre del CSV).
# Solo lectura: lista los CSV de <sis>/in y resume <sis>_columnas.csv (filas, conteo por estado_gobierno, sin descripcion y encabezados). Delimitador ";".
cd <carpeta-scratch>
find . -path '*<sis>/in/*' -name '*.csv' -exec ls -l {} +
py -3.15 - <<'PY'
import csv, glob, collections
for f in glob.glob('**/<sis>/in/<sis>_columnas.csv', recursive=True):
    with open(f, encoding='utf-8-sig', newline='') as h:
        filas = list(csv.DictReader(h, delimiter=';'))
    print(f, '| filas:', len(filas))
    print(collections.Counter(r.get('estado_gobierno') for r in filas))
    print('sin descripcion:', sum(not (r.get('descripcion') or '').strip() for r in filas))
    print('columnas del csv:', list(filas[0]) if filas else [])
PY
