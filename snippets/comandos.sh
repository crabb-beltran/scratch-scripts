# repo: <repo-artifacts> (solo lectura; correr dentro del repo, después de un fetch)
git diff -- ci/checks/known_debt.txt | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)'
python ci/checks/run_checks.py --base origin/co-prd --checks structure
