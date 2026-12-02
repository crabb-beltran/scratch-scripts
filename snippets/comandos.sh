# repo: <repo-artifacts> (solo lectura)
# Reemplazar antes de correrlo: <ruta-repos> · <repo-artifacts> · <ruta-scratch> · <rama-companero> · <sis-1> (sistema a comparar a mano vs generado) · <carpeta-1> (carpeta de tablas del compañero) · <sis-ok-jdbc> · <sis-gen-jdbc> · <sis-ok-cipher> · <sis-gen-cipher>
cd "<ruta-repos>/<repo-artifacts>"
git fetch -q origin
P=<ruta-scratch>/scripts/comparar_ingestas.py   # copiarlo ahí desde Descargas
primero() { git ls-tree -r --name-only $1 -- co/data_source/$2/ | grep -v all_tables | grep '\.yaml$' | head -1; }
SIS1_OK=$(git ls-tree -r --name-only origin/<rama-companero> -- co/data_source/<sis-1>/<carpeta-1>/ | grep -v _base | grep '\.yaml$' | head -1)
echo "### 1 JDBC: a mano vs generado"
python $P origin/<rama-companero>:$SIS1_OK origin/co-dev:$(primero origin/co-dev <sis-1>)
echo "### 2 JDBC: el que funciona vs generado"
python $P origin/co-dev:$(primero origin/co-dev <sis-ok-jdbc>) origin/co-dev:$(primero origin/co-dev <sis-gen-jdbc>)
echo "### 3 CIPHER: el que funciona vs generado"
python $P origin/co-dev:$(primero origin/co-dev <sis-ok-cipher>) origin/co-dev:$(primero origin/co-dev <sis-gen-cipher>)
