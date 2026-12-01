# carpeta: <ruta-scratch>/scripts
# Reemplazar antes de correr: <ruta-scratch> · <sis>
cd "<ruta-scratch>/scripts"
python - <<'EOF'
import csv, collections
d = 'out/<sis>/in/'
pk = collections.defaultdict(list)
for r in csv.DictReader(open(d+'<sis>_ddl.csv', encoding='utf-8-sig'), delimiter=';'):
    r = {k.strip().lower(): (v or '').strip() for k, v in r.items()}
    if r['pk_position'].isdigit(): pk[r['table_name'].upper()].append((int(r['pk_position']), r['column_name'].upper()))
for r in csv.DictReader(open(d+'<sis>_tablas.csv', encoding='utf-8-sig'), delimiter=';'):
    ddl = '|'.join(c for _, c in sorted(pk.get(r['tabla_fuente'].upper(), [])))
    ok = 'OK' if ddl and ddl.upper() == r['llave_unica'].upper() else ('SIN PK EN DDL' if not ddl else 'DISTINTA')
    print(f"{ok:14} {r['tabla']:42} ddl={ddl or '-':28} csv={r['llave_unica']}")
EOF
