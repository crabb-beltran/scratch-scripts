# Reemplazar antes de correrlo: <carpeta de repos>, <repo-artifacts> (ruta del repo) y <sis> (carpeta del sistema en data_source).
A=<carpeta de repos>/<repo-artifacts>
git -C "$A" diff --stat
git -C "$A" diff -U0 -- co/data_source/<sis>/all_tables/ | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' | head -30
