# repo: <repo-artifacts> (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <sis> (carpeta del sistema en data_source)
cd "<ruta-repos>/<repo-artifacts>"
git ls-tree -r --name-only origin/co-dev -- co/data_source/<sis> | grep -E '\.ya?ml$' | while read f; do
  printf '%-45s ' "$(basename "$f")"
  git show "origin/co-dev:$f" | grep -E '^\s*(regex|scheduling|max_active_runs):' | tr -s ' ' | tr '\n' ' '
  echo
done
