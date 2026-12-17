# Reemplazar antes de correrlo: <TICKET> (número del ticket; en el nombre del worktree). Requiere $M y $REPOS.
# Sale del worktree fix (cd a la carpeta padre de $REPOS), lo quita, poda y lista los worktrees restantes.
cd "$REPOS/.." 2>/dev/null; git -C "$M" worktree remove "$REPOS/wt-<TICKET>-fix"; git -C "$M" worktree prune; git -C "$M" worktree list
