# Reemplazar antes de correrlo: <TICKET> (ticket del commit, <CLAVE>-<número>). Correr en la raíz del repo, en la rama de docs.
# Stagea README.md y docs, cuenta archivos con CRLF, muestra el diff staged, hace COMMIT y muestra estado y los 2 últimos commits. No hace push.
git add README.md docs
git ls-files --eol README.md docs | grep -c crlf
git diff --cached --stat
git commit -m "docs(repo): <TICKET> actualizar documentación y agregar guía de operación"
git status -s
git log --oneline -2
