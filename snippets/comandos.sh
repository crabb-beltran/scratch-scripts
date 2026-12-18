# Reemplazar antes de correrlo: <rama-feature> (rama nueva completa, feature/DL2-<CLAVE>-<TICKET>-<sufijo>), <rama-base> (rama de la ingesta anterior, de la que se parte), <sis> (sistema origen), <CLAVE>-<TICKET> (clave completa del ticket nuevo) y <sufijo> (sufijo de la rama nueva). Requiere $A, $M y $SCRIPTS (más lo que pida flujo_ingesta.sh: $REPOS, $DIR_ARTIFACTS, $DIR_MODELS, $DBT_PROYECTO).
# Parte 1: crea la rama nueva en artifacts y models desde la rama base (sin tracking). Parte 2: corre flujo_ingesta.sh con GEN_OPTS vacío (sin --solo-prd); el último argumento (2) es el paso_inicial: arranca en el paso 2 y se salta el 1.
F=<rama-feature>
for R in "$A" "$M"; do
  git -C "$R" fetch -q origin && git -C "$R" switch -q -c "$F" origin/<rama-base> --no-track \
    && echo "$(basename "$R"): $(git -C "$R" status -sb | head -1)"
done
cd "$SCRIPTS" && GEN_OPTS= bash flujo_ingesta.sh <sis> <CLAVE>-<TICKET> <sufijo> 2
