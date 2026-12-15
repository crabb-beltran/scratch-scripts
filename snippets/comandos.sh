# Reemplazar antes de correrlo: <sis>, <patron_tabla>, <col_partition> / <col_carga> (columnas técnicas calculadas) y
# <col_devuelta> / <tag_devuelto> (columna devuelta por Gobierno cuya clasificación se mantiene en el equipo).
# Ejecutar desde scripts/. Pasa a `dev` solo columnas incluidas en `pendiente` de las tablas que coinciden; hacer cp .bak antes.
python - <<'PYEOF'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
with open(p,encoding='utf-8-sig',newline='') as f: r=list(csv.DictReader(f,delimiter=';')); h=list(r[0].keys())
n=0
for x in r:
    if '<patron_tabla>' not in x['tabla'] or x.get('incluir')=='no' or x['estado_gobierno']!='pendiente': continue
    if x['columna'] in ('<col_partition>','<col_carga>'):
        x['estado_gobierno']='dev'; x['policy_tag']='PT_IU_OTHERS'
        x['observaciones']='columna técnica calculada (expresion); pendiente incluir en productivización de Gobierno'; n+=1
    elif x['columna']=='<col_devuelta>' and x['policy_tag']=='<tag_devuelto>':
        x['estado_gobierno']='dev'; n+=1          # conserva la observación del devuelto como traza
with open(p,'w',encoding='utf-8',newline='') as f:
    w=csv.DictWriter(f,fieldnames=h,delimiter=';',lineterminator='\n'); w.writeheader(); w.writerows(r)
print('a dev',n)
PYEOF
python gen_ingestas.py <sis> 2>&1 | grep -E "resultado:"
grep -E "^\| <sis>_<patron_tabla>" out/<sis>/out/ESTADO.md | cut -c1-300
