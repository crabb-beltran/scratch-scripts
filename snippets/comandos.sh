# Reemplazar antes de correrlo: <TICKET> (número del ticket; va también en el nombre de los worktrees) y <CLAVE> (prefijo de proyecto de la clave del ticket, en el mensaje del commit). Requiere $A, $M y $REPOS.
# Tres pasos en uno: (1) verificar que no queden conflictos, (2) commit + push a la rama del ticket, (3) quitar los worktrees. La línea de barras es un separador visual.
for W in "$REPOS"/wt-<TICKET>-artifacts "$REPOS"/wt-<TICKET>-models; do
  echo "== $W"; git -C "$W" diff --name-only --diff-filter=U        # debe salir vacío
  grep -rlE '^(<<<<<<<|=======|>>>>>>>)' "$W"/co "$W"/dbt_project.yml 2>/dev/null   # debe salir vacío
done
python verificar_merge_vars.py artifacts "$REPOS/wt-<TICKET>-artifacts"
python verificar_merge_vars.py models "$REPOS/wt-<TICKET>-models"


/////////////////////

for W in "$REPOS"/wt-<TICKET>-artifacts "$REPOS"/wt-<TICKET>-models; do
  R=$( [ "${W##*-}" = artifacts ] && echo "$A" || echo "$M" )
  B=$(git -C "$R" branch -r | grep -i <TICKET> | head -1 | xargs); RAMA=${B#origin/}
  ALC=$( [ "${W##*-}" = artifacts ] && echo data_source || echo models )
  git -C "$W" fetch -q origin
  git -C "$W" merge-base --is-ancestor "origin/$RAMA" HEAD || { echo "ERROR: $RAMA avanzó en el remoto; avisar antes de seguir"; continue; }
  git -C "$W" add -A && git -C "$W" commit -qm "chore($ALC): <CLAVE>-<TICKET> integrar co-prd y resolver conflicto de variables" \
    && git -C "$W" push -q origin "HEAD:$RAMA" && git -C "$W" log --oneline -1
done


git -C "$A" worktree remove "$REPOS/wt-<TICKET>-artifacts"; git -C "$M" worktree remove "$REPOS/wt-<TICKET>-models"
