# Reemplazar antes de correrlo: <rama-fix> (rama nueva hacia co-dev, fix/DL2-<CLAVE>-<TICKET>-<sufijo>), <rama-feature> (rama de ingesta), <sha-models>, <sha-artifacts>, <sis> (sigla del sistema) y <dbt-proyecto>. Antes definir A y M.
# En cada repo crea la rama desde origin/co-dev y hace cherry-pick -x del commit. Luego muestra estado, diff vs co-dev y diferencias con la rama de ingesta en las rutas del sistema. No hace fetch ni push.
N=<rama-fix>
cd "$M" && git switch -c $N origin/co-dev --no-track && git cherry-pick -x <sha-models>
cd "$A" && git switch -c $N origin/co-dev --no-track && git cherry-pick -x <sha-artifacts>
B=origin/<rama-feature>
echo "== models";    git -C "$M" status -s; git -C "$M" diff --stat origin/co-dev HEAD | tail -1
git -C "$M" diff --stat $B HEAD -- '<dbt-proyecto>/models/std_customer/<sis>_*'
echo "== artifacts"; git -C "$A" status -s; git -C "$A" diff --stat origin/co-dev HEAD | tail -1
git -C "$A" diff --stat $B HEAD -- co/data_source/<sis> ':!co/data_source/<sis>/all_tables'
