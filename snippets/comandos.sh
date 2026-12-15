# Reemplazar antes de correrlo: <sis>, <tabla> (llave exacta de columnas.csv: <sis>_<tabla>), <col> y <tag> (policy tag que se mantiene).
# Ejecutar desde scripts/. Pasa a `dev` una columna en `pendiente` con ese tag; hacer cp .bak antes.
python - <<'PYEOF'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
with open(p,encoding='utf-8-sig',newline='') as f: r=list(csv.DictReader(f,delimiter=';')); h=list(r[0].keys())
n=0
for x in r:
    if x['tabla']=='<tabla>' and x['columna']=='<col>' and x['estado_gobierno']=='pendiente':
        x['estado_gobierno']='dev'; x['policy_tag']='<tag>'; n+=1
with open(p,'w',encoding='utf-8',newline='') as f:
    w=csv.DictWriter(f,fieldnames=h,delimiter=';',lineterminator='\n'); w.writeheader(); w.writerows(r)
print('a dev',n)
PYEOF
python gen_ingestas.py <sis> 2>&1 | grep -E "resultado:"
# avisos de dominio / subdominio / carpeta std_ / modelo existente en otra carpeta
grep -oE "dominio[^<|]*|subdominio[^<|]*|std_[a-z_]+ \(oficial\)[^<|]*|AVISO modelo existente en otra carpeta[^<|]*" out/<sis>/out/ESTADO.md | sort -u
