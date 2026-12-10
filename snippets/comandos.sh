# repo: <repo-artifacts> · rama de trabajo (la que integra co-prd)
# Reemplazar antes de correrlo: <sis> (sistema cuya prueba de conexión se toma de prd)
git fetch origin
git merge origin/co-prd                 # deja los conflictos marcados
# all_tables: la versión vigente es la de prd
git checkout --theirs co/data_source/<sis>/all_tables/<sis>_all_tables.yaml
# known_debt.txt y variables.yaml: UNIÓN a mano en VS Code (Accept Both),
# conservando las entradas/llaves de la rama + las nuevas de prd; sin marcadores <<<<
grep -n '^<<<<<<<\|^>>>>>>>' ci/checks/known_debt.txt co/variables.yaml ; echo "marcadores: $?"   # debe ser 1
git add ci/checks/known_debt.txt co/variables.yaml co/data_source/<sis>/all_tables
python ci/checks/run_checks.py --base origin/co-prd --checks keys,render,syntax,hardcoded,structure
git commit                              # mensaje de merge por defecto
git push
