# Reemplazar antes de correrlo: <TICKET> (número del ticket; va también en los nombres de los worktrees). Requiere $M y $REPOS.
# Solo lectura salvo el worktree: quita el worktree models del ticket (--force), crea uno nuevo "-fix" desde la rama remota del ticket y busca usos/referencias de variables.
git -C "$M" worktree remove --force "$REPOS/wt-<TICKET>-models" 2>/dev/null; git -C "$M" worktree prune
B=$(git -C "$M" branch -r | grep -i <TICKET> | head -1 | xargs); RAMA=${B#origin/}; W="$REPOS/wt-<TICKET>-fix"
git -C "$M" fetch -q origin && git -C "$M" worktree add -q --detach "$W" "origin/$RAMA" && cd "$W"
echo "== usos"; git grep -n -E "var\(['\"](ENVIRONMENT|job_label_allowlist|DATAMART_RIESGO_PROD)" -- . ':!dbt_project.yml' | cut -c1-160
echo "== job_label_allowlist en co-prd"; git grep -c "job_label_allowlist" origin/co-prd -- . ':!dbt_project.yml'
echo "== referencias a renombrar"; git grep -c -E "\b(RAW_PSE|RAW_BFA_CO_DWH_DES|DATALAKE_RAW_SRC)\b" -- . ':!dbt_project.yml'
cd - >/dev/null
