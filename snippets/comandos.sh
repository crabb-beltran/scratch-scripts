# Reemplazar antes de correrlo: <rama-feature> (rama de ingesta, sin "origin/") y <dbt-proyecto>. Antes definir M=<carpeta-repos>/<repo-models>.
# Solo lectura (salvo fetch): muestra donde esta dbt_project.yml en co-dev, co-prd y la rama, y que workflows de co-prd usan la ruta del proyecto (max. 20 lineas).
cd "$M" && git fetch origin -q
for r in co-dev co-prd <rama-feature>; do
  echo "== $r"
  git ls-tree -r --name-only "origin/$r" | grep 'dbt_project.yml$'
done
echo "== workflows en co-prd que usan esa ruta"
git grep -n "<dbt-proyecto>" origin/co-prd -- .github/ | head -20
