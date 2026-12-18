# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree) y <dbt-proyecto> (carpeta del proyecto dbt; aparece 4 veces dentro del Python). Requiere $REPOS y el worktree wt-<TICKET>-parse del bloque anterior; PyYAML instalado.
# Solo lectura: lista sources declarados en más de un archivo (dbt parse falla) y source('a','b') usados en models_entities que no están declarados (source o tabla).
cd "$REPOS/wt-<TICKET>-parse" && python - <<'PYEOF'
import re, glob, yaml, collections
decl = collections.defaultdict(list)          # source -> [archivo]
tablas = collections.defaultdict(set)         # source -> {tabla}
for f in glob.glob("<dbt-proyecto>/models/**/*.yml", recursive=True):
    try: d = yaml.safe_load(open(f, encoding="utf-8")) or {}
    except Exception as e: print("YAML inválido:", f, type(e).__name__); continue
    for s in d.get("sources") or []:
        decl[s["name"]].append(f.replace("<dbt-proyecto>/models/", ""))
        tablas[s["name"]] |= {t["name"] for t in s.get("tables") or []}
print("== sources declarados en más de un archivo (dbt parse falla)")
for s, fs in decl.items():
    if len(fs) > 1: print(f"  {s}: {', '.join(fs)}")
usados = set()
for f in glob.glob("<dbt-proyecto>/models/models_entities/**/*.sql", recursive=True):
    usados |= set(re.findall(r"source\(\s*['\"](\w+)['\"]\s*,\s*['\"](\w+)['\"]", open(f, encoding="utf-8").read()))
print("== source() usados que no están declarados")
for s, t in sorted(usados):
    if s not in decl: print(f"  FALTA source {s}")
    elif t not in tablas[s]: print(f"  FALTA tabla {s}.{t}")
print("listo")
PYEOF
cd - >/dev/null
