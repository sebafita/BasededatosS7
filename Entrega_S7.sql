/* ===========================================================
   SEMANA 7
   =========================================================== */

ALTER SESSION SET NLS_DATE_FORMAT = 'DD/MM/RRRR';

CREATE OR REPLACE SYNONYM syn_trabajador          FOR trabajador;
CREATE OR REPLACE SYNONYM syn_bono_antiguedad     FOR bono_antiguedad;
CREATE OR REPLACE SYNONYM syn_tickets_concierto   FOR tickets_concierto;
CREATE OR REPLACE SYNONYM syn_bono_escolar        FOR bono_escolar;

/* ===========================================================
   CASO 1
   =========================================================== */

INSERT INTO detalle_bonificaciones_trabajador (
    num,
    rut,
    nombre_trabajador,
    sueldo_base,
    num_ticket,
    direccion,
    sistema_salud,
    monto,
    bonif_x_ticket,
    simulacion_x_ticket,
    simulacion_antiguedad
)
SELECT
    seq_det_bonif.NEXTVAL     AS num,
    datos.rut,
    datos.nombre_trabajador,
    datos.sueldo_base,
    datos.num_ticket,
    datos.direccion,
    datos.sistema_salud,
    datos.monto,
    datos.bonif_x_ticket,
    datos.simulacion_x_ticket,
    datos.simulacion_antiguedad
FROM (
    SELECT
        
        t.numrut || '-' || t.dvrut                                               AS rut,

        -- Nombre completo
        t.appaterno || ' ' || t.apmaterno || ' ' || t.nombre                     AS nombre_trabajador,

       
        TO_CHAR(t.sueldo_base, 'FM999G999G999')                                  AS sueldo_base,

        
        NVL(TO_CHAR(tc.nro_ticket), 'No hay info')                               AS num_ticket,

        t.direccion                                                              AS direccion,
        i.nombre_isapre                                                          AS sistema_salud,

        
        TO_CHAR(NVL(tc.monto_ticket, 0), 'FM999G999G999')                        AS monto,

       
        TO_CHAR(
            CASE
                WHEN tc.monto_ticket IS NULL THEN 0
                WHEN tc.monto_ticket <= 50000 THEN 0
                WHEN tc.monto_ticket <= 100000 THEN ROUND(tc.monto_ticket * 0.05)
                ELSE ROUND(tc.monto_ticket * 0.07)
            END,
            'FM999G999G999'
        )                                                                         AS bonif_x_ticket,

        
        TO_CHAR(
            t.sueldo_base +
            CASE
                WHEN tc.monto_ticket IS NULL THEN 0
                WHEN tc.monto_ticket <= 50000 THEN 0
                WHEN tc.monto_ticket <= 100000 THEN ROUND(tc.monto_ticket * 0.05)
                ELSE ROUND(tc.monto_ticket * 0.07)
            END,
            'FM999G999G999'
        )                                                                         AS simulacion_x_ticket,

        
        TO_CHAR(
            ROUND(
                t.sueldo_base *
                (1 + (ba.porcentaje / 100)),
                0
            ),
            'FM999G999G999'
        )                                                                         AS simulacion_antiguedad
    FROM
        syn_trabajador      t
        JOIN isapre         i  ON t.cod_isapre = i.cod_isapre
        LEFT JOIN syn_tickets_concierto tc
                         ON t.numrut = tc.numrut_t
        JOIN syn_bono_antiguedad ba
                         ON FLOOR(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12)
                            BETWEEN ba.limite_inferior AND ba.limite_superior
    WHERE
        i.porc_descto_isapre > 4
        AND FLOOR(MONTHS_BETWEEN(SYSDATE, t.fecnac) / 12) < 50
    ORDER BY
        
        NVL(tc.monto_ticket, 0) DESC,
        t.appaterno || ' ' || t.apmaterno || ' ' || t.nombre ASC
) datos;


/* ===========================================================
   CASO 2
   =========================================================== */

CREATE OR REPLACE VIEW v_aumentos_estudios AS
SELECT
    t.numrut || '-' || t.dvrut                                     AS rut,
    t.appaterno || ' ' || t.apmaterno || ' ' || t.nombre           AS nombre_completo,
    be.descrip                                                     AS nivel_educacion,
    
    be.porc_bono                                                   AS porc_bono_estudio,
    t.sueldo_base                                                  AS sueldo_actual,
    ROUND(t.sueldo_base * (be.porc_bono / 100), 0)                 AS aumento_estudios,
    ROUND(t.sueldo_base * (1 + (be.porc_bono / 100)), 0)           AS sueldo_con_aumento,
    NVL(
        (SELECT COUNT(*)
           FROM asignacion_familiar af
          WHERE af.numrut_t = t.numrut
          GROUP BY af.numrut_t),
        0
    )                                                              AS cantidad_cargas
FROM
    syn_trabajador  t
    JOIN syn_bono_escolar be
         ON t.id_escolaridad_t = be.id_escolar
WHERE
        t.id_categoria_t = (
            SELECT id_categoria
            FROM   tipo_trabajador
            WHERE  UPPER(desc_categoria) = 'CAJERO'
        )
    OR  NVL(
            (SELECT COUNT(*)
               FROM asignacion_familiar af
              WHERE af.numrut_t = t.numrut
              GROUP BY af.numrut_t),
            0
        ) BETWEEN 1 AND 2;


/* ===========================================================
   ETAPA 2
   =========================================================== */

EXPLAIN PLAN FOR
SELECT t.numrut,
       t.apmaterno,
       t.sueldo_base,
       i.nombre_isapre,
       t.cod_isapre
FROM   trabajador t
       JOIN isapre i ON t.cod_isapre = i.cod_isapre
WHERE  t.apmaterno = 'CASTILLO';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());


CREATE INDEX idx_trabajador_apmaterno
    ON trabajador(apmaterno);


EXPLAIN PLAN FOR
SELECT t.numrut,
       t.apmaterno,
       t.sueldo_base,
       i.nombre_isapre,
       t.cod_isapre
FROM   trabajador t
       JOIN isapre i ON t.cod_isapre = i.cod_isapre
WHERE  t.apmaterno = 'CASTILLO';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());


EXPLAIN PLAN FOR
SELECT t.numrut,
       t.apmaterno,
       t.sueldo_base,
       i.nombre_isapre,
       t.cod_isapre
FROM   trabajador t
       JOIN isapre i ON t.cod_isapre = i.cod_isapre
WHERE  UPPER(t.apmaterno) = 'CASTILLO';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());

CREATE INDEX idx_trabajador_upper_apmaterno
    ON trabajador(UPPER(apmaterno));

EXPLAIN PLAN FOR
SELECT t.numrut,
       t.apmaterno,
       t.sueldo_base,
       i.nombre_isapre,
       t.cod_isapre
FROM   trabajador t
       JOIN isapre i ON t.cod_isapre = i.cod_isapre
WHERE  UPPER(t.apmaterno) = 'CASTILLO';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());

