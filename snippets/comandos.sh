# Sin placeholders: se puede correr tal cual. Requiere $A y $M.
# Solo lectura: por repo, resumen (últimas 15 líneas) de lo staged contra origin/co-dev y conteo de líneas borradas en co/variables.yaml y dbt_project.yml (esperado: 0).
for R in "$A" "$M"; do
  echo "== $(basename "$R")"; git -C "$R" diff --cached --stat origin/co-dev | tail -15
  echo "   líneas borradas en archivos compartidos:"; git -C "$R" diff --cached origin/co-dev -- co/variables.yaml dbt_project.yml | grep -c '^-[^-]'
done
