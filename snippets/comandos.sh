# Reemplazar antes de correrlo: <carpeta-scratch> (carpeta de trabajo) y <sis> (sigla del sistema: ruta, prefijo de los CSV y prefijo de tabla que se ignora al comparar).
# Solo lectura: cruza <sis>_columnas.csv con <sis>_gobierno.csv y reporta faltantes, repetidas (y si difieren en policy, clasificacion o descripcion) y columnas sin policy.
cd <carpeta-scratch>
py -3.15 - <<'PY'
import csv, collections
D='scripts/out/<sis>/in/<sis>_'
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
col=lambda s: next(j for j,x in enumerate(h) if x.startswith(s))
P,L,S=col('Policy'),col('Clasific'),col('Descripci')
G=collections.defaultdict(list)
for j,r in enumerate(g[i+1:], i+2):
    if len(r)>max(P,L,S) and (n(r[t]),n(r[k])) in C:
        G[n(r[t]),n(r[k])].append((j,r[P].strip(),r[L].strip(),r[S].strip()))
print('coinciden:', len(G), 'de', len(C), '| faltan:', sorted(C-set(G))[:10])
R={x:v for x,v in G.items() if len(v)>1}
dif=lambda m: [x for x,v in R.items() if len({y[m].lower() for y in v})>1]
print('repetidas:', len(R), '| filas 1a:', min((v[0][0] for v in R.values()),default=0), '-', max((v[0][0] for v in R.values()),default=0), '| filas 2a:', min((v[1][0] for v in R.values()),default=0), '-', max((v[1][0] for v in R.values()),default=0))
print('por tabla:', dict(collections.Counter(x for x,_ in R)))
print('distinta policy:', len(dif(1)), '| distinta clasificacion:', len(dif(2)), '| distinta descripcion:', len(dif(3)))
for x in dif(1)[:20]: print('  ', *x, [y[1] for y in R[x]])
print('sin policy:', [x for x,v in G.items() if not all(y[1] for y in v)])
PY
