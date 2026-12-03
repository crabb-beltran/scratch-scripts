# repo: <repo-artifacts> · rama auxiliar -dev
# Reemplazar antes de correrlo: <TICKET> (ticket Jira) · <PREFIJO> (prefijo de las llaves restauradas)
git checkout origin/co-dev -- co/variables.yaml
git diff --cached --stat
python ci/checks/run_checks.py --base origin/co-dev --checks keys,render

git commit -m "fix(variables): <TICKET> restaurar llaves <PREFIJO> del bloque co-dev retiradas en la integracion"
git push origin HEAD
