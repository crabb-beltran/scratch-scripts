# Correr en la raíz del repo, con el cherry-pick a medias y README.md ya recompuesto.
# Si README.md contiene la frase DMREFR, lo agrega y CONTINÚA el cherry-pick (crea el commit sin abrir editor). Luego muestra estado, diff contra co-dev y fin de línea. No hace push.
grep -c 'valida el costo con DMREFR' README.md && git add README.md && git -c core.editor=true cherry-pick --continue
git status -s
git diff --stat origin/co-dev HEAD
git diff origin/co-dev HEAD -- README.md | grep DMREFR
git ls-files --eol README.md
