# desde: <ruta-scratch>/scripts (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <sis> (sistema, en out/<sis>/out)
ART="<ruta-repos>/<repo-artifacts>"
find out/<sis>/out -path '*co/data_source/<sis>/*' -name '*.yaml' | sort | while read f; do
  r="co/${f#*/co/}"
  if git -C "$ART" show "origin/co-dev:$r" 2>/dev/null | diff -q -w - "$f" >/dev/null; then
    echo "IGUAL  $(basename "$f")"
  else
    echo "CAMBIA $(basename "$f")"
    git -C "$ART" show "origin/co-dev:$r" 2>/dev/null | diff -w - "$f" | grep -E '^[<>]' | grep -v 'dl2-gen' | head -4
  fi
done
