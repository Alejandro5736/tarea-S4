/* TRABAJO: AUTOMATIZACIÓN APORTE SBIF - CASO 2
   CRITERIO EVALUACIÓN: Uso de cursores explícitos complejos para procesamiento masivo.
*/

SET SERVEROUTPUT ON;
SET VERIFY OFF;

-- INTERFAZ DE USUARIO: Uso de variables de sustitución (Criterio 2)
ACCEPT v_anno_proceso NUMBER PROMPT 'Ingrese el año de transacciones a procesar (AAAA): ';

DECLARE
    -- Definición de variables de trabajo para cálculos (Criterio 3)
    v_porcentaje_aporte NUMBER(3);
    v_monto_aporte      NUMBER(10);
    v_anno_usuario      NUMBER(4) := &v_anno_proceso;

    /* CRITERIO 1: Cursor Explícito Complejo. 
       Realiza JOIN entre múltiples tablas para obtener toda la información necesaria en una sola lectura.
    */
    CURSOR c_transacciones IS
        SELECT 
            cli.numrun, cli.dvrun, tc.nro_tarjeta, ttc.nro_transaccion,
            ttc.fecha_transaccion, ttt.nombre_tptran_tarjeta AS tipo_transaccion,
            ttc.monto_total_transaccion
        FROM TRANSACCION_TARJETA_CLIENTE ttc
        JOIN TARJETA_CLIENTE tc ON ttc.nro_tarjeta = tc.nro_tarjeta
        JOIN CLIENTE cli ON tc.numrun = cli.numrun
        JOIN TIPO_TRANSACCION_TARJETA ttt ON ttc.cod_tptran_tarjeta = ttt.cod_tptran_tarjeta
        WHERE EXTRACT(YEAR FROM ttc.fecha_transaccion) = v_anno_usuario
          AND ttc.cod_tptran_tarjeta IN (102, 103) -- Filtro por Avance y Súper Avance
        ORDER BY ttc.fecha_transaccion ASC, cli.numrun ASC; -- Requisito de ordenamiento

    /* CRITERIO 2: Cursor Explícito con Parámetro. 
       Permite buscar el porcentaje de aporte de forma flexible según el monto recibido.
    */
    CURSOR c_tramo_sbif(p_monto NUMBER) IS
        SELECT porc_aporte_sbif
        FROM TRAMO_APORTE_SBIF
        WHERE p_monto BETWEEN tramo_inf_av_sav AND tramo_sup_av_sav;

BEGIN
    -- CRITERIO 5: Truncado de tablas antes de la ejecución para asegurar proceso limpio.
    EXECUTE IMMEDIATE 'TRUNCATE TABLE DETALLE_APORTE_SBIF';
    EXECUTE IMMEDIATE 'TRUNCATE TABLE RESUMEN_APORTE_SBIF';

    DBMS_OUTPUT.PUT_LINE('Iniciando procesamiento para el año: ' || v_anno_usuario);

    -- Procesamiento masivo de datos mediante el cursor principal
    FOR r_trans IN c_transacciones LOOP
        v_porcentaje_aporte := 0;

        -- Apertura de cursor parametrizado para obtener el tramo (Criterio 2)
        OPEN c_tramo_sbif(r_trans.monto_total_transaccion);
        FETCH c_tramo_sbif INTO v_porcentaje_aporte;
        CLOSE c_tramo_sbif;

        /* CRITERIO 3: Cálculo del aporte en PL/SQL.
           Se realiza fuera de la sentencia SQL para cumplir con la Regla de Negocio 8.
        */
        v_monto_aporte := ROUND(r_trans.monto_total_transaccion * (NVL(v_porcentaje_aporte, 0) / 100));

        -- CRITERIO 6: Almacenamiento en tabla DETALLE_APORTE_SBIF
        INSERT INTO DETALLE_APORTE_SBIF (
            numrun, dvrun, nro_tarjeta, nro_transaccion,
            fecha_transaccion, tipo_transaccion, monto_transaccion, aporte_sbif
        ) VALUES (
            r_trans.numrun, r_trans.dvrun, r_trans.nro_tarjeta, r_trans.nro_transaccion,
            r_trans.fecha_transaccion, r_trans.tipo_transaccion, r_trans.monto_total_transaccion, v_monto_aporte
        );
    END LOOP;

    -- CRITERIO 6: Almacenamiento resumido agrupado por mes y tipo de transacción.
    INSERT INTO RESUMEN_APORTE_SBIF (
        mes_anno, tipo_transaccion, monto_total_transacciones, aporte_total_abif
    )
    SELECT 
        TO_CHAR(fecha_transaccion, 'MMYYYY'), -- Formato ajustado a longitud de columna
        tipo_transaccion,
        SUM(monto_transaccion),
        SUM(aporte_sbif)
    FROM DETALLE_APORTE_SBIF
    GROUP BY TO_CHAR(fecha_transaccion, 'MMYYYY'), tipo_transaccion
    ORDER BY TO_CHAR(fecha_transaccion, 'MMYYYY') ASC, tipo_transaccion ASC;

    -- CRITERIO 5: Confirmación de la transacción
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Proceso terminado exitosamente.');

EXCEPTION
    -- Gestión de errores y Rollback en caso de fallas (Criterio 5)
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error detectado: ' || SQLERRM);
END;
/