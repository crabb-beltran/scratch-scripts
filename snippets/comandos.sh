# Reemplazar antes de correrlo: <repo-artifacts>, <repo-models>, <rama-feature> (la rama -dev es <rama-feature>-dev)
# Requiere $REPOS. DESTRUCTIVO en la rama -dev local: aborta el merge en curso, DESCARTA los cambios sin commit del repo
# (restore --staged --worktree), vuelve a la feature y BORRA la rama -dev local (branch -D). No toca origin.
# Revisar antes `git status` y `git log <rama-feature>-dev` si hay algo que conservar.
for R in "$REPOS"/<repo-artifacts> "$REPOS"/<repo-models>; do
  echo "== $(basename $R)"
  git -C $R merge --abort 2>/dev/null || true
  git -C $R restore --staged --worktree -- .
  git -C $R switch -q <rama-feature>
  git -C $R branch -D <rama-feature>-dev
  git -C $R status -sb | head -5
done
