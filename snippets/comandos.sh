# Reemplazar antes de correrlo: <rama-feature> y <rama-base> (ramas, esta última la de la ingesta anterior), <sis> (sistema origen), <dbt-proyecto> (carpeta del proyecto dbt), <dominio> (dominio del modelo std_), <tabla1> <tabla2> <tabla3> (tablas; son carpetas en artifacts y sufijo de los modelos en models), <CLAVE> (prefijo Jira), <TICKET1> <TICKET2> <TICKET3> (tickets de cada tabla), <TICKET-EPICA> (ticket de la épica) y <sufijo> (sufijo de rama). Requiere $A, $M y $SCRIPTS. Las líneas de guiones son separadores visuales.
# Parte 1: un commit por tabla en artifacts y por modelo en models (primero el source del dominio) y resumen de lo que queda sin commitear y de los commits sobre la rama base. Parte 2: push de la rama en ambos repos. Parte 3: flujo_ingesta.sh desde el paso 7.
F=<rama-feature>
D=co/data_source/<sis>; S=<dbt-proyecto>/models/std_<dominio>
# artifacts: un commit por tabla
git -C "$A" add $D/<tabla1>/            && git -C "$A" commit -qm "feat(data_source): <CLAVE>-<TICKET1> agregar ingesta <tabla1>"
git -C "$A" add $D/<tabla2>/    && git -C "$A" commit -qm "feat(data_source): <CLAVE>-<TICKET2> agregar ingesta <tabla2>"
git -C "$A" add $D/<tabla3>/ && git -C "$A" commit -qm "feat(data_source): <CLAVE>-<TICKET3> agregar ingesta <tabla3>"
# models: primero el source del dominio (épica), luego un commit por modelo
git -C "$M" add $S/__sources.yml                         && git -C "$M" commit -qm "feat(std_<dominio>): <CLAVE>-<TICKET-EPICA> agregar source raw_<sis> al dominio"
git -C "$M" add $S/<sis>_<tabla1>/              && git -C "$M" commit -qm "feat(std_<dominio>): <CLAVE>-<TICKET1> agregar modelo std de <tabla1>"
git -C "$M" add $S/<sis>_<tabla2>/      && git -C "$M" commit -qm "feat(std_<dominio>): <CLAVE>-<TICKET2> agregar modelo std de <tabla2>"
git -C "$M" add $S/<sis>_<tabla3>/   && git -C "$M" commit -qm "feat(std_<dominio>): <CLAVE>-<TICKET3> agregar modelo std de <tabla3>"
for R in "$A" "$M"; do echo "== $(basename "$R")"; git -C "$R" status -s; git -C "$R" log --oneline origin/<rama-base>..HEAD; done


----

for R in "$A" "$M"; do git -C "$R" push -q -u origin "$F" && echo "$(basename "$R"): ok"; done


---


cd "$SCRIPTS" && bash flujo_ingesta.sh <sis> <CLAVE>-<TICKET-EPICA> <sufijo> 7
