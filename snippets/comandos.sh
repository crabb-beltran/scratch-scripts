# 1. Lectura sin prompt: si pide usuario/clave, falla en vez de quedarse esperando
GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git ls-remote origin -q && echo "READ OK"

# 2. Escritura sin enviar nada (valida permisos de push en el repo)
GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git push --dry-run origin HEAD && echo "WRITE OK"

# 3. Ver qué credencial entrega el helper (sin password en pantalla)
printf "protocol=https\nhost=github.com\n\n" | git credential fill | grep -v '^password'

# 4. Confirmar que quedó guardada en Windows Credential Manager
cmdkey //list | grep -i github
