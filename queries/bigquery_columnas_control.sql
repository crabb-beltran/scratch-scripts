-- BigQuery · verifica que las columnas de control existen (y su tipo y posición) en un conjunto de tablas std.
-- Reemplazar antes de correr: <proyecto_dev> · <dataset_std> (dataset std_<dominio>) · <tabla_1>, <tabla_2>, <tabla_3> (nombres de tabla, p. ej. la _hist, la _current y otra variante).
SELECT table_name, column_name, ordinal_position, data_type
FROM `<proyecto_dev>.<dataset_std>.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name IN ('<tabla_1>','<tabla_2>','<tabla_3>')
  AND column_name IN ('information_date','extraction_date','execution_dttm','source')
ORDER BY table_name, ordinal_position;
