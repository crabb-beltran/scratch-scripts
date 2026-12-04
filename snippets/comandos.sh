# repo: <repo-artifacts> (desde la raíz del repo)
# Reemplazar antes de correrlo: <sis> (sistema, carpeta en data_source) · <PLACEHOLDER> (prefijo de marcador de plantilla que no debe quedar sin resolver, p. ej. SISTEMA_)
python -c "import yaml;d=yaml.safe_load(open('co/data_source/<sis>/all_tables/<sis>_all_tables.yaml',encoding='utf-8'));q=d['extractor']['query_string'];print(len(q.splitlines()),'línea(s)');print(q[:90])"
grep -rn '<PLACEHOLDER>' co/data_source/*/all_tables/ ; echo "<PLACEHOLDER>: $?"
python ci/checks/run_checks.py --base origin/co-prd --checks keys,render,syntax,structure
