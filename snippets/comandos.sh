# Reemplazar antes de correrlo: <TICKET> (número del ticket; aparece también en el nombre de los worktrees) y <dbt-proyecto>. Requiere $A, $M y $REPOS.
for R in "$A" "$M"; do
  git -C "$R" fetch -q origin
  B=$(git -C "$R" branch -r | grep -i <TICKET> | head -1 | xargs); W="$REPOS/wt-<TICKET>-$(basename "$R" | sed 's/.*-//')"
  git -C "$R" worktree add -q --detach "$W" "$B" && git -C "$W" merge --no-commit --no-ff origin/co-prd 2>&1 | grep -i conflict
  echo "abrir: $W"
done
git -C "$REPOS/wt-<TICKET>-models" grep -n "ADMIPROD" -- <dbt-proyecto> dbt_project.yml | cut -d: -f1 | sort | uniq -c
