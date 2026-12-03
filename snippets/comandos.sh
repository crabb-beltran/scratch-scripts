# repo: <repo-artifacts> (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <sis> (sistema a excluir del conteo)
cd "<ruta-repos>/<repo-artifacts>"
git fetch -q origin
git ls-tree -r --name-only origin/co-dev -- co/data_source | grep -E '\.ya?ml$' | grep -v '/<sis>/' |
while read f; do git show "origin/co-dev:$f" | grep -E '^\s*scheduling:' | sed -E "s/.*scheduling:\s*//; s/['\"]//g"; done |
sort | uniq -c | sort -k3,3n -k2,2n
