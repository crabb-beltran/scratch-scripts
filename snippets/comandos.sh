# Reemplazar antes de correrlo: <rama-feature> (rama nueva completa, feature/DL2-<CLAVE>-<TICKET>-<sufijo>), <sufijo-nuevo> (parte de la rama nueva que la distingue de la actual), <TICKET> (número del ticket; en el grep y en los worktrees) y <CLAVE> (prefijo Jira, en el commit). Requiere $A, $M y $REPOS. La parte 2 usa $NEW de la parte 1 (misma sesión).
# Parte 1: crea una rama nueva desde la rama actual del ticket, con todo el trabajo aplastado (reset --soft a co-prd) en un worktree por repo. Parte 2: commit, run_checks y push de la rama nueva.
NEW=<rama-feature>
for R in "$A" "$M"; do
  git -C "$R" fetch -q origin
  B=$(git -C "$R" branch -r | grep -i <TICKET> | grep -v DL2-<CLAVE>-<TICKET>-<sufijo-nuevo> | head -1 | xargs)
  W="$REPOS/wt-<TICKET>-new-$(basename "$R" | sed 's/.*-//')"
  echo "== $(basename "$R") · origen $B"
  git -C "$R" merge-base --is-ancestor origin/co-prd "$B" || { echo "ERROR: co-prd avanzó después del merge; avisar"; continue; }
  git -C "$R" worktree add -q -b "$NEW" "$W" "$B" && git -C "$W" reset -q --soft origin/co-prd
  echo "archivos: $(git -C "$W" diff --cached --name-only | wc -l) · árbol igual al de la rama actual: $(git -C "$W" diff --cached --quiet "$B" -- . 2>/dev/null; git -C "$W" diff --quiet "$B" && echo sí || echo NO)"
  git -C "$W" diff --cached --stat origin/co-prd | tail -1
done


for W in "$REPOS"/wt-<TICKET>-new-artifacts "$REPOS"/wt-<TICKET>-new-models; do
  ALC=$( [ "${W##*-}" = artifacts ] && echo data_source || echo models )
  git -C "$W" commit -qm "feat($ALC): <CLAVE>-<TICKET> agregar cargue inicial de crédito consumo de entidades"
  (cd "$W" && python ci/checks/run_checks.py --base origin/co-prd 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140)
  git -C "$W" push -q -u origin "$NEW" && git -C "$W" log --oneline -1
done
