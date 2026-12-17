#!/usr/bin/env bash
# flujo_ingesta.sh · Flujo completo de una ingesta DL 2.0 con el generador (artifacts + data-models).
# Pasos: 1 ramas desde co-prd · 2 generador · 3 completar y regenerar · 4 copiar a la rama · 5 checks co-prd
#        6 commit/push feature · 7 rama auxiliar -dev (merge + retiro de lo viejo + conflictos) · 8 checks co-dev y push
#
# Uso:  bash flujo_ingesta.sh <sis> <ticket> <sufijo-rama> [paso_inicial] [nombre_dl2]
#   ej: bash flujo_ingesta.sh sistemax TICKET-123 ingesta-sistemax
#       bash flujo_ingesta.sh sistemy TICKET-456 ingesta-sistemy 7 nombre-dl2
#   <sis>          código de entrada del generador (out/<sis>/)
#   [nombre_dl2]   nombre DL 2.0 del sistema si difiere del código (carpeta co/data_source/<nombre>)
# Variables OBLIGATORIAS (los valores del cliente viven en tu entorno local, no en este archivo):
#   SCRIPTS=<ruta>/scratch/scripts   REPOS=<ruta>/<carpeta-con-los-repos>
#   DIR_ARTIFACTS=<carpeta del repo de artifacts>   DIR_MODELS=<carpeta del repo de modelos>   DBT_PROYECTO=<carpeta del proyecto dbt>
# Variables opcionales:
#   VIEJOS_ART="co/data_source/x/old ..."   VIEJOS_MOD="<proyecto-dbt>/models/std_x/old ..."   (rutas a retirar en la rama -dev)
#
# Cada paso pide confirmación antes de ejecutarse y se detiene si algo falla. Nunca hace force push.
# No muestra valores de variables.yaml (solo nombres de llaves). Mandato: revisar la salida de cada paso antes de seguir.
# 16-dic-2026 (v6.12): paso 7 aplica dev_merge/ y viejos_mod_dev.txt del generador. 15-dic (v6.11): paso 4 copia SOLO tablas LISTO (siempre vía copiar_a_repos.sh); paso 7 exige la feature en origin.
set -euo pipefail

SIS=${1:?sistema (código del generador)}; TICKET=${2:?ticket, ej. TICKET-123}; SUF=${3:?sufijo de rama, ej. ingesta-sistemax}
DESDE=${4:-1}; NOM=${5:-$SIS}
GEN_OPTS=${GEN_OPTS:-}   # v6.12.3: GEN_OPTS=--solo-prd -> solo tablas LISTO PRD (rama del PR a producción)
SCRIPTS=${SCRIPTS:?definir SCRIPTS (ruta de scratch/scripts)}
REPOS=${REPOS:?definir REPOS (carpeta que contiene los repos)}
DBT=${DBT_PROYECTO:?definir DBT_PROYECTO (carpeta del proyecto dbt)}
A=$REPOS/${DIR_ARTIFACTS:?definir DIR_ARTIFACTS}; M=$REPOS/${DIR_MODELS:?definir DIR_MODELS}
RAMA=feature/DL2-$TICKET-$SUF; RAMA_DEV=$RAMA-dev
OUT=$SCRIPTS/out/$SIS/out

