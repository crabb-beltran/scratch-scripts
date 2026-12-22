# Reemplazar antes de correrlo: <rama-feature> (rama de docs hacia co-prd, docs/DL2-<CLAVE>-<TICKET>-<sufijo>). Correr en la raíz del repo, con el árbol limpio; requiere git >= 2.38.
# Cambia a la rama, hace fetch, lista commits que co-prd tiene de más, simula el merge contra co-prd (sin tocar el árbol) y cuenta menciones de DMREFR en co-prd.
git switch <rama-feature>
git fetch -q
git log --oneline HEAD..origin/co-prd
git merge-tree --write-tree --name-only origin/co-prd HEAD
git grep -c DMREFR origin/co-prd -- README.md Dockerfile main.py
