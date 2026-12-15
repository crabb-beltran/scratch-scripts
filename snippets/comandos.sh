# Reemplazar antes de correrlo: <sis> (código del generador), <tabla1..3> (llaves de columnas.csv: <sis>_<tabla>),
# <col_partition> / <col_carga> (columnas calculadas en la extracción) y <col_origen_fecha> (columna de la fuente AAAAMM)
# Ejecutar desde scripts/. Completa `expresion` solo donde está vacía (no pisa lo editado) y deja .bak.
cp out/<sis>/in/<sis>_columnas.csv out/<sis>/in/<sis>_columnas.csv.bak
python - <<'PYEOF'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
E={'<col_partition>':"TO_CHAR(LAST_DAY(TO_DATE(<col_origen_fecha>,'YYYYMM')),'YYYY-MM-DD')",
   '<col_carga>':"TO_CHAR(SYSDATE,'YYYY-MM-DD')"}
T={'<tabla1>','<tabla2>','<tabla3>'}
with open(p,encoding='utf-8-sig',newline='') as f: r=list(csv.DictReader(f,delimiter=';')); h=r and list(r[0].keys())
n=0
for x in r:
    if x['tabla'] in T and x['columna'] in E and not x['expresion']:
        x['expresion']=E[x['columna']]; n+=1
with open(p,'w',encoding='utf-8',newline='') as f:
    w=csv.DictWriter(f,fieldnames=h,delimiter=';',lineterminator='\n'); w.writeheader(); w.writerows(r)
print('actualizadas',n)
PYEOF
# verificación: tabla, columna y expresión (campos 1, 3 y 6)
grep -E ';(<col_partition>|<col_carga>);' out/<sis>/in/<sis>_columnas.csv | cut -d';' -f1,3,6
head -2 out/<sis>/in/<sis>_ddl.csv
