"""Revisa lo generado en out/<sis>/out contra las ramas activas. Solo lee; no imprime valores de configuracion.
Uso (desde scripts): py revisar_tags.py <artifacts> <data-models> <sis>
Empareja archivos por carpeta de tabla + nombre de archivo, sin depender de la ruta de out/."""
import os, re, sys, glob, json, collections, difflib, yaml
A, M, S = sys.argv[1:4]
NIV = {'HC': 3, 'SC': 2, 'NC': 1, 'IU': 0}


def texto(p): return open(p, 'rb').read().decode('utf-8-sig').replace('\r\n', '\n')


def indice(base, exts):
    d = {}
    for raiz, dirs, fs in os.walk(base):
        dirs[:] = [x for x in dirs if x not in ('dev_merge', '.git', 'all_tables')]
        for f in fs:
            if f.endswith(exts): d[os.path.basename(raiz), f] = os.path.join(raiz, f)
    return d


def campos(o, r):
    if isinstance(o, dict):
        if 'name' in o and 'type' in o: r.append(o)
        for v in o.values(): campos(v, r)
    elif isinstance(o, list):
        for v in o: campos(v, r)
    return r


def cols(p):
    t = texto(p)
    cs = campos(json.loads(t), []) if p.endswith('.json') else [c for m in (yaml.safe_load(t) or {}).get('models', []) for c in m.get('columns', [])]
    return {c['name'].lower(): (' '.join(re.findall(r'PT_\w+', json.dumps(c, default=str))), str(c.get('description') or '')) for c in cs}


def niv(t): return NIV.get(t[3:5], -1)


out = os.path.join('out', S, 'out')
gj, rj = indice(out, '.json'), indice(os.path.join(A, 'co', 'data_source', S), '.json')
gm = {k: v for k, v in indice(out, ('.sql', '.yml')).items() if k[0].startswith(S + '_')}
rm = {k: v for base in glob.glob(os.path.join(M, '*', 'models')) for k, v in indice(base, ('.sql', '.yml')).items() if k[0].startswith(S + '_')}
print('json generados/repo:', len(gj), len(rj), '| modelos generados/repo:', len(gm), len(rm))
print('sin pareja:', sorted(set(gj) ^ set(rj)) + sorted(set(gm) ^ set(rm)))
print('== SQL con cambios')
for k in sorted(set(gm) & set(rm)):
    if k[1].endswith('.sql'):
        a, b = ([l for l in texto(p).splitlines() if 'dl2-gen' not in l and l.strip()] for p in (rm[k], gm[k]))
        d = [l for l in difflib.unified_diff(a, b, n=0, lineterm='') if l[0] in '+-' and l[:3] not in ('+++', '---')]
        if d: print('  ', k[1], len(d)); [print('      ', l[:110]) for l in d[:4]]
usadas, raw_std, cambios, otras = set(), [], [], []
for k in sorted(set(gm) & set(rm)):
    if k[1] != 'schema.yml': continue
    o, n = cols(rm[k]), cols(gm[k])
    j = next((cols(p) for q, p in gj.items() if S + '_' + q[0] == k[0] or q[0] == k[0]), {})
    for c, (t, d) in n.items():
        usadas |= set(t.split())
        if c in j and j[c][0] != t: raw_std.append(f'{k[0]}.{c}: raw {j[c][0]} / std {t}')
        if c in o and o[c][0] != t: cambios.append((k[0], c, o[c][0], t, d))
    otras += [f'{k[0]}.{c}' for c in set(o) ^ set(n)]
for p in gj.values(): usadas |= {x for t, _ in cols(p).values() for x in t.split()}
print('== raw y std con tag distinto:', len(raw_std)); [print('  ', x) for x in raw_std[:15]]
print('== columnas agregadas o quitadas en std:', len(otras)); [print('  ', x) for x in otras[:15]]
for nombre, p in (('variables.yaml', os.path.join(A, 'co', 'variables.yaml')), ('dbt_project.yml', os.path.join(M, 'dbt_project.yml'))):
    t = texto(p)
    f = [(x, len(re.findall(r'(?m)^[ \t]*(?:-[ \t]*)?' + x + r'[ \t]*:[ \t]*(?![#\s])(?!\'\'|"")\S', t))) for x in sorted(usadas)]
    print(f'== {nombre}: {len(usadas)} tags usados; sin valor en dev y prd:', [x for x in f if x[1] < 2])
b = [x for x in cambios if niv(x[3]) < niv(x[2])]
print('== std: tags que cambian:', len(cambios), '| suben:', sum(niv(x[3]) > niv(x[2]) for x in cambios), '| bajan:', len(b))
for t, c, a, n, d in sorted(b, key=lambda x: (x[2], x[0])): print(f'   {a[3:]} -> {n[3:]} | {t[len(S)+1:]}.{c} | {" ".join(d.split())[:60]}')
