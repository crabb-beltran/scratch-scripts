# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el grep de la rama y en el worktree) y <dbt-proyecto> (carpeta del proyecto dbt). Requiere $M y $REPOS.
# Solo lectura salvo el worktree: crea wt-<TICKET>-parse (detached) desde la rama -v2 del ticket y revisa refs sin modelo, sources usados, macros no estándar y variables TAG_RESOURCE en dbt_project.yml.
B=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs); W="$REPOS/wt-<TICKET>-parse"
git -C "$M" fetch -q origin && git -C "$M" worktree add -q --detach "$W" "$B" && cd "$W"
echo "== refs"; for r in $(git grep -ohE "ref\(\s*['\"][A-Za-z0-9_]+['\"]" -- <dbt-proyecto>/models/models_entities | sed -E "s/.*['\"]([A-Za-z0-9_]+)['\"]/\1/" | sort -u); do
  git ls-files | grep -qE "/$r\.sql$" && echo "  ok    $r" || echo "  FALTA $r"; done
echo "== sources"; git grep -ohE "source\(\s*['\"][A-Za-z0-9_]+['\"]\s*,\s*['\"][A-Za-z0-9_]+['\"]" -- <dbt-proyecto>/models/models_entities | sort -u
echo "== macros no estándar"; git grep -ohE "\{\{\s*[a-z_]+\(" -- <dbt-proyecto>/models/models_entities | sed -E 's/\{\{\s*//' | sort -u | grep -vE '^(ref|source|var|config|is_incremental|this)\('
echo "== TAG_RESOURCE en dbt_project (rama)"; grep -cE '^\s+TAG_RESOURCE_(PROJECT|TOPIC):' dbt_project.yml
cd - >/dev/null
