# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el grep y en los worktrees) y <CLAVE> (prefijo Jira, en el commit). Requiere $A, $M y $REPOS. Las líneas de guiones son separadores visuales.
# Parte 1: por repo, crea la rama "<actual>-v2" desde la rama actual del ticket, aplastada (reset --soft a co-prd) en un worktree, y guarda la autoría del primer commit en $REPOS/.autor-<worktree>. Parte 2: commit con esa autoría y run_checks. Parte 3: push de las ramas -v2 y borra los archivos .autor-*.
for R in "$A" "$M"; do
  git -C "$R" fetch -q origin
  B=$(git -C "$R" branch -r | grep -i <TICKET> | grep -v -- '-v2$' | head -1 | xargs); NEW="${B#origin/}-v2"
  W="$REPOS/wt-<TICKET>-new-$(basename "$R" | sed 's/.*-//')"
  AUTH=$(git -C "$R" log --reverse --format='%an <%ae>' origin/co-prd.."$B" | head -1)
  echo "== $(basename "$R") · origen $B → $NEW · autoría: ${AUTH%% <*}"
  git -C "$R" merge-base --is-ancestor origin/co-prd "$B" || { echo "ERROR: co-prd avanzó después del merge; avisar"; continue; }
  git -C "$R" worktree add -q -b "$NEW" "$W" "$B" && git -C "$W" reset -q --soft origin/co-prd
  git -C "$W" diff --quiet "$B" && echo "árbol igual a la rama actual: sí" || echo "árbol igual: NO"
  echo "$AUTH" > "$W/../.autor-$(basename "$W")"
  git -C "$W" diff --cached --stat origin/co-prd | tail -1
done

----

for W in "$REPOS"/wt-<TICKET>-new-artifacts "$REPOS"/wt-<TICKET>-new-models; do
  ALC=$( [ "${W##*-}" = artifacts ] && echo data_source || echo models ); AUTH=$(cat "$W/../.autor-$(basename "$W")")
  git -C "$W" commit -qm "feat($ALC): <CLAVE>-<TICKET> agregar cargue inicial de crédito consumo de entidades" --author="$AUTH"
  git -C "$W" log -1 --format='autor: %an · committer: %cn · %h %s'
  (cd "$W" && python ci/checks/run_checks.py --base origin/co-prd 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140)
done

---

for W in "$REPOS"/wt-<TICKET>-new-artifacts "$REPOS"/wt-<TICKET>-new-models; do
  git -C "$W" push -q -u origin HEAD && git -C "$W" log --oneline -1; rm -f "$W/../.autor-$(basename "$W")"
done
