# Reemplazar antes de correrlo: <sis> (código de entrada del generador)
# Ejecutar desde la carpeta scripts/ (donde está gen_ingestas.py)

# 1) huella de la copia local (ignora CR, espacios finales y líneas vacías) + número de líneas
python -c "
import hashlib
t=open('gen_ingestas.py',encoding='utf-8-sig').read().replace('\r','')
n='\n'.join(l.rstrip() for l in t.split('\n') if l.strip())
print(hashlib.sha256(n.encode()).hexdigest()[:16], len(t.splitlines()))
"

# 2) corrida del generador mostrando solo las líneas de Gobierno / migración v6.10 / catálogo
python gen_ingestas.py <sis> 2>&1 | grep -E "Gobierno \(|migración v6.10|catálogo:"
