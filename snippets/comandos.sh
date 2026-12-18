# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree, el grep de la rama y el commit), <CLAVE> (prefijo Jira, en el commit) y <ruta-scripts> (carpeta donde está verificar_merge_vars.py). Requiere $REPOS y $M; la parte 2 usa $B de un bloque anterior (si no está, lo busca). Las líneas de guiones son separadores visuales.
# Parte 1: en el worktree parse, muestra el diff (esperado: solo líneas borradas en models_entities/__sources.yml), valida variables y corre run_checks. Parte 2: commit + push a la rama -v2 del ticket.
cd "$REPOS/wt-<TICKET>-parse"
git diff --stat                     # solo models_entities/__sources.yml, solo líneas borradas
python <ruta-scripts>/verificar_merge_vars.py models .
python ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140


----

RAMA=${B#origin/}; [ -n "$RAMA" ] || RAMA=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs | sed 's#origin/##')
git fetch -q origin && git merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git commit -qam "fix(models): <CLAVE>-<TICKET> retirar source duplicado raw_flexcube_financial_asset" \
  && git push -q origin "HEAD:$RAMA" && git log --oneline -1
cd - >/dev/null
