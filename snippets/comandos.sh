# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama local de ingesta). Antes definir A y M con las rutas de los repos. Requiere el worktree wt-<sis>-m junto a data-models.
# Hace fetch, simula el merge contra co-prd en ambos repos y, en el worktree desacoplado, FUSIONA la rama sobre origin/co-prd (merge de prueba, no publicar) y corre los checks sobre el resultado.
git -C "$A" fetch -q; git -C "$M" fetch -q
for R in "$A" "$M"; do git -C "$R" merge-tree --write-tree --name-only origin/co-prd HEAD; done
cd "$M/../wt-<sis>-m"
git checkout -q --detach origin/co-prd
git merge -q --no-ff -m "prueba local" <rama-feature>
git diff --stat origin/co-prd HEAD | tail -1
py -3.15 ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd --checks keys,parity,dup,render,syntax,files,secrets,labels,structure | cut -c1-160
cd "$M"
