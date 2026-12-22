# Operación de DL 2.0 Colombia

Cómo se ejecuta una ingesta de punta a punta, qué repositorio controla cada pieza, cómo validar un despliegue y cómo diagnosticar fallas. **Este documento es idéntico en artifacts y data-models.** No contiene valores de infraestructura: los nombres concretos de proyectos, buckets y secretos viven en la configuración de cada repositorio.

## Contenido

1. [Mapa de repositorios](#1-mapa-de-repositorios)
2. [Ejecución de una ingesta](#2-ejecución-de-una-ingesta)
3. [Componentes en ejecución (pods)](#3-componentes-en-ejecución-pods)
4. [Ambientes](#4-ambientes)
5. [Validación de un despliegue](#5-validación-de-un-despliegue)
6. [Diagnóstico de fallas](#6-diagnóstico-de-fallas)
7. [Credenciales y rotación](#7-credenciales-y-rotación)
8. [Prueba de conexión por sistema](#8-prueba-de-conexión-por-sistema)
9. [Checklist de sistema nuevo](#9-checklist-de-sistema-nuevo)
10. [Deuda conocida de plataforma](#10-deuda-conocida-de-plataforma)

## 1. Mapa de repositorios

```mermaid
%%{init: {'theme':'base','flowchart':{'curve':'linear','nodeSpacing':45,'rankSpacing':55,'padding':12},'themeVariables':{'primaryColor':'#FFFFFF','primaryTextColor':'#1F2933','primaryBorderColor':'#5F6B7A','lineColor':'#5F6B7A','textColor':'#1F2933','secondaryColor':'#F5F7FA','tertiaryColor':'#F5F7FA','clusterBkg':'#F5F7FA','clusterBorder':'#B0BAC5','edgeLabelBackground':'#FFFFFF','titleColor':'#1F2933'}}}%%
flowchart LR
  subgraph EQ["&nbsp;👥 Equipo de datos&nbsp;"]
    direction TB
    A["&nbsp;📦 artifacts&nbsp;<br/>&nbsp;YAML · JSON · SQL · variables&nbsp;"]:::equipo
    M["&nbsp;📦 data-models&nbsp;<br/>&nbsp;dbt · imagen dbt-runner&nbsp;"]:::equipo
  end
  subgraph PL["&nbsp;☁️ Plataforma&nbsp;"]
    direction TB
    T["&nbsp;🏗️ Terraform GaiaOps&nbsp;<br/>&nbsp;buckets y datasets&nbsp;"]:::plataforma
    R["&nbsp;🔄 rotador&nbsp;<br/>&nbsp;llaves de cuentas de servicio&nbsp;"]:::plataforma
  end
  A -->|"&nbsp;🚀 deployer publica&nbsp;"| B[("&nbsp;🪣 Buckets · 📊 datasets&nbsp;")]:::bronce
  T -->|"&nbsp;crea recursos&nbsp;"| B
  R -->|"&nbsp;nueva llave&nbsp;"| S[("&nbsp;🔐 Secretos&nbsp;")]:::plataforma
  B --> G["&nbsp;⚙️ Generador de DAGs&nbsp;<br/>&nbsp;y extractor&nbsp;"]:::plataforma
  S --> G
  G -->|"&nbsp;DAGs&nbsp;"| C["&nbsp;⚙️ Composer&nbsp;"]:::plataforma
  M -->|"&nbsp;imagen&nbsp;"| C
  classDef bronce fill:#FBE9D7,stroke:#A0522D,stroke-width:1.5px,color:#4E2A12
  classDef equipo fill:#E3F2EA,stroke:#00703C,stroke-width:1.5px,color:#0B3D2A
  classDef plataforma fill:#E8F0FE,stroke:#1A73E8,stroke-width:1.5px,color:#0B3D91
```

| Repositorio | Qué contiene | Archivo que se modifica | Ramas | Quién lo cambia |
|---|---|---|---|---|
| `<repo-artifacts>` | Ingestas (YAML + JSON), consultas, variables por ambiente | `co/data_source/<sistema>/<tabla>/*`, `co/variables.yaml` | `co-dev`, `co-prd` ([gitflow](gitflow.md)) | Equipo de datos |
| `<repo-models>` | Modelos dbt `std_*` / `prd_*`, imagen `dbt-runner` | `<dbt-proyecto>/models/**`, `dbt_project.yml` | `co-dev`, `co-prd` | Equipo de datos |
| `<repo-terraform>` | Infraestructura por sistema (buckets de landing y raw, datasets) con Terraform vía GaiaOps | `config.yaml` | `<rama-tf-qa>` (dev/QA) · `<rama-tf-prd>` (prd) | Equipo de datos con revisión de Plataforma |
| `<repo-rotador>` | Registro de cuentas de servicio cuya llave se rota | `service_account_<cross>.yaml` (el de Colombia; los demás archivos son de otras unidades y no se tocan) | `main` → rotación automática · `force-rotation` → rotación manual inmediata | Plataforma / Seguridad |

> En `config.yaml` de Terraform, una entrada con `skip: True` **no crea** los recursos del sistema en ese ambiente. Una ingesta cuyo bucket o dataset no existe falla sin un error claro.

## 2. Ejecución de una ingesta

```mermaid
%%{init: {'theme':'base','sequence':{'mirrorActors':false,'messageAlign':'center','actorMargin':20,'width':145,'wrap':true},'themeVariables':{'primaryColor':'#FFFFFF','primaryTextColor':'#1F2933','primaryBorderColor':'#5F6B7A','lineColor':'#5F6B7A','textColor':'#1F2933','secondaryColor':'#F5F7FA','tertiaryColor':'#F5F7FA','clusterBkg':'#F5F7FA','clusterBorder':'#B0BAC5','edgeLabelBackground':'#FFFFFF','titleColor':'#1F2933','actorBkg':'#E8F0FE','actorBorder':'#1A73E8','actorTextColor':'#0B3D91','actorLineColor':'#B0BAC5','signalColor':'#5F6B7A','signalTextColor':'#1F2933','labelBoxBkgColor':'#FFF8E1','labelBoxBorderColor':'#F9AB00','labelTextColor':'#5C3B00','loopTextColor':'#1F2933','noteBkgColor':'#FFF8E1','noteBorderColor':'#F9AB00','noteTextColor':'#5C3B00','activationBkgColor':'#E3F2EA','activationBorderColor':'#00703C','sequenceNumberColor':'#FFFFFF'}}}%%
sequenceDiagram
  autonumber
  participant EX as ⚙️ DAG<br/>-extraction
  participant PS as 📨 Pub/Sub
  participant XT as ☸️ Pod<br/>extractor
  participant L as 🪣 Landing
  participant PL as ☁️ Plataforma
  participant LT as ⚙️ DAG<br/>-lnd-to-transformed
  participant BQ as 📊 BigQuery
  participant DBT as ☸️ Pod<br/>dbt-runner
  rect rgb(245, 247, 250)

  EX->>PS: mensaje de inicio
  Note over EX,PS: El DAG termina aquí, su verde NO prueba la extracción
  PS->>XT: el extractor toma el mensaje
  XT->>L: escribe el archivo
  XT->>PS: aviso de fin
  PS->>PL: el aviso llega a Plataforma
  PL->>LT: dispara si cumple la regex
  LT->>BQ: carga la tabla raw
  LT->>DBT: un pod por dbt_model
  DBT->>BQ: dbt run y test (std)
  end
```

| Paso | Dónde se define | Qué puede fallar | Cómo se ve |
|---|---|---|---|
| Programación | `gcp.composer.extraction.scheduling` (cron **UTC**) | Cron inválido → DAG sin programación | DAG con schedule `None` |
| Mensaje | YAML de ingesta + `co/variables.yaml` | Llave sin valor en el ambiente | Check `keys` / `render` en rojo |
| Extracción | Pod extractor (Plataforma) | Conexión, credencial, imagen | DAG verde **sin archivo en landing** |
| Disparo | `gcp.gcs.ln.regex` | Regex que captura archivos de otra tabla | Corre el `-lnd-to-transformed` equivocado |
| Carga raw | JSON de esquema | Columnas distintas | Falla `raw_to_bq_<job>` |
| Transformación | Modelo dbt (`trf_steps[].dbt_model`) | Modelo inexistente, tipos, preemption | Falla `raw_to_transformed_<modelo>` |

**El nombre del modelo es el contrato entre los dos repositorios:** `trf_steps[].dbt_model` en artifacts debe ser igual al nombre del `.sql` en data-models.

## 3. Componentes en ejecución (pods)

| Pod | Lo crea | Imagen | Cuenta de servicio (Kubernetes) | Credencial para descargar la imagen |
|---|---|---|---|---|
| Extractor (`<sistema>-<tabla>-<hash>`) | Job lanzado por el *job deployer* de Plataforma al recibir el mensaje | Extractor estándar de GaiaOps desde el registro corporativo | La del namespace del extractor | `imagePullSecrets` de esa cuenta (secreto `dockerconfigjson`) |
| dbt (`raw_to_transformed_<modelo>`) | `GKEStartPodOperator` del DAG `-lnd-to-transformed` | `dbt-runner` de data-models | La de GKE configurada en `gcp.gke.*` | Identidad de GKE |

Comportamientos a tener en cuenta:

- **El extractor usa `imagePullPolicy: Always`**: cada pod consulta el registro aunque el nodo tenga la imagen. Si la credencial de descarga falla, **fallan todas las extracciones nuevas** de todos los sistemas.
- La credencial de descarga se busca por el **nombre del host del registro**: el secreto debe tener una entrada para el mismo host desde el que se descarga la imagen.
- El pod dbt tiene **0 reintentos** y recursos *Burstable*: puede ser desalojado por *preemption* (ver §6).
- Los pods dbt no se borran al terminar; los pods de extractor fallidos quedan en `ImagePullBackOff` o `Error` hasta que Plataforma los limpia.
- La consola de pods (Lens u otra) es de **solo lectura** para el equipo de datos: no editar ServiceAccounts ni secretos.

## 4. Ambientes

| Ambiente | Rama de artifacts / data-models | Rama de Terraform | Datos de origen | Prefijo de nombres |
|---|---|---|---|---|
| dev | `co-dev` | `<rama-tf-qa>` | Bases de QA (pueden estar desactualizadas) | `co_` (Composer compartido entre países) |
| prd | `co-prd` | `<rama-tf-prd>` | Bases productivas | sin prefijo |
| pre-prd (Entidades) | `co-pre-prd` | — | Infraestructura productiva, temas no oficializados | — |

> **Datos de dev desactualizados:** varias bases de QA no tienen periodos recientes. Una ingesta con filtro por periodo (p. ej. «mes actual o anterior») carga **0 filas en dev aunque todo funcione**. Ver §5.

## 5. Validación de un despliegue

```mermaid
%%{init: {'theme':'base','flowchart':{'curve':'linear','nodeSpacing':45,'rankSpacing':55,'padding':12},'themeVariables':{'primaryColor':'#FFFFFF','primaryTextColor':'#1F2933','primaryBorderColor':'#5F6B7A','lineColor':'#5F6B7A','textColor':'#1F2933','secondaryColor':'#F5F7FA','tertiaryColor':'#F5F7FA','clusterBkg':'#F5F7FA','clusterBorder':'#B0BAC5','edgeLabelBackground':'#FFFFFF','titleColor':'#1F2933'}}}%%
flowchart LR
  A["&nbsp;🧪 PR checks&nbsp;<br/>&nbsp;calidad en verde&nbsp;"]:::paso --> B["&nbsp;🔀 Merge&nbsp;"]:::paso
  B --> C["&nbsp;🚀 Deploy Pipeline /&nbsp;<br/>&nbsp;build de imagen&nbsp;"]:::plataforma
  C --> D["&nbsp;⚙️ DAG -extraction&nbsp;<br/>&nbsp;en verde&nbsp;"]:::plataforma
  D --> E{"&nbsp;❓ ¿Archivo propio&nbsp;<br/>&nbsp;en landing?&nbsp;"}:::decision
  E -->|"&nbsp;No&nbsp;"| X["&nbsp;🔍 Diagnóstico §6&nbsp;<br/>&nbsp;extracción&nbsp;"]:::error
  E -->|"&nbsp;Sí&nbsp;"| F["&nbsp;⚙️ -lnd-to-transformed&nbsp;<br/>&nbsp;de la tabla correcta&nbsp;"]:::plataforma
  F --> G[("&nbsp;📊 Tabla raw&nbsp;")]:::bronce
  G --> H[("&nbsp;📊 Tabla std&nbsp;<br/>&nbsp;partición del día&nbsp;")]:::plata
  H --> I["&nbsp;✅ Policy tags&nbsp;<br/>&nbsp;en el esquema&nbsp;"]:::equipo
  classDef bronce fill:#FBE9D7,stroke:#A0522D,stroke-width:1.5px,color:#4E2A12
  classDef decision fill:#FFF8E1,stroke:#F9AB00,stroke-width:1.5px,color:#5C3B00
  classDef equipo fill:#E3F2EA,stroke:#00703C,stroke-width:1.5px,color:#0B3D2A
  classDef error fill:#FDECEA,stroke:#C5221F,stroke-width:1.5px,color:#5F1412
  classDef paso fill:#FFFFFF,stroke:#5F6B7A,stroke-width:1px,color:#1F2933
  classDef plata fill:#EEF1F4,stroke:#6B7785,stroke-width:1.5px,color:#2B333B
  classDef plataforma fill:#E8F0FE,stroke:#1A73E8,stroke-width:1.5px,color:#0B3D91
```

| # | Qué revisar | Dónde | Resultado esperado |
|---|---|---|---|
| 1 | Checks del PR | GitHub, check `calidad (<rama>)` | Sin fallas (los avisos no bloquean) |
| 2 | Despliegue | Actions: *Deploy Pipeline* (artifacts) / *Build and push* (data-models) | Todos los jobs en verde |
| 3 | DAG de extracción | Airflow, `<job>-extraction` | `success` (solo prueba que se publicó el mensaje) |
| 4 | Archivo en landing | Bucket de landing del sistema, carpeta `<fecha>_<job_id>_<fecha>/` | Un archivo de la tabla (CSV) o carpeta con `_SUCCESS` (cifrado) |
| 5 | Disparo correcto | Airflow, `<job>-lnd-to-transformed` | Corre **solo** el de la tabla, una vez por extracción |
| 6 | Raw | BigQuery, `raw_<sistema>.<tabla>` | La tabla existe; conteo coherente con la fuente |
| 7 | Std | BigQuery: `select count(*) from <dataset>.<modelo> where information_date = '<fecha>'` | Igual al conteo de raw para esa fecha |
| 8 | dbt | Log del pod `raw_to_transformed_<modelo>` | `dbt run` y `dbt test` sin `ERROR` |
| 9 | Policy tags | BigQuery, pestaña *Schema* de la tabla std | Cada columna con su tag |

**Cómo leer «0 filas»:** no es un error por sí solo. Para validar con datos viejos de dev:

1. Consultar en la fuente de dev solo agregados: `SELECT MAX(<periodo>), COUNT(*) FROM <tabla>`.
2. Ejecutar la consulta del YAML desplegado con el periodo fijo encontrado (`SELECT COUNT(*) FROM (…)`).
3. Si devuelve filas, la consulta, las expresiones y la conexión funcionan; la validación con datos reales queda para prd.

Comparte solo conteos y fechas como evidencia: nunca filas con datos de clientes.

## 6. Diagnóstico de fallas

```mermaid
%%{init: {'theme':'base','flowchart':{'curve':'linear','nodeSpacing':45,'rankSpacing':55,'padding':12},'themeVariables':{'primaryColor':'#FFFFFF','primaryTextColor':'#1F2933','primaryBorderColor':'#5F6B7A','lineColor':'#5F6B7A','textColor':'#1F2933','secondaryColor':'#F5F7FA','tertiaryColor':'#F5F7FA','clusterBkg':'#F5F7FA','clusterBorder':'#B0BAC5','edgeLabelBackground':'#FFFFFF','titleColor':'#1F2933'}}}%%
flowchart TD
  S["&nbsp;🔍 ¿Qué falló?&nbsp;"]:::paso --> A{"&nbsp;⚙️ DAG -extraction&nbsp;"}:::decision
  A -->|"&nbsp;rojo&nbsp;"| A1["&nbsp;Revisar llaves del YAML&nbsp;<br/>&nbsp;y variables del ambiente&nbsp;"]:::paso
  A -->|"&nbsp;verde, sin archivo&nbsp;"| B{"&nbsp;☸️ Pod extractor&nbsp;"}:::decision
  B -->|"&nbsp;ImagePullBackOff /&nbsp;<br/>&nbsp;ErrImagePull&nbsp;"| B1["&nbsp;🔐 Credencial de descarga&nbsp;<br/>&nbsp;de imagen §7&nbsp;"]:::error
  B -->|"&nbsp;Error&nbsp;"| B2["&nbsp;Log del pod:&nbsp;<br/>&nbsp;código ORA / JDBC&nbsp;"]:::error
  B -->|"&nbsp;Pending&nbsp;"| B3["&nbsp;Capacidad del clúster:&nbsp;<br/>&nbsp;escalar a Plataforma&nbsp;"]:::plataforma
  B -->|"&nbsp;no existe&nbsp;"| B4["&nbsp;📨 Mensaje no consumido:&nbsp;<br/>&nbsp;colas / tópico&nbsp;"]:::plataforma
  S --> C{"&nbsp;⚙️ -lnd-to-transformed&nbsp;"}:::decision
  C -->|"&nbsp;corre el de otra tabla&nbsp;"| C1["&nbsp;Regex no anclada&nbsp;"]:::error
  C -->|"&nbsp;falla raw_to_bq&nbsp;"| C2["&nbsp;Esquema JSON vs archivo&nbsp;"]:::error
  C -->|"&nbsp;falla dbt&nbsp;"| D{"&nbsp;☸️ Log del pod dbt&nbsp;"}:::decision
  D -->|"&nbsp;Preempted / exit 137&nbsp;"| D1["&nbsp;Clear task del paso dbt&nbsp;"]:::paso
  D -->|"&nbsp;Database Error&nbsp;"| D2["&nbsp;Error del modelo:&nbsp;<br/>&nbsp;tipos, columnas, tabla previa&nbsp;"]:::error
  classDef decision fill:#FFF8E1,stroke:#F9AB00,stroke-width:1.5px,color:#5C3B00
  classDef error fill:#FDECEA,stroke:#C5221F,stroke-width:1.5px,color:#5F1412
  classDef paso fill:#FFFFFF,stroke:#5F6B7A,stroke-width:1px,color:#1F2933
  classDef plataforma fill:#E8F0FE,stroke:#1A73E8,stroke-width:1.5px,color:#0B3D91
```

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| DAG de extracción verde y nada en landing | El extractor no conectó o no arrancó | Revisar el pod del extractor y sus eventos |
| `ErrImagePull` / `ImagePullBackOff` con `unauthorized: authentication failed` | La credencial del `imagePullSecret` es inválida (llave rotada) o no tiene entrada para el host del registro | Escalar a Plataforma con: imagen, secreto, cuenta de servicio y fecha de inicio (§7). No editar el secreto |
| `ErrImagePull` con `manifest unknown` / 404 | Tag o ruta de imagen inexistente | Comparar con la imagen de un pod que sí corre |
| Pod en `Pending` con «0/N nodes are available» | Capacidad o *taints* del clúster | Esperar o escalar a Plataforma |
| Log del extractor con `ORA-12537` / `ORA-12547` | Conexión cerrada por el servidor (restricción por origen) | DBA: log del listener para el origen de DL 2.0 |
| `ORA-12514` / `ORA-12505` | Servicio o SID incorrecto en la URL | Revisar la llave JDBC del ambiente |
| `ORA-01017` | Usuario o clave del secreto | Confirmar nombre y versión del secreto |
| `ORA-28040` / `ORA-12660` | Driver o cifrado de red | Plataforma / DBA |
| Se dispara el `-lnd-to-transformed` de otra tabla | Regex `.*<tabla>.*` captura `<tabla>_x` | Regex anclada con la fecha (ver estándar de ingesta) |
| dbt `Preempted`, exit 137, a veces con 404 en Airflow | Desalojo del pod por memoria | *Clear task* solo del paso dbt |
| dbt `Value has type DATE which cannot be inserted into column … STRING` | La tabla std se creó antes con otro tipo | Confirmar que no es productiva, borrar la tabla y relanzar |
| dbt `parse` falla al construir la imagen | Source duplicado entre dominios, `ref()` inexistente | El DAG sigue usando la imagen anterior: corregir y volver a desplegar |
| DAG en cola durante días | Extracciones que no arrancan y se acumulan | Pausar los DAG afectados mientras se corrige; coordinar con Plataforma el drenaje escalonado para no saturar la fuente |

Ante un incidente en prd:

1. Identificar alcance (sistemas, desde cuándo) y **pausar** los DAG afectados si generan pods fallidos.
2. Reunir evidencia sin exponer secretos: eventos del pod, imagen pedida, nombre del secreto y de la cuenta.
3. Escalar a Plataforma con el resumen.
4. Listar las fechas de información faltantes por tabla std para validar la recuperación.
5. Avisar a los consumidores que los datos están desactualizados.

## 7. Credenciales y rotación

| Credencial | Dónde vive | Quién la rota | Riesgo |
|---|---|---|---|
| Llaves de cuentas de servicio | Secret Manager, gestionadas por `<repo-rotador>` | Plataforma (automática en `main`, manual en `force-rotation`) | Una copia de la llave fuera del destino del rotador queda inválida tras la rotación |
| Credencial de descarga de imagen del extractor | Secreto `dockerconfigjson` del namespace, referenciado por la cuenta de servicio del extractor | Plataforma | Si su cuenta se rota con destino `manual` y el secreto no se actualiza, **todas las extracciones nuevas fallan** |
| Credencial del Deploy Pipeline | Secreto del repositorio, escrito en `$RUNNER_TEMP` (ADR 0005 de artifacts) | Plataforma | — |
| Usuario y clave de bases de origen | Secret Manager (nombres en `co/variables.yaml`) | Dueño de la base / Plataforma | Nombres distintos por ambiente |

Reglas:

- Nunca guardar en disco, pegar en chats ni subir a repositorios el contenido de un secreto. Para diagnosticar basta con **nombres** (secreto, cuenta, host del registro).
- Si una llave quedó expuesta, pedir rotación forzada (rama `force-rotation` del rotador) y la actualización de toda copia.

### Caso de referencia: extractores sin arrancar en prd (dic-2026)

| Tema | Detalle |
|---|---|
| Síntoma | Pods del extractor en `ErrImagePull` con `unauthorized: authentication failed`; DAG `-extraction` en verde y colas de varios días |
| Causa | La cuenta de servicio con la que se descarga la imagen del extractor. Colombia usa la de otro país, que es la que tiene los privilegios |
| Solución | Corrección de la credencial de esa cuenta |
| Pendiente | Usar la cuenta propia de Colombia cuando tenga los privilegios (solicitados por el TL) |

**Cambio a la cuenta de servicio de Colombia** (lo ejecuta Plataforma, el equipo de datos valida):

1. Otorgar a la cuenta de Colombia solo lectura sobre el registro de imágenes (`roles/artifactregistry.reader`), más lo que Plataforma confirme que usa el extractor.
2. Actualizar el secreto de descarga con la llave de esa cuenta, con una entrada para el host exacto del registro.
3. Probar con **una** extracción: el pod descarga la imagen, termina y deja archivo en landing.
4. Registrar la cuenta en el rotador con el secreto del clúster como destino, para que la siguiente rotación no repita la falla.
5. Validar todos los sistemas y retirar la credencial anterior del clúster. Hasta entonces, conservarla como reversa.

## 8. Prueba de conexión por sistema

Cada sistema puede tener una ingesta `co/data_source/<sistema>/all_tables/<sistema>_all_tables.yaml` que consulta el diccionario de la base (tablas del owner con estadísticas). Sirve para validar conexión, credenciales y permisos en un ambiente **antes** de oficializar las ingestas.

- No dispara `-lnd-to-transformed` de negocio y no requiere modelos.
- Una vez desplegada en un ambiente, su `scheduling` y etiquetas no se cambian en PR de tablas: va registrada en `ci/checks/known_debt.txt` si no cumple el estándar de estructura.
- Si su archivo llega a landing, la conexión del sistema funciona en ese ambiente.

## 9. Checklist de sistema nuevo

```mermaid
%%{init: {'theme':'base','flowchart':{'curve':'linear','nodeSpacing':45,'rankSpacing':55,'padding':12},'themeVariables':{'primaryColor':'#FFFFFF','primaryTextColor':'#1F2933','primaryBorderColor':'#5F6B7A','lineColor':'#5F6B7A','textColor':'#1F2933','secondaryColor':'#F5F7FA','tertiaryColor':'#F5F7FA','clusterBkg':'#F5F7FA','clusterBorder':'#B0BAC5','edgeLabelBackground':'#FFFFFF','titleColor':'#1F2933'}}}%%
flowchart LR
  T["&nbsp;1 · 🏗️ Terraform&nbsp;<br/>&nbsp;config.yaml&nbsp;<br/>&nbsp;skip: False&nbsp;"]:::plataforma --> R["&nbsp;2 · 🔄 Rotador&nbsp;<br/>&nbsp;cuentas nuevas&nbsp;"]:::plataforma
  R --> V["&nbsp;3 · 📦 artifacts&nbsp;<br/>&nbsp;variables.yaml&nbsp;<br/>&nbsp;dev y prd&nbsp;"]:::equipo
  V --> P["&nbsp;4 · 🗄️ Prueba de&nbsp;<br/>&nbsp;conexión all_tables&nbsp;"]:::fuente
  P --> I["&nbsp;5 · 📦 Ingestas&nbsp;<br/>&nbsp;YAML + JSON&nbsp;"]:::equipo
  I --> M["&nbsp;6 · 📦 data-models&nbsp;<br/>&nbsp;dominio, sources,&nbsp;<br/>&nbsp;modelos&nbsp;"]:::equipo
  M --> G["&nbsp;7 · 🏛️ Gobierno&nbsp;<br/>&nbsp;policy tags aprobados&nbsp;"]:::oro
  G --> PR["&nbsp;8 · 🔀 PR a co-prd&nbsp;"]:::prod
  classDef equipo fill:#E3F2EA,stroke:#00703C,stroke-width:1.5px,color:#0B3D2A
  classDef fuente fill:#ECEFF1,stroke:#455A64,stroke-width:1.5px,color:#263238
  classDef oro fill:#FFF4CC,stroke:#B8860B,stroke-width:1.5px,color:#4D3800
  classDef plataforma fill:#E8F0FE,stroke:#1A73E8,stroke-width:1.5px,color:#0B3D91
  classDef prod fill:#00703C,stroke:#004D29,stroke-width:1.5px,color:#FFFFFF
```

| # | Qué | Dónde | Verificación |
|---|---|---|---|
| 1 | Recursos del sistema en ambos ambientes | Terraform, `config.yaml`, ramas `<rama-tf-qa>` y `<rama-tf-prd>` | Jobs de despliegue en verde; bucket y dataset existen |
| 2 | Cuentas de servicio nuevas registradas para rotación (si aplica) | `<repo-rotador>`, `service_account_<cross>.yaml` | Commit en `main` |
| 3 | Llaves de conexión del sistema | `co/variables.yaml`, bloques dev y prd | Checks `keys`, `parity`, `render` |
| 4 | Prueba de conexión | `co/data_source/<sistema>/all_tables/` | Archivo en landing |
| 5 | Ingestas | `co/data_source/<sistema>/<tabla>/` | `docs/estandar-ingesta.md` de artifacts |
| 6 | Modelos std | `<dbt-proyecto>/models/std_<dominio>/` | `docs/estandar-modelos.md` de data-models |
| 7 | Policy tags y descripciones con aval de Gobierno | `schema.yml` y JSON | Todas las columnas aprobadas |
| 8 | Promoción | PR a `co-prd` | Validación §5 en dev y luego en prd |

## 10. Deuda conocida de plataforma

Situaciones fuera del control del equipo de datos, a validar o escalar si ocurren en prd.

| # | Deuda | Efecto | Mitigación operativa |
|---|---|---|---|
| 1 | Pod dbt sin reintentos ni prioridad (`retries=0`, recursos *Burstable*) | Desalojo por *preemption* (exit 137) | *Clear task* del paso dbt |
| 2 | Alertas de falla no llegan (falla del callback de Teams; correo solo en la tarea final) | Las fallas no generan aviso | Revisión diaria de los DAG |
| 3 | Observabilidad reporta país y tópico de Perú en pods de Colombia | Métricas mal atribuidas | Escalado pendiente |
| 4 | El extractor de Colombia descarga su imagen con la cuenta de servicio de otro país | Un cambio en esa cuenta detiene las extracciones de Colombia (ocurrió en dic-2026) | Cambiar a la cuenta propia cuando tenga privilegios (§7) |
| 5 | Ramas remotas que solo difieren en mayúsculas | `git fetch --prune` falla en Windows | Ver [gitflow §12](gitflow.md#12-errores-comunes) |
| 6 | No existe tabla de log del ETL en BigQuery | La ejecución se valida con evidencia directa (§5) | — |
