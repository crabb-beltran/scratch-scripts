# Reemplazar antes de correrlo: <sis> y <patron_tabla> (en las rutas out/<sis>/in/ y revision_<patron_tabla>.csv). Ejecutar desde scripts/.
cp out/<sis>/in/<sis>_columnas.csv out/<sis>/in/<sis>_columnas.csv.bak
python - <<'EOF'
import csv, io, contextlib, importlib.util
spec=importlib.util.spec_from_file_location('g','gen_ingestas.py'); g=importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
with contextlib.redirect_stdout(io.StringIO()): cat=g.load_catalogo(None)['tags']
rev={(x['tabla'],x['columna']):x['tag_final'].strip().upper() for x in csv.DictReader(open('out/<sis>/in/revision_<patron_tabla>.csv',encoding='utf-8-sig'),delimiter=';')}
mal=[f"{t}.{c}={v}" for (t,c),v in rev.items() if v not in cat]
if mal: raise SystemExit('tags fuera del catálogo: '+', '.join(mal))
p='out/<sis>/in/<sis>_columnas.csv'
r=list(csv.DictReader(open(p,encoding='utf-8-sig'),delimiter=';')); h=list(r[0]); n=0
for x in r:
    k=(x['tabla'],x['columna'])
    if k in rev and x['estado_gobierno']=='pendiente':
        x['policy_tag'],x['estado_gobierno']=rev[k],'dev'
        x['observaciones']=(x['observaciones']+' | ' if x['observaciones'] else '')+'tag revisado por DE (revision_<patron_tabla>)'
        n+=1
w=csv.DictWriter(open(p,'w',encoding='utf-8-sig',newline=''),fieldnames=h,delimiter=';'); w.writeheader(); w.writerows(r)
print('aplicadas',n)
EOF
python gen_ingestas.py <sis> 2>&1 | grep -E "Gobierno \(|resultado:|AVISO"
