# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el grep de la rama, el worktree y el comentario), <CLAVE> (prefijo Jira, en el comentario) y <dbt-proyecto> (carpeta del proyecto dbt, en la línea dir:). Requiere $M y $REPOS; el worktree wt-<TICKET>-parse ya creado.
# En el worktree parse: verifica que la rama -v2 no avanzó, muestra el formato de comentarios de ci/checks/known_debt.txt, agrega UNA línea dir: para models_entities (deuda conocida) y corre run_checks. No hace commit.
B=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs); W="$REPOS/wt-<TICKET>-parse"
cd "$W" && git fetch -q origin && git merge-base --is-ancestor "$B" HEAD || echo "ERROR: la rama avanzó"
grep -n "^dir:\|^#" ci/checks/known_debt.txt | head -5        # ver formato de comentarios
printf 'dir:<dbt-proyecto>/models/models_entities  # <CLAVE>-<TICKET> estructura heredada de DL 1.0; migrar al estándar std_/prd_ al pasar a DL 2.0\n' >> ci/checks/known_debt.txt
python ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd 2>&1 | grep -E '^\[' | cut -c1-120
git diff --stat
