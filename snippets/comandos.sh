# Reemplazar antes de correrlo: <rama-dev> (rama local hacia co-dev que se va a publicar, fix/DL2-<CLAVE>-<TICKET>-<sufijo>). Antes definir A y M con las rutas de los repos.
# Debe ser la rama ACTUAL en ambos repos: los checks corren sobre lo que este en checkout y el push envia <rama-dev>. Corre los checks contra co-dev, hace PUSH solo si pasan, resume y borra los logs.
N=<rama-dev>
cd "$M" && py -3.15 ci/checks/run_checks.py --base origin/co-dev --base-ref co-dev --checks keys,parity,dup,render,syntax,files,secrets,labels,structure > ../chk_m.txt && git push -u origin $N
grep -E '^\[FALLA|^Resultado' ../chk_m.txt
cd "$A" && py -3.15 ci/checks/run_checks.py --base origin/co-dev --base-ref co-dev > ../chk_a.txt && git push -u origin $N
grep -E '^\[FALLA|^Resultado' ../chk_a.txt
rm ../chk_m.txt ../chk_a.txt
