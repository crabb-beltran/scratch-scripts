# Reemplazar antes de correrlo: <TICKET> (número del ticket, para encontrar la rama remota) y <dbt-proyecto>. Requiere $A y $M. Usa las ramas remotas locales: haz fetch antes.
BA=$(git -C "$A" branch -r | grep -i <TICKET> | head -1 | xargs); BM=$(git -C "$M" branch -r | grep -i <TICKET> | head -1 | xargs)
echo "== artifacts: ¿quién usa las llaves JDBC de BUP?"
for r in origin/co-prd "$BA"; do echo "$r: $(git -C "$A" grep -l -E 'JDBC_BUP|BUP_OWNER_DB' "$r" -- co | grep -v variables.yaml | wc -l) archivos"; done
echo "== models: policy tags en dbt_project.yml"
for r in origin/co-prd "$BM"; do echo "$r: $(git -C "$M" show "$r:dbt_project.yml" | grep -cE '^\s+(PT_|POLICY_TAG_)')"; done
echo "== models: vars que usan sus modelos y si existen en co-prd"
git -C "$M" diff --name-only origin/co-prd..."$BM" -- <dbt-proyecto> | while read f; do git -C "$M" show "$BM:$f" 2>/dev/null; done \
  | grep -oE "var\(['\"][A-Za-z0-9_]+" | sed -E "s/var\(['\"]//" | sort -u | while read v; do
    git -C "$M" show origin/co-prd:dbt_project.yml | grep -qE "^\s+$v:" && echo "  ok   $v" || echo "  FALTA en co-prd: $v"; done
echo "== bloques 5 y 6 de dbt_project.yml"
T=$(git -C "$M" merge-tree --write-tree origin/co-prd "$BM" | head -1)
git -C "$M" cat-file -p "$T:dbt_project.yml" | awk '/^<<<<<<< /{n++; f=1} f&&n>=5{print NR": "$0} /^>>>>>>> /{f=0}' | sed -E 's/^([0-9]+: *(- )?[A-Za-z0-9_.-]+:).*/\1 …/' | head -60
