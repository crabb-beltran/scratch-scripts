# Reemplazar antes de correrlo: <VAR_DATASET_RAW> (variable dbt residual), <fuente_raw> (nombre de la source residual),
# <dbt-proyecto> (carpeta del proyecto dbt), <TICKET>, <rama-base>. Requiere $M = ruta del repo de modelos.
# ATENCIÓN: el `commit -a` incluye TODO lo trackeado y modificado, y `push` empuja la rama actual: corre primero el grep
# y revisa `git -C "$M" status -s`. Los checks de CI pueden listar nombres reales: no pegarlos en el repo.
grep -rn "<VAR_DATASET_RAW>\|source('<fuente_raw>'" "$M/<dbt-proyecto>" "$M/dbt_project.yml"
git -C "$M" commit -qam "chore(models): <TICKET> retirar source <fuente_raw> residual" && git -C "$M" push -q
(cd "$M" && python ci/checks/run_checks.py --base origin/<rama-base> 2>&1 | grep -E "^\[|^\s+x" | cut -c1-140)
