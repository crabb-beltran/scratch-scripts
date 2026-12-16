# Reemplazar antes de correrlo: <sis>, <patron_origen> (texto del nombre de las tablas cuyas columnas ya tienen tag aprobado por
# Gobierno: la fuente de tags) y <patron_tabla> (tablas a revisar). Ejecutar desde scripts/. REGENERA out/<sis>/ y luego crea
# out/<sis>/in/revision_<patron_tabla>.csv (UTF-8 con BOM, `;`) con las columnas pendientes (incluir != no) y el tag final
# propuesto = tag de Gobierno de la misma columna en las tablas origen, si no el sugerido (salvo PT_IU_OTHERS), si no el actual.
# Es solo una ayuda de revisión: NO modifica <sis>_columnas.csv. Si no hay pendientes, falla con IndexError (out[0]).
# El CSV y la salida traen nombres/columnas reales: no subirlos al repo.
python gen_ingestas.py <sis> 2>&1 | grep -E "Gobierno \(|resultado:"
python - <<'PY'
import csv
p='out/<sis>/in/<sis>_columnas.csv'
r=list(csv.DictReader(open(p,encoding='utf-8-sig'),delimiter=';'))
gob={x['columna']:x['policy_tag'] for x in r if '<patron_origen>' in x['tabla'] and x['estado_gobierno']=='aprobado' and x.get('responsable')=='Gobierno'}
pend=[x for x in r if '<patron_tabla>' in x['tabla'] and x.get('incluir')!='no' and x['estado_gobierno']=='pendiente']
out=[]
for x in pend:
    g=gob.get(x['columna'],'')
    s=x.get('tag_sugerido','')
    final=g or (s if s and s!='PT_IU_OTHERS' else x['policy_tag'])
    out.append({'tabla':x['tabla'],'columna':x['columna'],'descripcion':x['descripcion'],'policy_tag':x['policy_tag'],
                'tag_sugerido':s,'tag_gobierno_origen':g,'tag_final':final,'motivo':x['motivo'][:150]})
w=csv.DictWriter(open('out/<sis>/in/revision_<patron_tabla>.csv','w',encoding='utf-8-sig',newline=''),fieldnames=list(out[0]),delimiter=';')
w.writeheader(); w.writerows(out)
from collections import Counter
print('con tag de Gobierno (origen):',sum(1 for o in out if o['tag_gobierno_origen']))
print('tag_final:',dict(Counter(o['tag_final'] for o in out)))
PY
