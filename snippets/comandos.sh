# Reemplazar antes de correrlo: <tabla> (carpeta del modelo std, sin el prefijo del sistema si aplica). Antes definir M=<carpeta-repos>/<repo-models>. Requiere PyYAML.
# Solo lectura (salvo fetch): lee de origin/co-dev los schema.yml de la tabla y muestra, por columna, la var PT_* y los ultimos 5 caracteres de su valor en vars.ambientes.dev.
cd "$M" && git fetch origin -q && py -3.15 - <<'PY'
import subprocess, re, yaml
R = "origin/co-dev"
COLS = {"debtor_category", "embargo_flag", "commercial_classification",
        "economic_activity", "economic_sub_activity", "ciiu_activity"}

def git(*a):
    return subprocess.run(["git", *a], capture_output=True, check=True).stdout.decode("utf-8")

def find(d, k):
    if isinstance(d, dict):
        if k in d:
            return d[k]
        for v in d.values():
            r = find(v, k)
            if r is not None:
                return r

dev = find(yaml.safe_load(git("show", f"{R}:dbt_project.yml")), "ambientes")["dev"]
rutas = [p for p in git("ls-tree", "-r", "--name-only", R).splitlines()
         if "<tabla>/" in p and p.endswith("schema.yml")]
print("archivos:", len(rutas))
for p in rutas:
    for m in yaml.safe_load(git("show", f"{R}:{p}"))["models"]:
        print("==", m["name"])
        for c in m.get("columns", []):
            if c["name"].lower() in COLS:
                for k in re.findall(r"PT_\w+", str(c.get("policy_tags"))):
                    print(f'{c["name"]:28} {k:32} {str(dev.get(k, "SIN VALOR"))[-5:]}')
PY
