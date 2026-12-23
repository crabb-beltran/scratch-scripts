# Reemplazar antes de correrlo: <carpeta-scratch> y <sis> (sigla del sistema: carpeta de out/, respaldo, prefijo de los CSV y de tabla). Antes definir A y M con las rutas de los repos.
# Respalda out/<sis> en ../respaldos (la fecha del nombre es fija), verifica gen_ingestas.py, muestra la rama de cada repo y cruza columnas vs Gobierno (faltantes y sin policy).
cd <carpeta-scratch>/scripts
mkdir -p ../respaldos && cp -r out/<sis> ../respaldos/<sis>_20261222
ls ../respaldos/<sis>_20261222/in
py -3.15 verificar_gen.py gen_ingestas.py
git -C "$A" branch --show-current; git -C "$M" branch --show-current
py -3.15 - <<'PY'
import csv
D='out/<sis>/in/<sis>_'
def leer(f):
    b=open(D+f,'rb').read()
    try: t=b.decode('utf-8-sig')
    except UnicodeDecodeError: t=b.decode('cp1252')
    return list(csv.reader(t.splitlines(True), delimiter=max(';,', key=t.count)))
n=lambda x: x.strip().lower().split('.')[-1].removeprefix('<sis>_')
c=leer('columnas.csv'); h=c[0]; a,b=h.index('tabla'),h.index('columna')
C={(n(r[a]),n(r[b])) for r in c[1:] if len(r)>b}
g=leer('gobierno.csv')
i=next(j for j,r in enumerate(g) if 'Nombre Columna' in [x.strip() for x in r])
h=[x.strip() for x in g[i]]; t,k=h.index('Nombre Tabla'),h.index('Nombre Columna')
p=next(j for j,x in enumerate(h) if x.startswith('Policy'))
G={(n(r[t]),n(r[k])):r[p].strip() for r in g[i+1:] if len(r)>p}
print('coinciden:', len(C&set(G)), 'de', len(C), '| faltan:', sorted(C-set(G)))
print('sin policy:', [x for x in C&set(G) if not G[x]])
PY
