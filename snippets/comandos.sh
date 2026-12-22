# Reemplazar antes de correrlo: <rama-feature> (rama, docs/DL2-<CLAVE>-<TICKET>-<sufijo>; aparece 2 veces) y <sha> (commit a llevar). Correr dentro del repo que contiene el commit, con el árbol de trabajo limpio.
# Igual que un "switch -c", pero con -C: si la rama local ya existe, la REINICIA en origin/co-dev (los commits locales que solo estaban ahí se sueltan). Luego cherry-pick -x, diff contra co-dev y push.
git fetch -q
git switch -C <rama-feature> origin/co-dev --no-track
git cherry-pick -x <sha>
git diff --stat origin/co-dev HEAD

git push -u origin <rama-feature>
