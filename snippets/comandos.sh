# Reemplazar antes de correrlo: <carpeta-repos> (ruta de la carpeta que contiene los repos), <repo-artifacts> y <repo-models> (carpetas de los repos), <TICKET> (número del ticket; en el grep de la rama y en el worktree) y <dbt-proyecto> (carpeta del proyecto dbt). Las líneas de guiones son separadores visuales.
# Parte 1: define $REPOS, $A y $M y comprueba que $M sea un repo. Parte 2 (solo lectura salvo el worktree): crea wt-<TICKET>-parse (detached) desde la rama -v2 del ticket y revisa refs sin modelo, sources usados, macros no estándar y variables TAG_RESOURCE en dbt_project.yml.
export REPOS=<carpeta-repos>
export A="$REPOS/<repo-artifacts>" M="$REPOS/<repo-models>"
git -C "$M" rev-parse --is-inside-work-tree   # debe decir true


----

B=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs); echo "rama: $B"; W="$REPOS/wt-<TICKET>-parse"
git -C "$M" fetch -q origin && git -C "$M" worktree add -q --detach "$W" "$B" && cd "$W" || echo "ERROR: no se creó el worktree"
echo "== refs"; for r in $(git grep -ohE "ref\(\s*['\"][A-Za-z0-9_]+['\"]" -- <dbt-proyecto>/models/models_entities | sed -E "s/.*['\"]([A-Za-z0-9_]+)['\"]/\1/" | sort -u); do
  git ls-files | grep -qE "/$r\.sql$" && echo "  ok    $r" || echo "  FALTA $r"; done
echo "== sources"; git grep -ohE "source\(\s*['\"][A-Za-z0-9_]+['\"]\s*,\s*['\"][A-Za-z0-9_]+['\"]" -- <dbt-proyecto>/models/models_entities | sort -u
echo "== macros no estándar"; git grep -ohE "\{\{\s*[a-z_]+\(" -- <dbt-proyecto>/models/models_entities | sed -E 's/\{\{\s*//' | sort -u | grep -vE '^(ref|source|var|config|is_incremental|this)\('
echo "== TAG_RESOURCE en dbt_project (rama)"; grep -cE '^\s+TAG_RESOURCE_(PROJECT|TOPIC):' dbt_project.yml
cd - >/dev/null
