# Reemplazar antes de correrlo: <rama-feature> (rama nueva, docs/DL2-<CLAVE>-<TICKET>-<sufijo>; aparece 2 veces) y <sha> (commit a llevar). Correr dentro del repo que contiene el commit, con el árbol de trabajo limpio. Las líneas en blanco entre comandos son separadores visuales.
# Crea la rama desde origin/co-dev (sin tracking), le lleva el commit con cherry-pick -x (agrega "(cherry picked from commit …)" al mensaje), muestra el diff contra co-dev y empuja la rama nueva.
git switch -c <rama-feature> origin/co-dev --no-track
git cherry-pick -x <sha>
git diff --stat origin/co-dev HEAD

git push -u origin <rama-feature>
