# repo: <repo-artifacts> (solo lectura; correr dentro del repo, después de un fetch)
git diff origin/co-dev origin/co-prd -- ci/checks/known_debt.txt | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)'
git diff origin/co-dev origin/co-prd -- co/variables.yaml | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sed -E 's/:.*/: …/'
