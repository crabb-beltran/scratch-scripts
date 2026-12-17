# Instrucciones para Claude en este repo (scratch-scripts)

Repo personal de scripts, consultas y bloques de comandos de un flujo de ingesta DL 2.0 (Medallion). Se sube aquí lo que el
usuario pega; los repos reales del cliente son privados y viven aparte.

## Qué va dónde
- Scripts Python/sh → `scripts/` (y documentados en la tabla de `README.md`). Tests → `scripts/tests/`.
- Queries → `queries/`. Bloques de comandos → `snippets/comandos.sh`.
- `snippets/comandos.sh`: cada bloque nuevo REEMPLAZA todo el archivo (queda solo el último). Solo si el usuario dice
  "agrega/anexa" se añade al final. Un bloque pegado sin instrucción se trata como bloque a subir (decirlo en la respuesta).

## Mandato de sanitización (actualizado 17-dic-2026)
Cambiar SOLO rutas y datos realmente sensibles; nada más.
- Sí sustituir por un placeholder (`<sis>`, `<repo-artifacts>`, `<dbt-proyecto>`, `<TICKET>`…): rutas del equipo
  (`/c/dataops/...`, carpetas de repos), nombres de repos, hostnames, credenciales, tickets, y el nombre del sistema/tabla del
  cliente cuando forma parte de una ruta o nombre de archivo.
- NO sustituir palabras sueltas que por sí solas no revelan nada ni afectan al comando: nombres de columnas, policy tags,
  nombres de campos, palabras en regex o mensajes. Dejarlas tal cual (el usuario puede copiar y correr el bloque sin editar).
- Poner un comentario de cabecera solo con lo que realmente haya que reemplazar.
- Nunca subir `cliente.yaml`, `GUIA-gen_ingestas.md`, `scripts/in/`, `scripts/out/` ni salidas con datos reales.

## Flujo de cada subida
Validar sintaxis (`bash -n` sobre una copia con placeholders sustituidos), probar con datos sintéticos si se puede, `git commit`
y `git push origin main` + `git push origin main:claude/affectionate-faraday-kjda7x`. Sin force push. Sin PRs salvo que se pidan.
Responder en español, corto, con resultados de la prueba y riesgos del comando (destructivo, sin respaldo, `commit -a`, etc.).
