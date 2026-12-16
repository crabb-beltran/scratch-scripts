# Reemplazar antes de correrlo: <dbt-proyecto>, <dominio> (std_<dominio>), <rama-base> (rama cuya versión del archivo se
# toma como base), <sis> (la fuente se llama raw_<sis>; el script la busca como `  - name: 'raw_<sis>'`, con comillas simples
# y sangría de 2). Requiere $M = ruta del repo de modelos. SOBRESCRIBE el __sources.yml del working tree: parte de la copia
# de origin/<rama-base> y le agrega al final el bloque raw_<sis> (y todo lo que siga) del archivo actual; conserva el EOL de la base.
# Sin .bak: lo actual solo se recupera si está en git. Usa /tmp/base.yml como temporal. Imprime el archivo resultante
# (puede traer nombres reales: no pegarlo en el repo).
F=<dbt-proyecto>/models/std_<dominio>/__sources.yml
(cd "$M" && git show origin/<rama-base>:$F > /tmp/base.yml && python - "$F" <<'PY'
import sys
f=sys.argv[1]
base=open('/tmp/base.yml','rb').read().decode('utf-8')
cur=open(f,'rb').read().decode('utf-8').replace('\r\n','\n')
eol='\r\n' if '\r\n' in base else '\n'
blk=cur[cur.index("  - name: 'raw_<sis>'"):].rstrip('\n')+'\n'
out=base.replace('\r\n','\n').rstrip('\n')+'\n\n'+blk
open(f,'wb').write(out.replace('\n',eol).encode('utf-8'))
PY
)
cat "$M/$F"
