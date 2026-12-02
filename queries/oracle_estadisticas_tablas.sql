-- Oracle · estadísticas de tablas por esquema (num_rows, tamaño aproximado y antigüedad de las estadísticas).
-- Reemplazar antes de correr: {SISTEMA_USR_OWNER_DB} y {SISTEMA_PRM_OWNER_DB} por los esquemas reales (sin llaves, entre comillas simples).
-- Sin ';' al final si se ejecuta en DBeaver con Ctrl+Enter. Tamaño aproximado: supone bloques de 8 KB.
SELECT t.owner,
       t.table_name,
       t.num_rows,
       t.blocks,
       t.avg_row_len,
       ROUND(t.blocks * 8192 / 1048576, 2)                   AS size_mb_aprox,
       TO_CHAR(t.last_analyzed, 'YYYY-MM-DD HH24:MI:SS')    AS last_analyzed,
       ROUND(SYSDATE - t.last_analyzed, 1)                   AS dias_sin_analizar,
       t.partitioned,
       t.temporary,
       TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS')            AS fecha_consulta
FROM all_tables t
WHERE t.owner IN ('{SISTEMA_USR_OWNER_DB}', '{SISTEMA_PRM_OWNER_DB}')
ORDER BY t.owner, t.table_name
