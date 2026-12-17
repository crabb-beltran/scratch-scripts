# Reemplazar antes de correrlo: <TICKET> (número del ticket, para encontrar la rama remota). Requiere $A y $M.
for R in "$A" "$M"; do
  B=$(git -C "$R" branch -r | grep -i <TICKET> | head -1 | xargs)
  F=$([ "$R" = "$A" ] && echo co/variables.yaml || echo dbt_project.yml)
  T=$(git -C "$R" merge-tree --write-tree origin/co-prd "$B" | head -1)
  echo "== $(basename "$R") · $F · bloques: $(git -C "$R" cat-file -p "$T:$F" | grep -c '^<<<<<<<')"
  git -C "$R" cat-file -p "$T:$F" | awk '/^<<<<<<< /{f=1} f{print NR": "$0} /^>>>>>>> /{f=0; print "----"}' \
    | sed -E 's/^([0-9]+: *(- )?[A-Za-z0-9_.-]+:).*/\1 …/' | head -80
done
