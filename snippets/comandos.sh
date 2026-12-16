# Reemplazar antes de correrlo: <dbt-proyecto> (carpeta del proyecto dbt), <sis> / <SIS> (sistema, minúscula/mayúscula;
# la fuente se llama raw_<sis>), <VAR_DATASET_RAW> (variable dbt del dataset raw), <dominio1> y <dominio2> (std_<dominio>).
# Requiere $M = ruta del repo de modelos. EDITA IN-PLACE todos los std_*/__sources.yml: en la fuente raw_<sis> fija
# schema a var('<VAR_DATASET_RAW>') y reescribe description (sin .bak; git es el respaldo). Muestra los archivos tocados
# (con # de cambios), el diff +/- de dos dominios y el status. Los diffs pueden traer nombres reales: no pegarlos en el repo.
python - "$M" <<'PY'
import re,sys,glob
for f in glob.glob(sys.argv[1]+'/<dbt-proyecto>/models/std_*/__sources.yml'):
    t=open(f,encoding='utf-8',newline='').read(); L=t.splitlines(True); out=[]; dentro=False; ind=None; n=0
    for l in L:
        m=re.match(r"^(\s*)-\s+name:\s*['\"]?([\w-]+)",l)
        if m and (ind is None or len(m.group(1))<=ind):
            dentro=m.group(2)=='raw_<sis>'; ind=len(m.group(1)) if dentro else ind
        if dentro and re.search(r"schema:\s*\"\{\{ var\('",l) and "<VAR_DATASET_RAW>" not in l:
            l=re.sub(r"var\('[\w-]+'\)","var('<VAR_DATASET_RAW>')",l); n+=1
        if dentro and re.match(r"^\s*description:",l) and '<SIS>' not in l:
            l=re.sub(r"(description:\s*).*?(\r?\n)$",r"\1Dataset raw del sistema <SIS>.\2",l); n+=1
        out.append(l)
    if n: open(f,'w',encoding='utf-8',newline='').write(''.join(out)); print(f.split('models/')[-1],n)
PY
git -C "$M" diff -- <dbt-proyecto>/models/std_<dominio1>/__sources.yml <dbt-proyecto>/models/std_<dominio2>/__sources.yml | grep -E "^[+-]" | grep -v "^+++\|^---"
git -C "$M" status -s
