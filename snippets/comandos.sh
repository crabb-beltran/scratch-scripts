# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree) y <dbt-proyecto> (carpeta del proyecto dbt; aparece en la ruta del Python). Requiere $REPOS, el worktree wt-<TICKET>-parse y PyYAML. Python 3.12+ (el f-string final lleva una barra invertida dentro de la expresión; en versiones anteriores da SyntaxError).
# Quita del models_entities/__sources.yml el bloque del source raw_flexcube_financial_asset (hasta la siguiente entrada del mismo nivel), valida que el YAML siga cargando y conserva el fin de línea (CRLF/LF). No hace commit.
cd "$REPOS/wt-<TICKET>-parse" && python - <<'PYEOF'
import re, yaml
f = "<dbt-proyecto>/models/models_entities/__sources.yml"
raw = open(f, "rb").read(); eol = b"\r\n" if b"\r\n" in raw else b"\n"
lines = raw.decode("utf-8").replace("\r\n", "\n").split("\n")
ini = next((i for i, l in enumerate(lines) if re.match(r"^(\s*)-\s+name:\s*['\"]?raw_flexcube_financial_asset['\"]?\s*$", l)), None)
if ini is None: raise SystemExit("no se encontró el bloque")
ind = len(lines[ini]) - len(lines[ini].lstrip())
fin = ini + 1
while fin < len(lines):
    l = lines[fin]
    if l.strip() and (len(l) - len(l.lstrip())) <= ind: break
    fin += 1
nuevo = lines[:ini] + lines[fin:]
d = yaml.safe_load("\n".join(nuevo))
assert all(s["name"] != "raw_flexcube_financial_asset" for s in d.get("sources") or []), "el source sigue"
open(f, "wb").write("\n".join(nuevo).encode("utf-8").replace(b"\n", eol))
print(f"borradas {fin-ini} líneas · sources restantes: {len(d.get('sources') or [])} · fin de línea {'CRLF' if eol==b'\r\n' else 'LF'}")
PYEOF
git diff --stat
