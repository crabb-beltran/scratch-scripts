# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el grep de la rama y el commit) y <CLAVE> (prefijo Jira, en el commit). Requiere $M y estar dentro del worktree parse del ticket. La línea de guiones es un separador visual.
# Parte 1: muestra el diff y las primeras 20 líneas cambiadas. Parte 2: commit + push a la rama -v2 del ticket.
git diff --stat
git diff -U0 | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' | head -20

---

RAMA=$(git -C "$M" branch -r | grep -- '<TICKET>.*-v2' | head -1 | xargs | sed 's#origin/##')
git fetch -q origin && git merge-base --is-ancestor "origin/$RAMA" HEAD \
  && git commit -qam "fix(models): <CLAVE>-<TICKET> retirar source duplicado raw_flexcube_financial_asset" \
  && git push -q origin "HEAD:$RAMA" && git log --oneline -1
