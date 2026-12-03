# repo: <repo-artifacts> · rama nueva desde co-dev (cambio exclusivo de dev, gitflow §6)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <rama-fix> · <sis> · <tabla> (carpeta de la ingesta a ajustar)
cd "<ruta-repos>/<repo-artifacts>"
git fetch -q origin && git switch -q -c <rama-fix> origin/co-dev --no-track
F=$(git ls-files co/data_source/<sis> | grep '<tabla>/.*\.yaml$' | head -1); echo $F
python - "$F" <<'EOF'
import sys, re
p = sys.argv[1]; t = open(p, encoding='utf-8').read()
n = re.sub(r"\n[ \t]*- key: '?csv\.encoding'?\n[ \t]*value: [^\n]*", "", t)
print('líneas quitadas:', t.count('\n') - n.count('\n')); open(p, 'w', encoding='utf-8', newline='\n').write(n)
EOF
git diff --stat