pausa() { echo; read -r -p ">> $1  [Enter = ejecutar · s = saltar · q = salir] " r; case "$r" in q) exit 0;; s) return 1;; *) return 0;; esac; }
titulo() { echo; echo "================ PASO $1 · $2 ================"; }
limpio() { [ -z "$(git -C "$1" status --porcelain)" ] || { echo "ERROR: $1 tiene cambios sin commit:"; git -C "$1" status -s | head; exit 1; }; }
marcadores() { grep -rlE '^(<<<<<<<|=======|>>>>>>>)' "$@" 2>/dev/null || true; }
# run_checks.py sale con código != 0 si hay [FALLA]: no debe cortar el script (se informa y se sigue con el otro repo)
checks() { (cd "$1" && python ci/checks/run_checks.py --base "origin/$2" 2>&1 | grep -E '^\[|^\s+x' | cut -c1-140) || true; }
# Revierte en el árbol de trabajo los archivos versionados cuyo único cambio es la línea de marca dl2-gen (fecha) o el fin de
# línea: así no hay commits de archivos ya enviados que no cambiaron (aplica a artifacts y data-models).
solo_marca() {
  local R=$1 n=0 f
  while IFS= read -r f; do
    [ -f "$R/$f" ] || continue
    if diff -q --strip-trailing-cr <(git -C "$R" show "HEAD:$f" | grep -Ev '^(#|--) dl2-gen: ') \
                                    <(grep -Ev '^(#|--) dl2-gen: ' "$R/$f") >/dev/null; then
      git -C "$R" checkout -q -- "$f"; n=$((n+1))
    fi
  done < <(git -C "$R" diff --name-only)
  echo "$(basename "$R"): $n archivos con cambio solo de fecha/fin de línea revertidos"
}
# filas de la tabla principal de ESTADO.md (la de estrategia de carga repite los nombres de tabla)
# v6.10: LISTO PRD = lista con aval de Gobierno (todas sus columnas `aprobado`); LISTO = lista para dev
FILA_EST='\| (LISTO PRD|LISTO|BORRADOR|SIN FUENTE) \|'
estado() { grep -E "^\| ${NOM}_[^|]*${FILA_EST}" "$OUT/ESTADO.md" | cut -c1-260 || true; }
contar() { listos=$(grep -cE "^\| ${NOM}_[^|]*\| LISTO( PRD)? \|" "$OUT/ESTADO.md" || true)
           total=$(grep -cE "^\| ${NOM}_[^|]*${FILA_EST}" "$OUT/ESTADO.md" || true)
           prd=$(grep -cE "^\| ${NOM}_[^|]*\| LISTO PRD \|" "$OUT/ESTADO.md" || true); }

# ---------------------------------------------------------------- 1. ramas desde co-prd
paso1() {
  titulo 1 "ramas $RAMA desde co-prd (artifacts y data-models)"
  for R in "$A" "$M"; do limpio "$R"; done
  pausa "crear/actualizar $RAMA en ambos repos" || return 0
  for R in "$A" "$M"; do
    git -C "$R" fetch -q --prune origin
    if git -C "$R" show-ref -q --verify "refs/heads/$RAMA"; then git -C "$R" switch -q "$RAMA"
    elif git -C "$R" show-ref -q --verify "refs/remotes/origin/$RAMA"; then git -C "$R" switch -q -c "$RAMA" "origin/$RAMA"
    else git -C "$R" switch -q -c "$RAMA" origin/co-prd --no-track; fi
    echo "$(basename "$R"): $(git -C "$R" status -sb | head -1)"
  done
}

# ---------------------------------------------------------------- 2. generador
paso2() {
  titulo 2 "generador ($SIS)"
  echo "sha generador: $(sha256sum "$SCRIPTS/gen_ingestas.py" | cut -c1-16)"
  pausa "correr python gen_ingestas.py $SIS $GEN_OPTS" || return 0
  (cd "$SCRIPTS" && python gen_ingestas.py "$SIS" $GEN_OPTS 2>&1 | grep -E "Gobierno \(|migración|resultado:|AVISO lista maestra|^\s+\[" || true)
  estado
}

