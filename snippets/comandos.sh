# Correr en la raíz del repo, en la rama de docs ya commiteada. Requiere py launcher con Python 3.15 y git >= 2.38 (merge-tree --write-tree).
# Corre los checks de CI (files, secrets, branch) contra origin/co-prd, hace fetch y simula el merge contra origin/co-dev sin tocar el árbol de trabajo.
py -3.15 ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd --checks files,secrets,branch
git fetch -q
git merge-tree --write-tree --name-only origin/co-dev HEAD
