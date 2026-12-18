# Reemplazar antes de correrlo: <TICKET> (número del ticket) y <CLAVE> (prefijo Jira), ambos en el mensaje del commit. Requiere $B, $W y $M del bloque anterior (misma sesión) y estar dentro del worktree parse del ticket.
# Commit de known_debt.txt (y todo lo trackeado que haya cambiado) + push a la rama -v2, y quita el worktree parse.
RAMA=${B#origin/}
git commit -qam "chore(ci): <CLAVE>-<TICKET> registrar estructura de models_entities como deuda conocida" \
  && git push -q origin "HEAD:$RAMA" && git log --oneline -1
cd - >/dev/null && git -C "$M" worktree remove "$W" && git -C "$M" worktree prune
