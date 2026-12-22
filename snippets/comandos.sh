# Reemplazar antes de correrlo: <carpeta-repos> (carpeta que contiene los repos), <repo-models> (carpeta del repo data-models) y <rama-feature> (rama nueva, docs/DL2-<CLAVE>-<TICKET>-<sufijo>).
# En data-models: estado, fetch, crea la rama desde origin/co-prd (sin tracking), muestra qué difiere en README.md y docs entre co-prd y co-dev y cuenta menciones de DMREFR en co-prd.
cd <carpeta-repos>/<repo-models>
git status -s
git fetch -q
git switch -c <rama-feature> origin/co-prd --no-track
git diff --stat origin/co-prd origin/co-dev -- README.md docs
git grep -c DMREFR origin/co-prd -- README.md Dockerfile main.py
