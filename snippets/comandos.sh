# repo: <repo-artifacts> · rama <rama-trabajo>-dev
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <rama-trabajo> · <PREFIJO> (prefijo de las llaves a restaurar desde co-dev)
cd "<ruta-repos>/<repo-artifacts>"
python - <<'EOF'
import re, subprocess
ref = subprocess.run(['git','show','origin/co-dev:co/variables.yaml'], capture_output=True, text=True, encoding='utf-8').stdout.splitlines()
cur = open('co/variables.yaml', encoding='utf-8').read().splitlines()
k = lambda l: (re.match(r'^\s*([A-Z][A-Z0-9_]*):', l) or [None, None])[1]
tienen = {k(l) for l in cur}
n = 0
for i, l in enumerate(ref):
    if k(l) and k(l).startswith('<PREFIJO>_') and k(l) not in tienen:
        prev = next((k(x) for x in reversed(ref[:i]) if k(x) and k(x) in tienen), None)
        pos = next((j + 1 for j, x in enumerate(cur) if k(x) == prev), None)
        if pos is None: print('sin ancla:', k(l)); continue
        cur.insert(pos, l); tienen.add(k(l)); n += 1
open('co/variables.yaml', 'w', encoding='utf-8', newline='\n').write('\n'.join(cur) + '\n')
print(n, 'llaves <PREFIJO> restauradas')
EOF
git diff origin/co-dev -- co/variables.yaml | grep -cE '^-\s+<PREFIJO>_'
python ci/checks/run_checks.py --base origin/co-dev --checks keys,parity,dup,syntax,render 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140
