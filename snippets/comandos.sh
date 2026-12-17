# Reemplazar antes de correrlo: <repo-artifacts> y <repo-models> (carpetas de los repos dentro de $REPOS). Requiere $REPOS. Solo para Git Bash en Windows (ps -W).
# DESTRUCTIVO: borra TODOS los *.lock dentro de .git de ambos repos. La primera línea solo informa: no detiene los git.exe que encuentre.
ps -W | grep -i "git\.exe" | grep -v grep || echo "sin procesos git"
for R in "$REPOS"/<repo-artifacts> "$REPOS"/<repo-models>; do
  find "$R/.git" -name "*.lock" -print -delete
done
