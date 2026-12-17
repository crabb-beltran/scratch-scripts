# Ejecutar desde scripts/ (SCRIPTS=$PWD). Requiere $REPOS y $A (ruta del repo de artifacts) ya definidos.
export REPOS SCRIPTS=$PWD GEN_OPTS=--solo-prd
grep -c GEN_OPTS flujo_ingesta.sh
git -C "$A" fetch --prune origin 2>&1 | tail -3
