# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el worktree, el grep de la rama y el commit), <CLAVE> (prefijo Jira, en el commit) y <dbt-proyecto> (carpeta del proyecto dbt; aparece 3 veces en el bloque, 2 de ellas dentro del Python). Requiere $REPOS, $M, PyYAML y el worktree wt-<TICKET>-parse. Las líneas de guiones son separadores visuales.
# Parte 1 (solo lectura): estructura de lo quitado, quién usa el source y cuántas de sus tablas cubre std_financial_asset en co-prd. Parte 2: commit + push a la rama -v2. Parte 3: quita el worktree parse.
cd "$REPOS/wt-<TICKET>-parse"
echo "== líneas quitadas (estructura)"; git diff -U0 | grep '^-' | grep -v '^---' | sed -E 's/^(-\s*(- )?[A-Za-z_]+:).*/\1 …/'
echo "== quién usa ese source en la rama"; git grep -l "raw_flexcube_financial_asset" -- <dbt-proyecto>
python - <<'PYEOF'
import yaml, subprocess
g = lambda ref, f: yaml.safe_load(subprocess.run(["git","show",f"{ref}:{f}"],capture_output=True,text=True).stdout or "{}") or {}
t = lambda d: {x["name"] for s in d.get("sources") or [] if s["name"]=="raw_flexcube_financial_asset" for x in s.get("tables") or []}
ent = t(g("HEAD", "<dbt-proyecto>/models/models_entities/__sources.yml"))
std = t(g("origin/co-prd", "<dbt-proyecto>/models/std_financial_asset/__sources.yml"))
print(f"tablas en el bloque quitado: {len(ent)} · cubiertas por std_financial_asset (co-prd): {len(ent & std)} · solo en entidades: {sorted(ent - std) or 'ninguna'}")
PYEOF
cd - >/dev/null


---

RAMA=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs | sed 's#origin/##'); echo "rama: $RAMA"
git fetch -q origin && git merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git commit -qam "fix(models): <CLAVE>-<TICKET> retirar source duplicado raw_flexcube_financial_asset" \
  && git push -q origin "HEAD:$RAMA" && git log --oneline -1
cd - >/dev/null


---

git -C "$M" worktree remove "$REPOS/wt-<TICKET>-parse" && git -C "$M" worktree prune
