# Reemplazar antes de correrlo: <sis> y <patron_tabla> (parte del nombre de la tabla en columnas.csv).
# Ejecutar desde scripts/. Solo lee: lista las columnas incluidas que aún no están `aprobado` por Gobierno
# (tabla | columna | incluir | policy_tag | estado_gobierno | responsable | observaciones). Las observaciones pueden traer nombres reales: no pegarlas en el repo.
python - <<'PYEOF'
import csv
r=list(csv.DictReader(open('out/<sis>/in/<sis>_columnas.csv',encoding='utf-8-sig'),delimiter=';'))
k=[c for c in ('tabla','columna','incluir','policy_tag','estado_gobierno','responsable','observaciones') if c in r[0]]
for x in r:
    if '<patron_tabla>' in x['tabla'] and x.get('incluir')!='no' and x.get('estado_gobierno')!='aprobado':
        print(' | '.join(x[c] for c in k))
PYEOF
