# Reemplazar antes de correrlo: <sis>, <tabla1..3> (llaves de columnas.csv: <sis>_<tabla>), <col_partition> / <col_carga>
# (columnas calculadas en la extracción) y <col_origen_fecha> (columna de la fuente con el periodo AAAAMM).
# Ejecutar desde scripts/. Completa `expresion` solo donde está vacía (no pisa lo editado). Sin .bak: hacerlo antes si hace falta.
python - <<'PYEOF'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
E={'<col_partition>':"TO_CHAR(LAST_DAY(TO_DATE(<col_origen_fecha>,'YYYYMM')),'YYYY-MM-DD')",
   '<col_carga>':"TO_CHAR(SYSDATE,'YYYY-MM-DD')"}
T={'<tabla1>','<tabla2>','<tabla3>'}
with open(p,encoding='utf-8-sig',newline='') as f: r=list(csv.DictReader(f,delimiter=';')); h=list(r[0].keys())
n=0
for x in r:
    if x['tabla'] in T and x['columna'] in E and not x['expresion']:
        x['expresion']=E[x['columna']]; n+=1
with open(p,'w',encoding='utf-8',newline='') as f:
    w=csv.DictWriter(f,fieldnames=h,delimiter=';',lineterminator='\n'); w.writeheader(); w.writerows(r)
print('actualizadas',n)
PYEOF
# regenerar y revisar: Gobierno, resultado, catálogo; columnas inexistentes en la fuente; pendientes de Gobierno / tag fuera del catálogo
python gen_ingestas.py <sis> 2>&1 | grep -E "Gobierno \(|resultado:|catálogo:"
grep -oE "no existen en la fuente: [^(]*" out/<sis>/out/ESTADO.md
grep -oE "columnas pendientes de Gobierno[^<|]*|fuera del catálogo en [0-9]+ columnas" out/<sis>/out/ESTADO.md
