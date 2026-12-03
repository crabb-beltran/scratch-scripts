# repo: <repo-artifacts> (solo lectura; correr dentro del repo, después de un fetch)
# Reemplazar antes de correrlo: <hash-1> <hash-2> (commits a rastrear) · <texto-commit> (frase del mensaje del commit)
for c in <hash-1> <hash-2>; do
  echo "== $c"; git branch -r --contains $c
done
git log --oneline origin/co-prd..origin/co-dev --grep='<texto-commit>' | head -3
git show --stat <hash-1> | tail -5
