# repo: <repo-artifacts> · rama <rama-trabajo>
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <PREFIJO> (prefijo de las llaves a quitar) · <rama-origen-fix> (rama de otro equipo que tiene el fix de CI) · <palabra-commit> (palabra del mensaje del commit a traer)
cd "<ruta-repos>/<repo-artifacts>"
git fetch -q origin
# 1) <PREFIJO> fuera de la rama que va a co-prd
sed -i -E '/^\s*<PREFIJO>_[A-Z_]+:/d' co/variables.yaml
git diff origin/co-prd -- co/variables.yaml | grep -cE '^\+\s+<PREFIJO>_'
# 2) fix(ci) traído desde otra rama
C=$(git log --format=%h -1 --grep='<palabra-commit>' origin/<rama-origen-fix> -- ci/checks/)
git log --oneline -1 $C
git stash -q && git cherry-pick $C && git stash pop -q
python ci/checks/run_checks.py --base origin/co-prd --checks keys,parity,hardcoded,render 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140