# ---------------------------------------------------------------- 3. completar y regenerar hasta LISTO
paso3() {
  titulo 3 "completar pendientes y regenerar"
  cat <<EOF
Completar a mano (se conservan entre corridas):
  - $SCRIPTS/out/$SIS/in/${SIS}_tablas.csv    ticket, estrategia, llaves, dominio/subdominio (conexion/owner_db/usuario/password = llaves del sistema)
  - $SCRIPTS/out/$SIS/in/${SIS}_columnas.csv  policy_tag, descripcion y expresion de las columnas pendiente -> estado_gobierno = dev
  - $SCRIPTS/out/$SIS/in/${SIS}_gobierno.csv  (opcional) hoja Metadata Data del archivo de productivizacion, exportada a CSV:
                                             aplica tag y descripcion de Gobierno (aprobado) -> tablas LISTO PRD
  - $OUT/artifacts/co/variables.yaml          valores de las llaves ${NOM^^}_* (dev y prd)
  - YAML de out/: consulta (expresiones AS y WHERE de DL 1.0) si aplica
EOF
  while :; do
    echo; read -r -p ">> [Enter = regenerar y ver estado · c = continuar al paso 4 · q = salir] " r
    case "$r" in q) exit 0;; c) return 0;; esac
    (cd "$SCRIPTS" && python gen_ingestas.py "$SIS" $GEN_OPTS 2>&1 | grep -E "Gobierno \(|resultado:|AVISO lista maestra" || true); estado
    echo "llaves en los YAML:"; grep -hoE '\{[A-Z0-9_]+(CREDENTIALS|OWNER_DB|_HOST)\}|\{JDBC_[A-Z0-9_]+\}|csv.encoding' \
      "$OUT"/artifacts/co/data_source/"$NOM"/*/*.yaml 2>/dev/null | sort | uniq -c || true
    contar
    if [ "$listos" = "$total" ] && [ "$total" != "0" ]; then
      echo; read -r -p ">> Todas LISTO ($listos de $total; con aval de Gobierno para prd: $prd). ¿Continuar al paso 4? [Enter = sí · n = seguir regenerando · q = salir] " r
      case "$r" in q) exit 0;; n) continue;; *) return 0;; esac
    fi
    echo "LISTO $listos de $total (LISTO PRD: $prd): completar los pendientes de ESTADO.md y regenerar (c = seguir solo con las LISTO)"
  done
}

# ---------------------------------------------------------------- 4. copiar a la rama de trabajo
paso4() {
  titulo 4 "copiar out/ a $RAMA"
  for R in "$A" "$M"; do [ "$(git -C "$R" branch --show-current)" = "$RAMA" ] || { echo "ERROR: $R no está en $RAMA"; exit 1; }; done
  contar
  echo "tablas LISTO: $listos de $total (LISTO PRD, con aval de Gobierno: $prd)"
  if [ "$listos" = "0" ]; then
    echo "Ninguna tabla LISTO: no hay nada que copiar. Volver al paso 3."; return 0
  fi
  [ "$listos" = "$total" ] || echo "Copia parcial: solo las $listos tablas LISTO; las BORRADOR se quedan en out/."
  # copiar_a_repos.sh filtra por estado LISTO y no pisa un all_tables del repo editado a mano (sin marca dl2-gen)
  pausa "bash copiar_a_repos.sh (tablas LISTO + variables.yaml + dbt_project.yml + __sources.yml)" || return 0
  bash "$OUT/copiar_a_repos.sh"
  PC="co/data_source/$NOM/all_tables/${NOM}_all_tables.yaml"
  if [ -f "$A/$PC" ] && ! grep -q "$PC" "$A/ci/checks/known_debt.txt"; then
    pausa "registrar la prueba de conexión en known_debt.txt" && echo "file:$PC  # $TICKET prueba de conexion" >> "$A/ci/checks/known_debt.txt"
  fi
  for R in "$A" "$M"; do solo_marca "$R"; done
  for R in "$A" "$M"; do echo "== $(basename "$R")"; git -C "$R" status -s; done
  echo "Revisar: solo tablas LISTO, carpeta std_<dominio> correcta y all_tables sin cambios si ya estaba en co-prd."
}

# ---------------------------------------------------------------- 5. checks contra co-prd
paso5() {
  titulo 5 "checks contra co-prd"
  pausa "run_checks.py --base origin/co-prd en ambos repos" || return 0
  for R in "$A" "$M"; do echo "== $(basename "$R")"; checks "$R" co-prd; done
  echo "Si hay líneas x: corregir antes del paso 6."
}

# ---------------------------------------------------------------- 6. commit y push de la feature
paso6() {
  titulo 6 "commit y push de $RAMA"
  for R in "$A" "$M"; do solo_marca "$R"; done
  # Convención gitflow §7: <tipo>(<alcance>): <LLAVE-JIRA> <descripción en infinitivo>. feat solo en el primer envío del
  # cambio: si la rama (local o remota) ya tiene un commit feat sobre co-prd, lo siguiente es fix (corrección/ajuste).
  tipo() { if git -C "$1" log --format=%s origin/co-prd..HEAD 2>/dev/null | grep -qE '^feat(\(|:)'; then echo fix; else echo feat; fi; }
  alc_mod() { local d; d=$(git -C "$M" status --porcelain -- "$DBT/models" | sed -nE 's#.*models/(std_[^/]+)/.*#\1#p' | sort -u)
              [ "$(echo "$d" | grep -c .)" = 1 ] && echo "$d" || echo models; }
  tA=$(tipo "$A"); tM=$(tipo "$M")
  MSG_A="$tA(data_source): $TICKET $([ "$tA" = feat ] && echo agregar || echo ajustar) ingesta $NOM"
  MSG_M="$tM($(alc_mod)): $TICKET $([ "$tM" = feat ] && echo agregar || echo ajustar) modelos std de $NOM"
  msg() { echo "mensaje propuesto: $1"; read -r -p ">> Enter = usarlo · o escribe otro mensaje: " r; MSG=${r:-$1}; }
  pausa "commit + push en artifacts" && { git -C "$A" add -A co ci/checks/known_debt.txt; msg "$MSG_A"
    git -C "$A" commit -qm "$MSG" && git -C "$A" push -qu origin "$RAMA" && git -C "$A" log --oneline -1; }
  pausa "commit + push en data-models" && { git -C "$M" add -A "$DBT" dbt_project.yml; msg "$MSG_M"
    git -C "$M" commit -qm "$MSG" && git -C "$M" push -qu origin "$RAMA" && git -C "$M" log --oneline -1; }
  echo "NO abrir PR de $RAMA a co-dev: la integración con co-dev va por $RAMA_DEV (paso 7). $RAMA es para el PR a co-prd."
}

# ---------------------------------------------------------------- 7. rama auxiliar -dev: merge + retiro + conflictos
paso7() {
  titulo 7 "rama auxiliar $RAMA_DEV desde co-dev"
  for R in "$A" "$M"; do
    limpio "$R"
    git -C "$R" fetch -q origin
    # sin la feature en origin el merge no trae nada y el retiro de lo viejo dejaría co-dev sin los modelos
    git -C "$R" rev-parse -q --verify "origin/$RAMA" >/dev/null \
      || { echo "ERROR: origin/$RAMA no existe en $(basename "$R"): correr antes los pasos 4 a 6"; exit 1; }
    pausa "$(basename "$R"): crear $RAMA_DEV, merge de $RAMA y retiro de lo viejo" || continue
    git -C "$R" switch -q -c "$RAMA_DEV" origin/co-dev --no-track 2>/dev/null || git -C "$R" switch -q "$RAMA_DEV"
    git -C "$R" merge --no-ff --no-commit "origin/$RAMA" 2>&1 | grep -iE 'conflict|automatic|already' || true
    VIEJOS=$([ "$R" = "$A" ] && echo "${VIEJOS_ART:-}" || echo "${VIEJOS_MOD:-}")
    # v6.12 (G28): el generador detecta los modelos que en co-dev están en otra carpeta (dominio anterior)
    if [ "$R" = "$M" ] && [ -z "$VIEJOS" ] && [ -s "$OUT/viejos_mod_dev.txt" ]; then
      VIEJOS=$(cat "$OUT/viejos_mod_dev.txt"); echo "VIEJOS_MOD desde viejos_mod_dev.txt:"; echo "$VIEJOS" | sed 's/^/  /'
    fi
    for v in $VIEJOS; do [ -e "$R/$v" ] && git -C "$R" rm -rq -- "$v" && echo "retirado: $v"; done
    # v6.12 (G26/G28): __sources.yml esperados en la rama -dev (base co-dev + raw_<sis>; tablas retiradas del dominio anterior)
    if [ "$R" = "$M" ] && [ -f "$OUT/dev_merge/BASES" ]; then
      while read -r blob rel; do
        actual=$(git -C "$M" rev-parse -q --verify "origin/co-dev:$rel" 2>/dev/null || echo none)
        if [ "$actual" != "$blob" ]; then
          echo "AVISO $rel cambió en co-dev desde la generación: no se aplica (regenerar con el paso 2 y repetir el paso 7)"; continue
        fi
        cp "$OUT/dev_merge/models/$rel" "$M/$rel" && git -C "$M" add -- "$rel" && echo "dev_merge aplicado: $rel"
      done < "$OUT/dev_merge/BASES"
    fi
    echo "en conflicto:"; git -C "$R" diff --name-only --diff-filter=U
  done
  cat <<EOF

Resolver a mano en VS Code (Accept Both y depurar):
  - co/variables.yaml: UN solo grupo # ${NOM^^} por bloque, valores de dev en co-dev
  - dbt_project.yml: vars del sistema una sola vez, conservando las de co-dev (no --theirs)
  - __sources.yml: los que trae dev_merge/ ya quedaron resueltos; otro en conflicto: unir ambos lados (no --theirs)
  - known_debt.txt: conservar ambas líneas
EOF
}

# ---------------------------------------------------------------- 8. verificación, checks co-dev y push
paso8() {
  titulo 8 "verificar conflictos, checks co-dev y push de $RAMA_DEV"
  for R in "$A" "$M"; do
    [ "$(git -C "$R" branch --show-current)" = "$RAMA_DEV" ] || { echo "$(basename "$R"): no está en $RAMA_DEV, se omite"; continue; }
    echo "== $(basename "$R")"
    m=$(cd "$R" && marcadores co ci dbt_project.yml "$DBT"); [ -z "$m" ] || { echo "ERROR: marcadores en: $m"; exit 1; }
    for y in "$R/co/variables.yaml" "$R/dbt_project.yml"; do
      [ -f "$y" ] && python -c "import yaml,sys;yaml.safe_load(open(sys.argv[1],encoding='utf-8'));print('yaml OK', sys.argv[1].rsplit('/',1)[-1])" "$y"
    done
    checks "$R" co-dev
    pausa "commit + push de $RAMA_DEV en $(basename "$R")" || continue
    D="chore($([ "$R" = "$A" ] && echo data_source || echo models)): $TICKET integrar $NOM en co-dev"   # §2: chore = sincronización
    echo "mensaje propuesto: $D"; read -r -p ">> Enter = usarlo · o escribe otro mensaje: " r
    git -C "$R" add -A && git -C "$R" commit -qm "${r:-$D}" \
      && git -C "$R" push -qu origin "$RAMA_DEV" && git -C "$R" log --oneline -1
  done
  echo; echo "Siguiente: PR $RAMA_DEV -> co-dev (ambos repos), deploy y validación (landing, fechas, std)."
  echo "Después: PR $RAMA -> co-prd (L-J antes de 2 p. m.; solo tablas LISTO PRD = aval de Gobierno) y limpieza de ramas tras el merge."
}

for n in 1 2 3 4 5 6 7 8; do [ "$n" -ge "$DESDE" ] && "paso$n"; done
