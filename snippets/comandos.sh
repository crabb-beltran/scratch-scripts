# repo: <repo-artifacts> (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts>
cd "<ruta-repos>/<repo-artifacts>"
git fetch -q origin
git diff --stat origin/co-dev -- co/variables.yaml
git diff origin/co-dev -- co/variables.yaml | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sed -E 's/:.*/: …/'
