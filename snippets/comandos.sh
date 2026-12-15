# Reemplazar antes de correrlo: <repo-artifacts>, <repo-models>, <rama-feature>, <dbt-proyecto>
# Requiere $REPOS (carpeta que contiene los repos). Solo lee: por repo, rama actual, últimos 3 commits de la feature en origin
# (o aviso si no está), cambios sin commit y dominios std_ existentes en data-models.
for R in "$REPOS"/<repo-artifacts> "$REPOS"/<repo-models>; do
  echo "== $(basename $R) · $(git -C $R branch --show-current)"
  git -C $R log --oneline -3 origin/<rama-feature> 2>/dev/null || echo "feature NO está en origin"
  git -C $R status -s | head -20
done
ls "$REPOS"/<repo-models>/<dbt-proyecto>/models/ | grep -i std_
