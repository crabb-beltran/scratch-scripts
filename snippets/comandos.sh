# Reemplazar antes de correrlo: <rama-fix> (ej. fix/DL2-<TICKET>-<sufijo>, rama nueva), <rama-base> (rama de la que parte),
# <sha> (commit a traer, de la rama feature). Requiere $A = ruta del repo de artifacts. `fetch` primero; crea <rama-fix> desde
# origin/<rama-base> SIN upstream (el primer push necesita `-u`), hace cherry-pick de <sha> y muestra el diffstat contra la base.
# Si el cherry-pick da conflicto, el `&&` corta y queda en curso: `git -C "$A" cherry-pick --abort` o resolver y `--continue`.
# `switch -c` falla si <rama-fix> ya existe. Un diffstat puede traer nombres reales: no pegarlo en el repo.
git -C "$A" fetch -q && git -C "$A" switch -q -c <rama-fix> origin/<rama-base> --no-track
git -C "$A" cherry-pick <sha> && git -C "$A" diff --stat origin/<rama-base>
