/* BLOQUE 2: CONSULTAS DE VERIFICACIÓN
   Permite validar el cumplimiento del Criterio 6 (Formato y almacenamiento).
*/

-- 1. Verificación de totales procesados
SELECT 'DETALLE_APORTE_SBIF' AS TABLA, COUNT(*) AS TOTAL_REGISTROS FROM DETALLE_APORTE_SBIF
UNION ALL
SELECT 'RESUMEN_APORTE_SBIF' AS TABLA, COUNT(*) AS TOTAL_REGISTROS FROM RESUMEN_APORTE_SBIF;

-- 2. Visualización de la información detallada
SELECT * FROM DETALLE_APORTE_SBIF 
ORDER BY fecha_transaccion ASC, numrun ASC;

-- 3. Visualización del resumen anual solicitado
SELECT * FROM RESUMEN_APORTE_SBIF 
ORDER BY mes_anno ASC, tipo_transaccion ASC;

-- Limpieza de variable bind de la sesión
UNDEFINE v_anno_proceso;