# carpeta: <ruta-scratch>/scripts
# Reemplazar antes de correr: <ruta-scratch> · <sis>
cd "<ruta-scratch>/scripts"
cp out/<sis>/in/<sis>_ddl.csv out/<sis>/in/<sis>_ddl.csv.bak
python - <<'EOF'
from pathlib import Path
p = Path('out/<sis>/in/<sis>_ddl.csv')
t = p.read_text(encoding='utf-8-sig')
def fix(s):
    try: return s.encode('cp1252').decode('utf-8')
    except (UnicodeEncodeError, UnicodeDecodeError): return s
n = sum(1 for l in t.splitlines() if 'Ã' in l)
p.write_text('\n'.join(fix(l) if 'Ã' in l else l for l in t.splitlines()) + '\n', encoding='utf-8')
print(n, 'líneas reparadas; quedan con Ã:', sum('Ã' in l for l in p.read_text(encoding='utf-8').splitlines()))
EOF
grep -c 'Ã' out/<sis>/in/<sis>_columnas.csv
