# Reemplazar antes de correrlo: <sis>, <tabla2> y <tabla3> (nombres completos de las tablas a vaciar), <col_partition> y
# <col_carga> (columnas calculadas), <patron_tabla> (carpetas de ingesta que coinciden). Ejecutar desde scripts/.
# Vacia `expresion` de esas columnas en <sis>_columnas.csv (para que gen use su valor por defecto), regenera y revisa
# en out/ si el alias sigue saliendo. Modifica el CSV in-place (sin .bak): haz copia antes. Las consultas pueden traer
# nombres reales: no pegarlas en el repo.
python - <<'PY'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
with open(p,encoding='utf-8-sig',newline='') as f: r=list(csv.DictReader(f,delimiter=';')); h=list(r[0].keys())
n=0
for x in r:
    if x['tabla'] in ('<tabla2>','<tabla3>') and x['columna'] in ('<col_partition>','<col_carga>'):
        x['expresion']=''; n+=1
with open(p,'w',encoding='utf-8',newline='') as f:
    w=csv.DictWriter(f,fieldnames=h,delimiter=';',lineterminator='\n'); w.writeheader(); w.writerows(r)
print('vaciadas',n)
PY
python gen_ingestas.py <sis> 2>&1 | grep -E "resultado:"
grep -n "AS <col_partition>\|AS <col_carga>" out/<sis>/out/artifacts/co/data_source/<sis>/<patron_tabla>*/*.yaml
