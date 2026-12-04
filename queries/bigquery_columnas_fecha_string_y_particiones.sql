-- BigQuery · dos comprobaciones sobre una tabla _hist: (1) columnas STRING cuyo nombre sugiere fecha/hora y (2) conteo de filas y rango de particiones.
-- Reemplazar antes de correr: <proyecto_dev> · <dataset_std> (dataset std_<dominio>) · <tabla_hist> (nombre de la tabla _hist).
-- Ejecutar cada sentencia por separado (en la consola de BigQuery, seleccionar una y correrla).

-- 1) Columnas de texto que parecen fechas (candidatas a SAFE_CAST a DATE / TIMESTAMP)
SELECT column_name, data_type
FROM `<proyecto_dev>.<dataset_std>.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = '<tabla_hist>'
  AND data_type = 'STRING'
  AND (column_name LIKE '%date%' OR column_name LIKE '%_dt%' OR column_name LIKE '%stamp%');

-- 2) Filas, número de particiones por information_date y rango cubierto
SELECT COUNT(*) AS filas, COUNT(DISTINCT information_date) AS particiones,
       MIN(information_date) AS desde, MAX(information_date) AS hasta
FROM `<proyecto_dev>.<dataset_std>.<tabla_hist>`;
