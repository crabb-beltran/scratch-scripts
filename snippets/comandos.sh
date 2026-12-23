# Reemplazar antes de correrlo: <TICKET> (<CLAVE>-<número>) y <sis> (sigla del sistema, en los mensajes). Antes definir A y M con las rutas de los repos.
# Hace COMMIT -a en ambos repos (todo lo modificado y trackeado), muestra estado, log y merge simulado contra co-prd, y corre los checks de CI de cada uno. No hace fetch ni push.
git -C "$A" commit -qam "fix(data_source): <TICKET> aplicar descripciones y policy tags aprobados por Gobierno en <sis>"
git -C "$M" commit -qam "fix(std_customer): <TICKET> aplicar descripciones y policy tags aprobados por Gobierno en <sis>"
for R in "$A" "$M"; do
  echo "== $(basename "$R")"
  git -C "$R" status -s
  git -C "$R" log --oneline -2
  git -C "$R" merge-tree --write-tree --name-only origin/co-prd HEAD
done
cd "$A" && py -3.15 ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd | cut -c1-160
cd "$M" && py -3.15 ci/checks/run_checks.py --base origin/co-prd --base-ref co-prd --checks keys,parity,dup,render,syntax,files,secrets,branch,labels,structure | cut -c1-160
