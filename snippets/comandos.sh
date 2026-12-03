# repo: <repo-data-models> (solo lectura; correr dentro del repo, después de un fetch)
# Reemplazar antes de correrlo: <prefijo> (prefijo de los modelos del sistema, p. ej. el código del sistema)
git ls-tree -r --name-only origin/co-dev | grep -iE '/<prefijo>_[^/]*\.sql$' | while read f; do
  s=$(git show "origin/co-dev:$f")
  n=0; for c in information_date extraction_date execution_dttm 'AS source'; do echo "$s" | grep -qi "$c" && n=$((n+1)); done
  printf '%s %s\n' "$n/4" "$(basename "$f")"
done | sort
