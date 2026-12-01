# repo: <repo-artifacts> · rama <rama-trabajo>-dev (MERGING)
# Reemplazar antes de correrlo: <PREFIJO> (prefijo de las llaves a ajustar en variables.yaml)
python - <<'EOF'
import re, subprocess
def bloques(ls):
    hdr = [(i, m.group(1)) for i, l in enumerate(ls) if (m := re.match(r"^\s*-?\s*['\"]?(co-dev|co-prd)['\"]?:\s*(#.*)?$", l))]
    return {env: (i, hdr[n + 1][0] if n + 1 < len(hdr) else len(ls)) for n, (i, env) in enumerate(hdr)}
k = lambda l: (re.match(r'^\s*([A-Z][A-Z0-9_]*):', l) or [None, None])[1]
ref = subprocess.run(['git', 'show', 'origin/co-dev:co/variables.yaml'], capture_output=True, text=True, encoding='utf-8').stdout.splitlines()
cur = open('co/variables.yaml', encoding='utf-8').read().splitlines()
rb = bloques(ref); ref_dev = ref[rb['co-dev'][0]:rb['co-dev'][1]]; ref_prd = {k(l) for l in ref[rb['co-prd'][0]:rb['co-prd'][1]]}
# 1) quitar de co-prd las <PREFIJO> que co-dev (origin) no tiene en su bloque co-prd
b = bloques(cur); i0, i1 = b['co-prd']
quitadas = [j for j in range(i0, i1) if (x := k(cur[j])) and x.startswith('<PREFIJO>_') and x not in ref_prd]
for j in reversed(quitadas): del cur[j]
# 2) insertar en co-dev, anclando dentro del bloque co-dev
n = 0
for i, l in enumerate(ref_dev):
    x = k(l)
    if not (x and x.startswith('<PREFIJO>_')): continue
    b = bloques(cur); d0, d1 = b['co-dev']; tiene = {k(y) for y in cur[d0:d1]}
    if x in tiene: continue
    prev = next((k(y) for y in reversed(ref_dev[:i]) if k(y) and k(y) in tiene), None)
    pos = next((j + 1 for j in range(d0, d1) if k(cur[j]) == prev), None)
    if pos is None: print('sin ancla:', x); continue
    cur.insert(pos, l); n += 1
open('co/variables.yaml', 'w', encoding='utf-8', newline='\n').write('\n'.join(cur) + '\n')
print(len(quitadas), 'quitadas de co-prd ·', n, 'insertadas en co-dev')
EOF
git diff origin/co-dev -- co/variables.yaml | grep -cE '^[-+]\s+<PREFIJO>_'
python ci/checks/run_checks.py --base origin/co-dev --checks keys,parity,dup,syntax,render 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140
