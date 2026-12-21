# Reemplazar antes de correrlo: <namespace> (namespace de Kubernetes). Requiere kubectl con acceso al cluster, base64 y python (solo stdlib).
# Solo lectura: lee el secret gcr-json-key, decodifica el .dockerconfigjson e imprime por registro el host, el client_email de la service account y los primeros 8 caracteres del private_key_id. No imprime la llave privada ni la contraseña. La salida identifica al cliente: déjala en la terminal.
kubectl -n <namespace> get secret gcr-json-key -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d | python -c "
import json, sys, base64
for reg, a in json.load(sys.stdin)['auths'].items():
    pwd = a.get('password') or base64.b64decode(a['auth']).decode().split(':', 1)[1]
    k = json.loads(pwd)
    print(reg.split('/')[0], '·', k.get('client_email'), '· key id', (k.get('private_key_id') or '')[:8] + '…')
"
