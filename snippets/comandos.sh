# Reemplazar antes de correrlo: <sis> (sigla del sistema) y <rama-feature> (rama de ingesta). Antes definir A y M con las rutas de los repos. Requiere el worktree wt-<sis>-m con el merge de prueba.
# Lista lo que el merge de prueba cambia sobre co-prd y NO sea una modificacion bajo rutas <sis>_ (incluye todo archivo agregado o borrado). Luego hace PUSH de la rama en ambos repos, sin pausa.
git -C "$M/../wt-<sis>-m" diff --name-status origin/co-prd HEAD | grep -vE '^M.*/<sis>_'
git -C "$M" push origin <rama-feature>
git -C "$A" push origin <rama-feature>
