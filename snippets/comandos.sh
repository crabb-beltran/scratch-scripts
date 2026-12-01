# repo: <repo-artifacts> · rama <rama-trabajo>
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <rama-trabajo> · <LLAVE> (nombre de una llave de variables.yaml cuyo origen quieres rastrear)
cd "<ruta-repos>/<repo-artifacts>"
git diff origin/co-prd -- co/variables.yaml | grep -E '^[+-]\s+[A-Z][A-Z0-9_]+:' | sed -E 's/^([+-])\s+([A-Z0-9_]+):.*/\1 \2/' | sort | uniq -c | sort -k2,3
git log --oneline origin/co-prd..HEAD -- co/variables.yaml
git log --oneline -S '<LLAVE>' origin/co-prd..HEAD -- co/variables.yaml
