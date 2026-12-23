"""Compara out/<sis>/out con los repos: policy tags, descripciones y otras lineas. Solo lee.\nUso (desde scripts): py comparar_out_repo.py <artifacts> <data-models> <sis>"""
import os, re, sys, glob, difflib, collections, yaml
A,M,S=sys.argv[1:4]; C=collections.Counter
def leer(p): return open(p,'rb').read().decode('utf-8-sig').replace('\r\n','\n').splitlines()
pares=[]
for f in glob.glob(f'out/{S}/out/**/*.*',recursive=True):
    f=f.replace('\\','/')
    if 'dev_merge' in f or not os.path.isfile(f): continue
    if f'/co/data_source/{S}/' in f: pares.append((f,A,f[f.index('/co/data_source/')+1:]))
    elif m:=re.search(r'/([^/]+/models/.*)$',f): pares.append((f,M,m[1]))
est,cat,otras,tags,desc=C(),C(),C(),C(),0
def cols(p):
    d=yaml.safe_load(open(p,encoding='utf-8-sig')) or {}
    return {(m['name'],c['name']):(re.findall(r'PT_\w+',str(c.get('policy_tags'))),c.get('description')) for m in d.get('models',[]) for c in m.get('columns',[])}
for f,R,rel in pares:
    r=os.path.join(R,rel)
    if not os.path.exists(r): est['nuevo']+=1; print('NUEVO',rel); continue
    dif=[l for l in difflib.unified_diff(leer(r),leer(f),n=0,lineterm='') if l[0] in '+-' and l[:3] not in('+++','---') and 'dl2-gen' not in l and l[1:].strip()]
    est['cambia' if dif else 'igual']+=1
    for l in dif:
        k='policy' if 'PT_' in l else 'descripcion' if re.search('descrip',l,re.I) else 'OTRO'
        cat[os.path.splitext(f)[1],k]+=1
        if k=='OTRO': otras[os.path.splitext(f)[1]+' '+l[0]+' '+l[1:].strip()[:110]]+=1
    if f.endswith('schema.yml'):
        o,n=cols(r),cols(f)
        for c in set(o)|set(n):
            if c not in o or c not in n: tags['columna '+('nueva ' if c in n else 'quitada ')+'.'.join(c)]+=1; continue
            if o[c][0]!=n[c][0]: tags[' '.join(o[c][0])+' -> '+' '.join(n[c][0])]+=1
            desc+=o[c][1]!=n[c][1]
gen={p[2] for p in pares}
for R,d in((A,f'co/data_source/{S}'),(M,'*/models')):
    for p in glob.glob(R+'/'+d+'/**/*.*',recursive=True):
        q=os.path.relpath(p,R).replace('\\','/')
        if f'/{S}' in q and q not in gen: print('SOLO EN REPO',q)
print('archivos:',dict(est)); print('lineas:',{' '.join(k):v for k,v in cat.items()})
print('descripciones distintas:',desc); print('policy tags:')
for k,v in tags.most_common(): print('  ',v,k)
print('otras lineas (max 40):')
for k,v in otras.most_common(40): print('  ',v,k)
