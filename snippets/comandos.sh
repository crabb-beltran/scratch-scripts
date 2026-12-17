# Reemplazar antes de correrlo: <TICKET> (número del ticket; aparece también en el nombre de los worktrees). Requiere $A, $M y $REPOS, y haber hecho fetch.
# verificar_merge_vars.py está en scripts/ (correr desde esa carpeta o con su ruta).
for R in "$A" "$M"; do
  B=$(git -C "$R" branch -r | grep -i <TICKET> | head -1 | xargs); W="$REPOS/wt-<TICKET>-$(basename "$R" | sed 's/.*-//')"
  git -C "$R" worktree add -q --detach "$W" "$B" && git -C "$W" merge --no-commit --no-ff origin/co-prd 2>&1 | grep -i conflict
  echo "abrir: $W"
done


python verificar_merge_vars.py artifacts "$REPOS/wt-<TICKET>-artifacts"
python verificar_merge_vars.py models "$REPOS/wt-<TICKET>-models"
