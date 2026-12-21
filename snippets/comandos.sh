# Sin placeholders: se puede correr tal cual. Requiere $A y python (solo stdlib).
# Solo lectura: en origin/co-prd y origin/co-dev lista las variables de co/variables.yaml cuyo nombre contiene CAPTACIONES, en cuántos bloques están definidas y en cuántos archivos de co/ se usan como {VARIABLE} (primeros 4).
cd "$A" && python - <<'PYEOF'
import re, subprocess
g = lambda *a: subprocess.run(["git", *a], capture_output=True, text=True).stdout
for ref in ("origin/co-prd", "origin/co-dev"):
    var = g("show", f"{ref}:co/variables.yaml")
    keys = sorted({m.group(1) for m in re.finditer(r"^\s+([A-Z0-9_]*CAPTACIONES[A-Z0-9_]*)\s*:", var, re.M)})
    print(f"== {ref}")
    for k in keys:
        n = len(re.findall(rf"^\s+{k}\s*:", var, re.M))           # bloques donde está definida
        usos = [l.split(":")[1] for l in g("grep", "-l", f"{{{k}}}", ref, "--", "co").splitlines()
                if not l.endswith("variables.yaml")]
        print(f"  {k:40} definida {n}x · usada en {len(usos)} archivo(s)")
        for u in usos[:4]: print(f"      {u}")
PYEOF
