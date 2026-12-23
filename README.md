# scratch-scripts

Utilidades sueltas de soporte para el día a día.

| Script | Uso |
|---|---|
| `scripts/gen_ingestas.py` | Generador DL 2.0 (v6.12.3): por sistema origen genera YAML/JSON de ingesta, modelos std dbt, `variables.yaml` y vars de `dbt_project.yml` en `out/`. Solo lee los repos. Requiere `scripts/in/cliente.yaml` local (plantilla: `scripts/cliente.ejemplo.yaml`). |
| `scripts/tests/test_v69.py` | Prueba de la v6.9: la regex de landing de ingestas cipher se dispara solo con el `_SUCCESS` de la carpeta de la tabla (no por `.avro`, no captura tablas con sufijo), JDBC sigue en `.csv` y la regex no usa llaves de cuantificador (el deployer aplica `str.format`). Correr: `python -I scripts/tests/test_v69.py` (importa `gen_ingestas`). |
| `scripts/tests/test_v6122.py` · `test_v612.py` · `test_v611.py` · `test_v68.py` | Pruebas con datos ficticios de v6.12.3 (opción `--solo-prd`, decisión del DE sobre sugerencia ambigua, filtro de la consulta DL 1.0, `dev_merge/` y retiro de modelos del dominio anterior), v6.11.1 (filtro/expresiones desde la consulta DL 2.0 vigente, dominio nuevo en `dbt_project.yml`, aviso de lista maestra) y v6.8 (secretos cipher, grupo por sistema en `variables.yaml`). Sin dependencias del cliente. |
| `scripts/flujo_ingesta.sh` | Flujo completo de una ingesta DL 2.0 en 8 pasos con confirmación en cada uno (ramas desde `co-prd`, generador, completar/regenerar, copiar, checks, commit/push, rama auxiliar `-dev` con merge y retiro de lo viejo, checks `co-dev`). Nunca hace force push ni imprime valores de `variables.yaml`. Requiere `SCRIPTS`, `REPOS`, `DIR_ARTIFACTS`, `DIR_MODELS`, `DBT_PROYECTO` en el entorno. Uso: `bash flujo_ingesta.sh <sis> <ticket> <sufijo-rama> [paso] [nombre_dl2]`. |
| `scripts/verificar_reorden.py` | Verifica que reordenar un YAML no quitó/cambió valores vs `git show <ref>:<ruta>`. Detecta llaves duplicadas. No imprime valores. Exit: 0 OK, 1 REVISAR, 2 no existe en ref. Requiere `pyyaml`. |
| `scripts/agregar_faltantes.py` | Reinserta en `<file>` las llaves (líneas crudas) que existen en `<ref>` y faltan en el working copy, dentro del bloque `co-*` correcto, sin tocar líneas existentes. Valida antes de escribir (duplicadas, orden, EOL). `--dry-run`. Exit: 0 OK, 1 bloques solo en origen, 2 abortado. |
| `scripts/agregar_faltantes_yaml.py` | Variante genérica de `agregar_faltantes.py` para `dbt_project.yml` (`vars`, `models:`): reinserta bloques completos (hijos + comentarios encima) que están en `<ref>` y faltan (p. ej. tras merge `--theirs`), después de su hermana anterior. Omite llaves movidas a propósito dentro de la misma sección raíz. Conserva CRLF/LF. `--dry-run`. Exit: 0 OK, 2 abortado. |
| `scripts/comparar_vars_dbt.py` | Compara `vars` de `dbt_project.yml` vs `<ref>` por **valor efectivo** por ambiente (`vars.ambientes.<env>[K]` → `vars[K]` → FALTA). Valida mover claves entre `vars` comunes y `ambientes`. Exit: 0 OK, 1 REVISAR (CAMBIA/QUITADA), 2 error. |
| `scripts/llevar_vars_dbt.py` | Lleva a `dbt_project.yml` solo las vars indicadas, con ubicación (comunes / `ambientes.dev|prd`) y valores de otra versión (p. ej. `co-dev`). Escribe a un archivo de salida, no toca el objetivo. Valida que el resto de vars no cambie. Respeta CRLF/LF. Exit: 0 OK, 1 REVISAR. |
| `scripts/comparar_ingestas.py` | Compara la **estructura** de dos YAML de ingesta (uno que funciona vs uno generado), de una rama (`<ref>:<ruta>`) o del archivo de trabajo (`WT:<ruta>`): rutas solo en uno, valores distintos y estilo de texto (EOL, comillas, listas sin indentar). No imprime valores literales, solo su longitud, salvo referencias `{LLAVE}` y campos de formato. |
| `scripts/verificar_gen.py` | Compara `gen_ingestas.py` contra la huella v6.12.3 (de esta copia sanitizada) por bloque (def/class): lista bloques distintos, faltantes o sobrantes. Uso: `python verificar_gen.py [ruta]`. |
| `scripts/comparar_out_repo.py` | Compara `out/<sis>/out` con los repos (working tree): archivos nuevos/iguales/distintos, policy tags, descripciones, otras líneas y archivos que solo están en el repo. Solo lee; requiere PyYAML. Desde `scripts`: `py comparar_out_repo.py <artifacts> <data-models> <sis>`. |
| `scripts/comparar_out_repo_v2.py` | Igual que `comparar_out_repo.py`, pero JSON y `schema.yml` se comparan columna por columna (tag, descripción, atributos y orden) y lista los tags que bajan de nivel. Solo lee. Desde `scripts`: `py comparar_out_repo_v2.py <artifacts> <data-models> <sis>`. |
| `scripts/revisar_tags.py` | Revisa policy tags de `out/<sis>/out` contra los repos: SQL con cambios, raw vs std, columnas agregadas o quitadas, tags sin valor en `variables.yaml`/`dbt_project.yml` y tags que bajan de nivel. Solo lee. Desde `scripts`: `py revisar_tags.py <artifacts> <data-models> <sis>`. |
| `scripts/verificar_merge_vars.py` | Valida las variables compartidas tras resolver un conflicto de merge (`dbt_project.yml` en data-models, `co/variables.yaml` en artifacts) contra una rama base (`--base`, por defecto `origin/co-prd`). Solo imprime NOMBRES de llaves, nunca valores: duplicadas dentro de un bloque, borradas respecto a la base, valor distinto, usadas sin definir, agregadas sin uso y paridad entre ambientes. Sale con código 1 si hay duplicadas, borradas o usadas sin definir. Opcional `--renombres <mapa.txt>` (`VIEJA=NUEVA` por línea): las borradas con la nueva definida y mismo valor cuentan como renombre esperado. `var('X', default)` no exige definición. Uso: `python verificar_merge_vars.py models\|artifacts <ruta repo> [--base origin/co-prd] [--renombres mapa.txt]`. |
| `scripts/gen_v66p.py` · `tests/test_v610.py` · `tests/test_v67p.py` | `gen_v66p.py` es la línea base v6.6 (sanitizada) que usan `test_v67p` (regresión contra v6.6) y `test_v610` (Gobierno, migración de estados). Se ejecutan desde `scripts/tests/`. |
| `docs/resolucion-conflicto-co-prd.txt` | Texto (nota de PR) de la resolución del conflicto con `co-prd`: qué se incluyó, qué no y cambios solicitados. Subido tal cual. |
| `docs/nota-pap-entidades.txt` | Texto (mensaje a una compañera) con los pasos para que el PR de models del PaP de Entidades pase los checks: rama nueva, check structure, dbt parse, validación antes de cada push y confirmaciones pendientes. Ticket, rama y nombre sustituidos por placeholders; el resto tal cual. |
| `docs/operacion.md` | Operación de DL 2.0: repos, ejecución de una ingesta, validación, diagnóstico y credenciales, con 5 diagramas mermaid. Nombres de repos y ramas de Terraform sustituidos por placeholders; los enlaces a `gitflow.md` no resuelven aquí. |
| `docs/descripcion-pr-docs.txt` | Descripción del PR de documentación hacia `co-prd` (contexto, cambios, validación y reversa). Va con el bloque de `snippets/comandos.sh`. |

