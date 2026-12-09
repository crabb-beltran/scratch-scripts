-- BigQuery · resumen de particiones por tabla _hist de un sistema: número de particiones, rango de fechas, filas (mín/máx/promedio) y tamaño lógico.
-- Reemplazar antes de correr: <proyecto_dev> · <dataset_std> (dataset std_<dominio>) · <prefijo> (prefijo de las tablas del sistema; el patrón LIKE termina en 'hist').
-- Supone particionado diario (partition_id = AAAAMMDD): con particionado mensual o por hora PARSE_DATE('%Y%m%d', …) falla.
SELECT
  table_name,
  COUNT(*)                                   AS particiones,
  MIN(PARSE_DATE('%Y%m%d', partition_id))    AS primera,
  MAX(PARSE_DATE('%Y%m%d', partition_id))    AS ultima,
  MIN(total_rows)                            AS filas_min,
  MAX(total_rows)                            AS filas_max,
  ROUND(AVG(total_rows))                     AS filas_prom,
  ROUND(SUM(total_logical_bytes)/POW(1024,2),1) AS mb_total
FROM `<proyecto_dev>.<dataset_std>.INFORMATION_SCHEMA.PARTITIONS`
WHERE table_name LIKE '<prefijo>%hist'
  AND partition_id NOT IN ('__NULL__','__UNPARTITIONED__')
GROUP BY table_name
ORDER BY mb_total DESC;
