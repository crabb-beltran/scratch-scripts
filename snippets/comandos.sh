# repo: <repo-artifacts> (solo lectura; correr dentro del repo, después de un fetch)
git diff --stat
git diff -- co/variables.yaml | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sed -E 's/:.*/: …/'
git show origin/co-prd:ci/checks/known_debt.txt | grep -n 'all_tables' ; echo "deuda prd: $?"
git show origin/co-dev:ci/checks/known_debt.txt | grep -n 'all_tables' ; echo "deuda dev: $?"
