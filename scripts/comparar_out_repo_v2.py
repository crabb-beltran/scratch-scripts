"""Compara out/<sis>/out con los repos, columna por columna. Solo lee.
Uso (desde scripts): py comparar_out_repo_v2.py <artifacts> <data-models> <sis>
JSON y schema.yml se comparan por nombre de columna (tag, descripcion, tipo y orden); YAML y SQL, por linea."""
import os, re, sys, glob, json, difflib, collections, yaml
RUTA_A, RUTA_M, SIS = sys.argv[1:4]
NIVEL = {'HC': 3, 'SC': 2, 'NC': 1, 'IU': 0}
VISIBLE = ('description', 'policy_tags', 'policyTags', 'policy_tag')


def texto(p):
    return open(p, 'rb').read().decode('utf-8-sig').replace('\r\n', '\n')


def pares():
    base = os.path.join('out', SIS, 'out')
    for raiz, carpetas, archivos in os.walk(base):
        carpetas[:] = [c for c in carpetas if c != 'dev_merge']
        partes = raiz.replace('\\', '/').split('/')
        for a in archivos:
            for marca, repo in (('co', RUTA_A), ('models', RUTA_M)):
                if marca in partes:
                    rel = '/'.join(partes[partes.index(marca) - (marca == 'models'):] + [a])
                    if '/' + SIS + '/' in rel or '/' + SIS + '_' in rel:
                        yield os.path.join(raiz, a), os.path.join(repo, rel), rel
                    break


def campos(o, res):
    if isinstance(o, dict):
        if 'name' in o and 'type' in o:
            res.append(o)
        for v in o.values():
            campos(v, res)
    elif isinstance(o, list):
        for v in o:
            campos(v, res)
    return res


def columnas(p):
    if p.endswith('.json'):
        cs = campos(json.loads(texto(p)), [])
    else:
        cs = [c for m in (yaml.safe_load(texto(p)) or {}).get('models', []) for c in m.get('columns', [])]
    d = collections.OrderedDict()
    for c in cs:
        tag = ' '.join(re.findall(r'PT_\w+', json.dumps(c, default=str)))
        d[c['name']] = (tag, c.get('description'), json.dumps({k: v for k, v in c.items() if k not in VISIBLE}, sort_keys=True, default=str))
    return d


def nivel(t):
    m = re.match(r'PT_([A-Z]{2})_', t or '')
    return NIVEL.get(m.group(1), -1) if m else -1


res = collections.defaultdict(collections.Counter)
tags = collections.defaultdict(collections.Counter)
baja, orden, otros, vistos = [], [], [], set()
for gen, rep, rel in sorted(pares()):
    ext = 'schema.yml' if rel.endswith('schema.yml') else os.path.splitext(rel)[1]
    vistos.add(rel)
    if not os.path.exists(rep):
        res[ext]['nuevo'] += 1; print('NUEVO', rel); continue
    if ext in ('.json', 'schema.yml'):
        o, n = columnas(rep), columnas(gen)
        res[ext]['archivos'] += 1
        res[ext]['columnas'] += len(n)
        for c in n.keys() - o.keys(): otros.append(f'{rel}: columna nueva {c}')
        for c in o.keys() - n.keys(): otros.append(f'{rel}: columna quitada {c}')
        for c in o.keys() & n.keys():
            if o[c][0] != n[c][0]:
                res[ext]['tag distinto'] += 1
                tags[ext][f'{o[c][0]} -> {n[c][0]}'] += 1
                if nivel(n[c][0]) < nivel(o[c][0]) and ext == 'schema.yml':
                    baja.append(f'{rel.split("/")[-2]}.{c}: {o[c][0]} -> {n[c][0]}')
            res[ext]['descripcion distinta'] += o[c][1] != n[c][1]
            if o[c][2] != n[c][2]: otros.append(f'{rel}: otro atributo en {c}')
        if [c for c in o if c in n] != [c for c in n if c in o]: orden.append(rel)
    else:
        limpio = lambda p: [l for l in texto(p).splitlines() if 'dl2-gen' not in l and l.strip()]
        dif = [l for l in difflib.unified_diff(limpio(rep), limpio(gen), n=0, lineterm='') if l[0] in '+-' and l[:3] not in ('+++', '---')]
        res[ext]['cambia' if dif else 'igual'] += 1
        if dif and '/all_tables/' in rel: otros.append(f'{rel}: cambia (prueba de conexion, no se copia)')
        elif dif: otros += [f'{rel.split("/")[-1]}: {l[:110]}' for l in dif[:8]]
proyectos = [(RUTA_M, p + '/models') for p in os.listdir(RUTA_M) if os.path.isdir(os.path.join(RUTA_M, p, 'models'))]
for repo, d in [(RUTA_A, 'co/data_source/' + SIS)] + proyectos:
    for raiz, _, archivos in os.walk(os.path.join(repo, d)):
        for a in archivos:
            q = os.path.relpath(os.path.join(raiz, a), repo).replace('\\', '/')
            if ('/' + SIS + '/' in q or '/' + SIS + '_' in q) and q not in vistos: print('SOLO EN REPO', q)
print('== resumen')
for e, c in res.items(): print('  ', e, dict(c))
for e, c in tags.items():
    print('== tags', e)
    for k, v in c.most_common(): print('  ', v, k)
print('== bajan de nivel:', len(baja)); [print('  ', x) for x in baja]
print('== cambia el orden de columnas:', len(orden)); [print('  ', x) for x in orden]
print('== otros cambios:', len(otros)); [print('  ', x) for x in otros[:40]]