```bash
# desde la raíz del repo a verificar
python ../../scratch/scripts/verificar_reorden.py co/variables.yaml        # vs HEAD
python ../../scratch/scripts/verificar_reorden.py dbt_project.yml origin/main
python ../../scratch/scripts/agregar_faltantes.py co/variables.yaml origin/main --dry-run
python ../../scratch/scripts/agregar_faltantes_yaml.py dbt_project.yml origin/main --dry-run
python ../../scratch/scripts/comparar_vars_dbt.py dbt_project.yml origin/main
git show origin/co-dev:dbt_project.yml > /tmp/ref.yml && python ../../scratch/scripts/llevar_vars_dbt.py dbt_project.yml /tmp/ref.yml /tmp/out.yml LLAVE1 LLAVE2
```

> `scripts/in/` y `scripts/out/` están en `.gitignore`: contienen valores del cliente, catálogos y salidas sensibles. Nunca se versionan.

## Docs

- `docs/estrategias-carga.html`: explicador interactivo de `snapshot` / `incremental` / `cdc_hash` (simulador, comparativa, árbol de decisión, `_hist` vs `_current`, operación). Abrir local en el navegador.

## Snippets

- `snippets/comandos.sh`: último bloque de comandos de apoyo (se reemplaza completo en cada actualización; el historial queda en git).

## Queries

- `queries/oracle_estadisticas_tablas.sql`: estadísticas de tablas de dos esquemas Oracle (`all_tables`): filas, bloques, tamaño aproximado y días sin analizar. Reemplazar los marcadores `{SISTEMA_*_OWNER_DB}` por los esquemas reales.
- `queries/bigquery_columnas_control.sql`: verifica en `INFORMATION_SCHEMA.COLUMNS` que las columnas de control (`information_date`, `extraction_date`, `execution_dttm`, `source`) existen en un conjunto de tablas std, con su posición y tipo.
- `queries/bigquery_columnas_fecha_string_y_particiones.sql`: en una tabla `_hist`, lista las columnas STRING con nombre de fecha/hora (candidatas a conversión de tipo) y cuenta filas, particiones por `information_date` y el rango cubierto.
- `queries/bigquery_resumen_particiones_hist.sql`: resumen por tabla `_hist` desde `INFORMATION_SCHEMA.PARTITIONS` (particiones, fechas primera/última, filas mín/máx/promedio y MB lógicos), ordenado por tamaño. Supone particionado diario.
- `queries/verificar_policy_tags_raw_std.sql`: compara el policy tag de las mismas columnas en la tabla raw y en la std (`INFORMATION_SCHEMA.COLUMNS`). Solo lectura; reemplazar `<sis>`.
