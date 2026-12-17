# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree) y <CLAVE> (prefijo Jira, en el commit). Requiere $REPOS; la parte 3 usa $W y $RAMA (definidos en el bloque anterior, misma sesión). Las líneas de guiones son separadores visuales.
# Parte 1: cuenta líneas CRLF antes/después en los archivos del último commit. Parte 2: restaura CRLF donde el original lo tenía. Parte 3: commit + push a la rama del ticket.
W="$REPOS/wt-<TICKET>-fix"; cd "$W"
for f in $(git diff --name-only HEAD~1 HEAD); do echo "$(git show HEAD~1:"$f" | grep -c $'\r$') $(git show HEAD:"$f" | grep -c $'\r$') $f"; done



--------

python - <<'PYEOF'
import subprocess
fs = subprocess.run(["git","diff","--name-only","HEAD~1","HEAD"],capture_output=True,text=True).stdout.split()
for f in fs:
    antes = subprocess.run(["git","show",f"HEAD~1:{f}"],capture_output=True).stdout
    if b"\r\n" in antes:
        t = open(f,"rb").read().replace(b"\r\n",b"\n").replace(b"\n",b"\r\n")
        open(f,"wb").write(t); print("CRLF restaurado:", f)
PYEOF
git diff --stat HEAD~1
cd - >/dev/null


-----

git -C "$W" fetch -q origin && git -C "$W" merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git -C "$W" commit -qam "fix(models): <CLAVE>-<TICKET> restaurar fin de línea CRLF" \
  && git -C "$W" push -q origin "HEAD:$RAMA" && git -C "$W" log --oneline -1
