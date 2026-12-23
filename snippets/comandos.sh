# Reemplazar antes de correrlo: <carpeta-scratch>, <sis> (sigla del sistema) y <dbt-proyecto>. Antes definir A y M con las rutas de los repos. Correr con la rama correcta en cada uno.
# SOBRESCRIBE en los repos los JSON y schema.yml que YA existen con los generados en out/<sis>/out (sin dev_merge; los nuevos se omiten). Luego muestra status y tamaño del diff, con y sin CR. Sin commit.
cd <carpeta-scratch>/scripts
n=0; while read -r f; do d="$A/co/data_source/<sis>/${f##*/co/data_source/<sis>/}"; [ -f "$d" ] && cp "$f" "$d" && n=$((n+1)); done < <(find out/<sis>/out -name dev_merge -prune -o -path '*/co/data_source/<sis>/*.json' -print); echo "json: $n"
n=0; while read -r f; do d="$M/<dbt-proyecto>/models/${f##*/<dbt-proyecto>/models/}"; [ -f "$d" ] && cp "$f" "$d" && n=$((n+1)); done < <(find out/<sis>/out -name dev_merge -prune -o -path '*/<dbt-proyecto>/models/*/<sis>_*/schema.yml' -print); echo "schema: $n"
for R in "$A" "$M"; do
  echo "== $(basename "$R")"
  git -C "$R" status -s | awk '{print $1}' | sort | uniq -c
  git -C "$R" diff --shortstat
  git -C "$R" diff --ignore-cr-at-eol --shortstat
done
