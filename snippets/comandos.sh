# Reemplazar antes de correrlo: <carpeta-repos> (carpeta que contiene los repos) y <repo-models> (carpeta del repo data-models). Correr en la rama de docs del repo.
# EDITA README.md en el sitio: borra la sección "## Valid…DMREFR" hasta "## Estructura" y ajusta una frase. Luego cuenta menciones (DMREFR, nbsp), compara commits contra origin/co-prd en ambos sentidos y muestra el fin de línea de README.md y docs.
cd <carpeta-repos>/<repo-models>
sed -b -i '/^## Valid.*DMREFR/,/^## Estructura/{/^## Estructura/!d}' README.md
sed -b -i 's/valida el costo con DMREFR y luego ejecuta/ejecuta/' README.md
grep -c DMREFR README.md
grep -c nbsp README.md docs/operacion.md
git log --oneline origin/co-prd..HEAD
git log --oneline HEAD..origin/co-prd
git ls-files --eol README.md docs
