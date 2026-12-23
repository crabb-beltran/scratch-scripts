-- Reemplazar antes de correrla: <sis> (sigla del sistema: dataset raw y prefijo de la tabla std).
-- Solo lectura. Compara el policy tag (ultimos 5 caracteres del resource name) de las mismas columnas en raw y std.
SELECT 'raw' AS capa, LOWER(column_name) AS columna, RIGHT(policy_tags[SAFE_OFFSET(0)], 5) AS tag
FROM raw_<sis>.INFORMATION_SCHEMA.COLUMNS
WHERE table_name LIKE '%sttm_customer_cu'
  AND LOWER(column_name) IN ('debtor_category','embargo_flag','commercial_classification','economic_activity','economic_sub_activity','ciiu_activity')
UNION ALL
SELECT 'std', LOWER(column_name), RIGHT(policy_tags[SAFE_OFFSET(0)], 5)
FROM std_customer.INFORMATION_SCHEMA.COLUMNS
WHERE table_name = '<sis>_sttm_customer_cu_hist'
  AND LOWER(column_name) IN ('debtor_category','embargo_flag','commercial_classification','economic_activity','economic_sub_activity','ciiu_activity')
ORDER BY capa, tag, columna;
