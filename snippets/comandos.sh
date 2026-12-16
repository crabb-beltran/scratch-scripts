# Reemplazar antes de correrlo: <sis> y <patron_tabla> (texto que debe contener el nombre de las tablas a listar).
# Ejecutar desde scripts/ (verificar_gen.py y gen_ingestas.py en la misma carpeta). REGENERA out/<sis>/ (el generador
# conserva las ediciones de in/, pero corre sobre tu estado actual). Imprime por tabla coincidente: tabla | filtro | owner_db |
# estado. Requiere la columna `filtro` en <sis>_tablas.csv (v6.11+) y `owner_db`; si falta, KeyError. La salida puede traer
# nombres y filtros reales: no pegarla en el repo.
python verificar_gen.py gen_ingestas.py
python gen_ingestas.py <sis> 2>&1 | grep -E "Gobierno \(|resultado:|AVISO"
python -c "
import csv
for r in csv.DictReader(open('out/<sis>/in/<sis>_tablas.csv',encoding='utf-8-sig'),delimiter=';'):
    if '<patron_tabla>' in r['tabla']: print(r['tabla'],'|',r['filtro'],'|',r['owner_db'],'|',r['estado'])"
