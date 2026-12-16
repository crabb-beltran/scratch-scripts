# Reemplazar antes de correrlo: <sis> y <patron_tabla> (texto que debe contener el nombre de las tablas a revisar).
# Ejecutar desde scripts/. Solo lee <sis>_columnas.csv: de las columnas incluidas (incluir != no) en estado_gobierno=pendiente
# cuenta por tabla, por policy_tag actual y por tipo de motivo (los textos del motivo son los del generador; si cambian, caen
# en 'otro'). Requiere las columnas tabla, incluir, estado_gobierno, policy_tag y motivo. La salida puede traer nombres reales:
# no pegarla en el repo.
python - <<'PY'
import csv
from collections import Counter
r=[x for x in csv.DictReader(open('out/<sis>/in/<sis>_columnas.csv',encoding='utf-8-sig'),delimiter=';')
   if '<patron_tabla>' in x['tabla'] and x.get('incluir')!='no' and x['estado_gobierno']=='pendiente']
print('pendientes por tabla:',dict(Counter(x['tabla'] for x in r)))
print('policy_tag actual:',dict(Counter(x['policy_tag'] for x in r)))
def tipo(m):
    for k in ('no existe en catálogo','columna nueva','ambiguo','escalar','no existe en el DDL'):
        if k in m: return k
    return 'otro'
print('motivo:',dict(Counter(tipo(x['motivo']) for x in r)))
PY
