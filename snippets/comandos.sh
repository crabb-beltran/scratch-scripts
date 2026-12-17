# Reemplazar antes de correrlo: <TICKET> (número del ticket, para encontrar la rama remota). Requiere $A y $M.
for R in "$A" "$M"; do
  echo "== $(basename "$R")"; git -C "$R" fetch -q origin
  B=$(git -C "$R" branch -r | grep -i <TICKET> | head -1 | xargs); echo "rama: $B"
  git -C "$R" merge-tree --write-tree --name-only origin/co-prd "$B" | tail -n +2 | sed '/^$/,$d'
done
