# repo: <repo-artifacts> · rama <rama-trabajo>
# Reemplazar antes de correrlo: <repo-artifacts> · <rama-trabajo> · <PREFIJO> (prefijo de las llaves y del comentario de grupo a retirar de variables.yaml)
grep -nE '^\s*(# *<PREFIJO>.*|<PREFIJO>_[A-Z_]+:.*)$' co/variables.yaml | sed -E 's/:\s.*/: …/'
sed -i -E '/^\s*<PREFIJO>_[A-Z_]+:/d' co/variables.yaml
git diff origin/co-prd -- co/variables.yaml | grep -cE '^\+\s+<PREFIJO>_'
python ci/checks/run_checks.py --base origin/co-prd --checks keys,parity,dup,syntax 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140
