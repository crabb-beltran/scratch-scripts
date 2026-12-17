# Reemplazar antes de correrlo: <rama-remota> (rama remota a olvidar localmente). Requiere $A y $M (rutas de los repos de artifacts y modelos).
# Solo toca referencias LOCALES (refs/remotes): no borra nada en el remoto. `pack-refs --all --prune` compacta todas las refs.
git -C "$A" update-ref -d refs/remotes/origin/<rama-remota>
git -C "$A" pack-refs --all --prune
git -C "$A" fetch --prune origin 2>&1 | tail -3
git -C "$M" pack-refs --all --prune
