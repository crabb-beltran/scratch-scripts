# Reemplazar antes de correrlo: <sis> (sigla del sistema), <rama-feature> (rama de ingesta) y <dbt-proyecto>. Antes definir M=<carpeta-repos>/<repo-models>. Requiere PyYAML y git >= 2.38.
# Worktree desacoplado de la rama, dbt_project.yml como en co-prd, commit de prueba y merge simulado. Lista las definiciones del source raw_<sis> en el resultado y las vars usadas que faltan en dbt_project.yml. Deja el worktree creado.
cd "$M"
git worktree add --detach ../wt-<sis>-m origin/<rama-feature>
cd ../wt-<sis>-m
git checkout origin/co-prd -- dbt_project.yml
git commit -qm "prueba local"
git merge-tree --write-tree --name-only origin/co-prd HEAD
T=$(git merge-tree --write-tree origin/co-prd HEAD | head -1)
echo "== source raw_<sis> (debe salir una sola vez)"
git grep -nE 'name: *raw_<sis>' $T -- <dbt-proyecto>/models | cut -d: -f2-
py -3.15 - <<'PY'
import re, glob, yaml
v=yaml.safe_load(open('dbt_project.yml',encoding='utf-8'))['vars']; a=v['ambientes']
fs=[f for f in glob.glob('<dbt-proyecto>/models/**/*.*',recursive=True) if re.search(r'[\\/]<sis>_',f)]
fs+=glob.glob('<dbt-proyecto>/models/std_customer/__sources.yml')
U={}
for f in fs:
    for k in re.findall(r"var\(\s*['\"](\w+)['\"]\s*\)",open(f,encoding='utf-8').read()): U.setdefault(k,f)
U={k:f for k,f in U.items() if k not in('information_date','extraction_date','source')}
print('archivos:',len(fs),'| vars usadas:',len(U))
for k,f in sorted(U.items()):
    s=['comun'] if k in v else [e for e in('dev','prd') if a[e].get(k) not in(None,'')]
    if s not in(['comun'],['dev','prd']): print('  FALTA',k,'| esta en:',s,'|',f)
print('carpetas:',sorted({re.split(r'[\\/]',f)[2] for f in fs}))
print('fin')
PY
cd "$M"
