# Reemplazar antes de correrlo: <carpeta-scratch> y <sis> (sigla del sistema: argumento del generador, rutas de out/, log y prefijo de tabla). Antes definir A y M con las rutas de los repos.
# Corre el generador (ESCRIBE en out/<sis>) con log en ../respaldos, filtra el log, muestra estado de tablas y de columnas no aprobadas, y el git status de ambos repos.
cd <carpeta-scratch>/scripts
py -3.15 gen_ingestas.py <sis> > ../respaldos/<sis>_gen_20261223.log 2>&1; echo "salida: $?"
grep -E 'Gobierno \(|migraci|resultado:|AVISO|repetidas|Traceback|Error' ../respaldos/<sis>_gen_20261223.log | cut -c1-220
echo "== estado de las tablas"
grep -oE '^\| <sis>_[^|]*\| (LISTO PRD|LISTO|BORRADOR|SIN FUENTE) \|' out/<sis>/out/ESTADO.md
echo "== estado de las columnas"
py -3.15 - <<'PY'
import csv, collections
f=list(csv.DictReader(open('out/<sis>/in/<sis>_columnas.csv',encoding='utf-8-sig',newline=''),delimiter=';'))
print(collections.Counter((r['estado_gobierno'],r['responsable']) for r in f))
for r in f:
    if r['estado_gobierno']!='aprobado': print(' ',r['tabla'],r['columna'],r['policy_tag'],'|',(r['motivo'] or r['observaciones'])[:110])
PY
git -C "$A" status -s | head; git -C "$M" status -s | head
