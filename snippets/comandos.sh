# desde: <ruta-scratch>/scripts (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <sis> (carpeta del sistema en out/artifacts/co/data_source)
ART="<ruta-repos>/<repo-artifacts>"
for f in out/artifacts/co/data_source/<sis>/*/*.yaml; do
  r="$ART/${f#out/artifacts/}"
  git -C "$ART" show "origin/co-dev:${r#$ART/}" 2>/dev/null | diff -q - "$f" >/dev/null || echo "CAMBIA $(basename "$f")"
done
