# Reemplazar antes de correrlo: <sis>, <patron_tabla> (nombre del CSV de revisión), <regex_cols1..3> (regex sobre el nombre de
# columna, en MAYÚSCULAS, aplicadas con re.match desde el inicio: ej. ^(COL_A|COL_B_\w+)$) y <tag1..3> (policy tag que les
# corresponde), <col_carga> y <col_partition> (columnas calculadas -> PT_IU_OTHERS). Ejecutar desde scripts/.
# EDITA IN-PLACE out/<sis>/in/revision_<patron_tabla>.csv (hace .bak antes): fija tag_final según la PRIMERA regla que coincida;
# las columnas sin regla conservan su tag_final y se listan en 'sin regla'. Es solo ayuda de revisión: NO toca <sis>_columnas.csv.
# Los .bak se pisan si lo corres dos veces (el segundo respaldo ya trae los cambios del primero). El CSV y la salida traen
# nombres reales: no subirlos al repo.
cp out/<sis>/in/revision_<patron_tabla>.csv out/<sis>/in/revision_<patron_tabla>.csv.bak
python - <<'PY'
import csv, re
from collections import Counter
p='out/<sis>/in/revision_<patron_tabla>.csv'
reglas=[(r'<regex_cols1>','<tag1>'),
        (r'<regex_cols2>','<tag2>'),
        (r'<regex_cols3>','<tag3>'),
        (r'^(<col_carga>|<col_partition>)$','PT_IU_OTHERS')]
r=list(csv.DictReader(open(p,encoding='utf-8-sig'),delimiter=';')); h=list(r[0]); sin=[]
for x in r:
    t=next((v for k,v in reglas if re.match(k,x['columna'].strip().upper())),None)
    if t: x['tag_final']=t
    else: sin.append(f"{x['tabla']}.{x['columna']}={x['tag_final']}")
w=csv.DictWriter(open(p,'w',encoding='utf-8-sig',newline=''),fieldnames=h,delimiter=';'); w.writeheader(); w.writerows(r)
print(Counter(x['tag_final'] for x in r)); print('sin regla:',sin or 'ninguna')
PY
