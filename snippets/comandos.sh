# Reemplazar antes de correrlo: <rama-feature> (rama hacia co-prd, docs/DL2-<CLAVE>-<TICKET>-<sufijo>; aparece 2 veces). Correr dentro del repo, con la rama ya creada.
# Cambia a la rama, lista merges sobre co-prd (debe salir vacío), muestra el diff del PR (solo deben salir archivos .md) y empuja. La descripción del PR está en docs/descripcion-pr-docs.txt.
git switch <rama-feature>
git fetch -q
git log --merges --oneline origin/co-prd..HEAD
git diff --stat origin/co-prd...HEAD
git push -u origin <rama-feature>
