# Reemplazar antes de correrlo: <fuente_raw> y <dominio> (solo en el mensaje de commit), <TICKET>, <rama-base>.
# Requiere $M = ruta del repo de modelos y $F = ruta RELATIVA a $M del __sources.yml (ej. <dbt-proyecto>/models/std_<dominio>/__sources.yml;
# la define el bloque anterior). Lista los nombres de fuente del YAML, luego hace `commit -a` (TODO lo trackeado y modificado) y
# `push` de la rama actual, y corre los checks de CI. Si $F está vacío o mal, el primer comando falla y el resto corre igual.
(cd "$M" && python -c "import yaml;d=yaml.safe_load(open('$F'));print([s['name'] for s in d['sources']])")
git -C "$M" commit -qam "chore(models): <TICKET> conservar source <fuente_raw> en std_<dominio>" && git -C "$M" push -q
(cd "$M" && python ci/checks/run_checks.py --base origin/<rama-base> 2>&1 | grep -E "^\[|^\s+x" | cut -c1-140)
