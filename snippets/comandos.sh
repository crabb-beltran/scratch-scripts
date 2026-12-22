# Reemplazar antes de correrlo: <carpeta-scratch> (carpeta de trabajo) y <sis> (sigla del sistema, en la ruta y prefijo de los CSV).
# Solo lectura: cruza <sis>_columnas.csv (nuestro) con <sis>_gobierno.csv por (tabla, columna) y reporta faltantes, sobrantes, repetidas y columnas sin policy.
cd <carpeta-scratch>
py -3.15 - <<'PY'
import csv, collections
D='scripts/out/<sis>/in/<sis>_'
def leer(f):
    b=open(D+f,'rb').read()
    try: t=b.decode('utf-8-sig')
    except UnicodeDecodeError: t=b.decode('cp1252')
    return list(csv.reader(t.splitlines(True), delimiter=max(';,', key=t.count)))
n=lambda x: x.strip().lower().split('.')[-1]
c=leer('columnas.csv'); h=c[0]; a,b=h.index('tabla'),h.index('columna')
C={(n(r[a]),n(r[b])) for r in c[1:] if len(r)>b}
g=leer('gobierno.csv')
i=next(j for j,r in enumerate(g) if 'Nombre Columna' in [x.strip() for x in r])
h=[x.strip() for x in g[i]]; t,k=h.index('Nombre Tabla'),h.index('Nombre Columna')
p=next(j for j,x in enumerate(h) if x.startswith('Policy'))
f=[r for r in g[i+1:] if len(r)>p and r[k].strip()]
G=collections.Counter((n(r[t]),n(r[k])) for r in f)
print('GOBIERNO', len(f), '| sin policy:', sum(not r[p].strip() for r in f), '| repetidas:', sum(v>1 for v in G.values()))
print('coinciden:', len(C&set(G)), 'de', len(C))
print('tablas solo nuestras:', sorted({x for x,_ in C}-{x for x,_ in G}))
print('tablas solo Gobierno:', sorted({x for x,_ in G}-{x for x,_ in C}))
print('columnas sin Gobierno por tabla:', dict(collections.Counter(x for x,_ in C-set(G))))
print('columnas solo en Gobierno por tabla:', dict(collections.Counter(x for x,_ in set(G)-C)))
PY
