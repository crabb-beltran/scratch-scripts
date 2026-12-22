# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama remota, feature/DL2-<CLAVE>-<TICKET>-ingesta-<sis>).
# Antes definir A y M con las rutas de los repos: A=<carpeta-repos>/<repo-artifacts>; M=<carpeta-repos>/<repo-models>
# Solo lectura (salvo fetch): por repo muestra estado, ramas del sistema, commits de la rama sobre co-prd, merges, atraso y conflictos contra co-prd.
for R in "$A" "$M"; do
  echo "=== $(basename "$R")"
  git -C "$R" fetch -q
  git -C "$R" status -s | head
  git -C "$R" branch -a --list '*<sis>*'
  B=origin/<rama-feature>
  git -C "$R" log --oneline --no-merges origin/co-prd..$B
  echo "merges: $(git -C "$R" rev-list --merges --count origin/co-prd..$B)"
  echo "atras de co-prd: $(git -C "$R" rev-list --count $B..origin/co-prd)"
  git -C "$R" merge-tree --write-tree --name-only origin/co-prd $B | grep CONFLICT
done
