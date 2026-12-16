# VERSIÓN CORREGIDA. Reemplazar antes de correrlo: <dbt-proyecto> (carpeta del proyecto dbt), <sis> / <SIS> (sistema en
# minúscula/mayúscula; la fuente se llama raw_<sis>), <VAR_DATASET_RAW> (variable dbt del dataset raw), <dominio1> y
# <dominio2> (std_<dominio>). Requiere $M = ruta del repo de modelos. EDITA IN-PLACE los std_*/__sources.yml (sin .bak; git
# es el respaldo): SOLO en la fuente raw_<sis> fija `schema` a var('<VAR_DATASET_RAW>') y reescribe SU `description`
# (también sus líneas de continuación). Ya NO toca `description`/`schema` de las tablas de adentro ni de otras fuentes.
# Idempotente (segunda corrida = 0 cambios). Muestra archivos tocados (# de cambios), diff +/- de dos dominios y status.
# Los diffs pueden traer nombres reales: no pegarlos en el repo.
python - "$M" <<'PY'
import re,sys,glob
for f in glob.glob(sys.argv[1]+'/<dbt-proyecto>/models/std_*/__sources.yml'):
    t=open(f,encoding='utf-8',newline='').read(); out=[]; src_ind=None; dentro=False; skip=None; n=0
    for l in t.splitlines(True):
        ind=len(l)-len(l.lstrip(' '))
        if skip is not None:                                   # continuación de un description reescrito
            if l.strip() and ind>skip: continue
            skip=None
        m=re.match(r"^(\s*)-\s+name:\s*['\"]?([\w-]+)",l)
        if m:
            if src_ind is None: src_ind=len(m.group(1))        # 1er '- name:' = nivel de las fuentes
            if len(m.group(1))==src_ind: dentro=m.group(2)=='raw_<sis>'
        elif dentro and src_ind is not None and ind==src_ind+2: # claves de la FUENTE (no de sus tablas)
            if re.match(r"\s*schema:\s*\"\{\{ var\('",l) and "<VAR_DATASET_RAW>" not in l:
                l=re.sub(r"var\('[\w-]+'\)","var('<VAR_DATASET_RAW>')",l); n+=1
            elif re.match(r"\s*description:",l) and '<SIS>' not in l:
                l=re.sub(r"(description:\s*).*?(\r?\n)?$",lambda x:x.group(1)+"Dataset raw del sistema <SIS>."+(x.group(2) or ''),l); n+=1; skip=ind
        out.append(l)
    if n: open(f,'w',encoding='utf-8',newline='').write(''.join(out)); print(f.split('models/')[-1],n)
PY
git -C "$M" diff -- <dbt-proyecto>/models/std_<dominio1>/__sources.yml <dbt-proyecto>/models/std_<dominio2>/__sources.yml | grep -E "^[+-]" | grep -v "^+++\|^---"
git -C "$M" status -s
