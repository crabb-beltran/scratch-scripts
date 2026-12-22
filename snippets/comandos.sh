# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama de ingesta, feature/DL2-<CLAVE>-<TICKET>-ingesta-<sis>). Antes definir A=<carpeta-repos>/<repo-artifacts>. Requiere PyYAML y el worktree ../wt-<sis> del bloque de prueba.
# Solo lectura: compara co/data_source/<sis> con la rama original (sin all_tables), repite la simulacion de merge del worktree y lista las variables usadas que faltan o estan vacias en co-prd. Imprime nombres, no valores.
cd "$A"
B=origin/<rama-feature>
echo "== diferencias con la rama original (debe ser nada)"
git diff --stat $B -- co/data_source/<sis> ':!co/data_source/<sis>/all_tables'
echo "== prueba de la opcion A"
git -C ../wt-<sis> log --oneline -2
git -C ../wt-<sis> merge-tree --write-tree --name-only origin/co-prd HEAD
py -3.15 - <<'PY'
import re, glob, subprocess, yaml
def plano(v,o):
    if isinstance(v,dict):
        for k,x in v.items():
            if isinstance(x,(dict,list)): plano(x,o)
            else: o[str(k)]=x
    elif isinstance(v,list):
        for x in v: plano(x,o)
    return o
def buscar(d,b):
    if isinstance(d,dict):
        if b in d: return plano(d[b],{})
        if b in [x for x in d.values() if isinstance(x,str)]: return plano(d,{})
    for x in (d.values() if isinstance(d,dict) else d if isinstance(d,list) else []):
        r=buscar(x,b)
        if r: return r
    return {}
def git(ref):
    t=subprocess.run(['git','show',ref+':co/variables.yaml'],capture_output=True,check=True).stdout.decode('utf-8')
    d=yaml.safe_load(t); return {b:buscar(d,b) for b in ('co-dev','co-prd')}
F={'co-prd':git('origin/co-prd'),'rama':git('origin/<rama-feature>'),'co-dev':git('origin/co-dev')}
for n,v in F.items(): print(n,'llaves por bloque:',{b:len(x) for b,x in v.items()})
U=set()
for f in glob.glob('co/data_source/<sis>/**/*.*', recursive=True):
    t=open(f,encoding='utf-8').read()
    U|=set(re.findall(r'\{([A-Z][A-Z0-9_]+)\}',t) if f.endswith('.yaml') else re.findall(r'<([A-Z][A-Z0-9_]+)>',t))
e=lambda d,k: 'falta' if k not in d else ('vacia' if d[k] in (None,'') else 'ok')
print('llaves usadas:', len(U))
for k in sorted(U):
    x={n:(e(v['co-dev'],k),e(v['co-prd'],k)) for n,v in F.items()}
    if x['co-prd']!=('ok','ok'): print(' ',k,x)
print('fin')
PY
