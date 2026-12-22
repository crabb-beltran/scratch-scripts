# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama de ingesta, feature/DL2-<CLAVE>-<TICKET>-ingesta-<sis>). Antes definir A=<carpeta-repos>/<repo-artifacts>. Requiere PyYAML.
# OJO: la primera línea de git RENOMBRA la rama actual a <rama-feature>-v2.
# Después solo lee: lista las variables usadas en co/data_source/<sis> que faltan o están vacías (dev, prd) en co/variables.yaml local, comparando con la rama vieja y co-dev. Imprime nombres, no valores.
cd "$A"
git branch -m <rama-feature>-v2
git branch --show-current
py -3.15 - <<'PY'
import re, glob, subprocess, yaml
def bloques(t):
    d=yaml.safe_load(t)
    return {b: d.get(b) or {} for b in ('co-dev','co-prd')}
def git(ref): return bloques(subprocess.run(['git','show',ref+':co/variables.yaml'],capture_output=True,check=True).stdout.decode('utf-8'))
F={'actual':bloques(open('co/variables.yaml',encoding='utf-8').read()),
   'rama_vieja':git('origin/<rama-feature>'),'co-dev':git('origin/co-dev')}
U=set()
for f in glob.glob('co/data_source/<sis>/**/*.*', recursive=True):
    t=open(f,encoding='utf-8').read()
    U|=set(re.findall(r'\{([A-Z][A-Z0-9_]+)\}',t) if f.endswith('.yaml') else re.findall(r'<([A-Z][A-Z0-9_]+)>',t))
e=lambda d,k: 'falta' if k not in d else ('vacia' if d[k] in (None,'') else 'ok')
print('llaves usadas:', len(U))
for k in sorted(U):
    x={n:(e(v['co-dev'],k),e(v['co-prd'],k)) for n,v in F.items()}
    if x['actual']!=('ok','ok'): print(k, '| [dev,prd]', x)
PY
