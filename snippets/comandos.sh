# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree), <CLAVE> (prefijo Jira, en el commit) y <dbt-proyecto> (carpeta del proyecto dbt). Requiere $M y $REPOS. La línea de guiones es un separador visual.
# Parte 1: renombra variables en el worktree fix y valida. Parte 2: commit + push a la rama del ticket.
W="$REPOS/wt-<TICKET>-fix"; cd "$W"
git grep -l -E "\b(RAW_PSE|RAW_BFA_CO_DWH_DES|DATALAKE_RAW_SRC)\b" -- <dbt-proyecto> | xargs sed -i -E \
  's/\bRAW_PSE\b/PSE_DATASET_RAW/g; s/\bRAW_BFA_CO_DWH_DES\b/BFA_CO_DWH_DES_DATASET_RAW/g; s/\bDATALAKE_RAW_SRC\b/DATALAKE_SRC_DATASET_RAW/g'
git grep -l "var('ENVIRONMENT')" -- <dbt-proyecto> | xargs sed -i "s/var('ENVIRONMENT')/target.name/g"
sed -i -E '/^\s*DATAMART_RIESGO_PROD\s*:/d' dbt_project.yml
git diff --stat
cd - >/dev/null
python verificar_merge_vars.py models "$W"
(cd "$W" && python ci/checks/run_checks.py --base origin/co-prd 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140)


-----

B=$(git -C "$M" branch -r | grep -i <TICKET> | head -1 | xargs); RAMA=${B#origin/}
git -C "$W" fetch -q origin && git -C "$W" merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git -C "$W" commit -qam "fix(models): <CLAVE>-<TICKET> alinear referencias a variables renombradas y label env" \
  && git -C "$W" push -q origin "HEAD:$RAMA" && git -C "$W" log --oneline -1
