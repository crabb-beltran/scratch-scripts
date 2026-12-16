# Reemplazar antes de correrlo: <VAR_NUEVA> (nombre que dejó el merge/gen), <VAR_VIEJA> (nombre a conservar de la rama
# base), <TICKET>, <rama-base> (rama de la que se conserva). Requiere $M = ruta del repo de modelos.
# ATENCIÓN: edita dbt_project.yml in-place, hace `commit -a` (TODO lo modificado y trackeado, no solo este archivo) y
# `push` de la rama actual. Revisa `git -C "$M" status -s` y `diff` antes.
sed -i 's/^\(\s*\)<VAR_NUEVA>:/\1<VAR_VIEJA>:/' "$M/dbt_project.yml"
git -C "$M" commit -qam "chore(models): <TICKET> conservar <VAR_VIEJA> de <rama-base>" && git -C "$M" push -q
