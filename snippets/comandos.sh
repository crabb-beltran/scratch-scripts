# Reemplazar antes de correrlo: <repo-artifacts>, <repo-models>, <sis>
# Requiere $REPOS. Solo lee: cambios sin commit de los dos repos y el resumen (--stat, sin contenido) de la prueba de conexión
# y de co/variables.yaml en artifacts.
for R in "$REPOS"/<repo-artifacts> "$REPOS"/<repo-models>; do
  echo "== $(basename $R)"; git -C $R status -s
done
git -C "$REPOS"/<repo-artifacts> diff --stat -- co/data_source/<sis>/all_tables co/variables.yaml
