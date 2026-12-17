# Reemplazar antes de correrlo: <TICKET> (número del ticket) y <CLAVE> (prefijo Jira, en el commit). Correr desde el worktree fix del ticket (cwd = worktree); requiere $M. Las líneas de guiones son separadores visuales.
# Parte 1: crea /tmp/eol.py y lista CRLF antes/ahora por archivo del último commit. Parte 2: modo fix (restaura CRLF si el original lo tenía y ahora no). Parte 3: commit + push a la rama del ticket.
cat > /tmp/eol.py <<'PYEOF'
import subprocess, sys
fix = len(sys.argv) > 1 and sys.argv[1] == "fix"
sh = lambda *a: subprocess.run(["git", *a], capture_output=True).stdout
for f in sh("diff", "--name-only", "HEAD~1", "HEAD").decode().split():
    antes, ahora = sh("show", f"HEAD~1:{f}"), open(f, "rb").read()
    a, b = antes.count(b"\r\n"), ahora.count(b"\r\n")
    print(f"{a:6} {b:6}  {f}")
    if fix and a and not b:
        open(f, "wb").write(ahora.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n"))
        print("        -> CRLF restaurado")
PYEOF
python /tmp/eol.py


----

python /tmp/eol.py fix
git diff --stat HEAD~1


---

B=$(git -C "$M" branch -r | grep -i <TICKET> | head -1 | xargs); RAMA=${B#origin/}
git fetch -q origin && git merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git commit -qam "fix(models): <CLAVE>-<TICKET> restaurar fin de línea CRLF" \
  && git push -q origin "HEAD:$RAMA" && git log --oneline -1
