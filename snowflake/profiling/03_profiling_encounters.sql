-- =====================================================================
-- 03_profiling_encounters.sql
-- Profiling de HC_RAW.EHR.RAW_ENCOUNTERS. Solo lectura.
-- Se ejecuta con: TRANSFORMER (perfila quien transforma, no quien carga).
-- =====================================================================

USE ROLE TRANSFORMER;
USE SECONDARY ROLES NONE;
USE WAREHOUSE WH_TRANSFORMER;


SELECT * FROM HC_RAW.EHR.RAW_ENCOUNTERS LIMIT 1;

/*

ENCOUNTER_ID   PATIENT_ID   PROVIDER_ID   ENCOUNTER_TYPE    ADMIT_TS             DISCHARGE_TS          STATUS    UPDATED_AT,
ENC0003400     PT001593     PRV0018       inpatient         2025-06-25 14:49:00  2025-07-01 17:49:00   Closed    2025-07-01 22:49:00

*/

-- 1. GRAIN: Filas totales vs. claves distintas

SELECT COUNT(*)                   AS rows_total,
       COUNT(DISTINCT(encounter_id)) AS distinct_encounters     
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS;

/*
Filas totales = 7696
Encounters IDs distintos = 7536
Averiguar a qué se deben estos duplicados
*/

-- 2. UNIQUENESS: duplicados en claves primarias y relaciones

SELECT 
    encounter_id, 
    COUNT(*), 
    LISTAGG(patient_id, ', ') AS patients_ids,
    LISTAGG(encounter_type, ', ') AS encounters_types,
    LISTAGG(status, ', ') AS statuses
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1
ORDER BY
    2;


/*
Resultados:

Existen registros donde el id, encounter_type y status son duplicados, es decir, estos son registros que por alguna razón entraron dos veces, por lo que si el negocio aprueba podemos descartar uno.
Pero también existen casos de duplicidad en la clave primaria (encounter_id), y que el status no es consistente, es decir por ejemplo un registro con mismo encounter_id para un mismo patient_id pero que un registro tiene status = closed y otro status = cancelled. Se relevará en el apartado versioning para entender mejor la procedencia de estos casos.
También existen inconsistencias en el formato de encounter_type
*/

-- 3. COMPLETENESS: nulos y vacios (TRIM atrapa los campos de solo espacios).


SELECT
    COUNT_IF(encounter_id IS NULL or TRIM(encounter_id) = '') AS encounter_id_missing,
    COUNT_IF(patient_id IS NULL OR TRIM(patient_id) = '') as patient_id_missing,
    COUNT_IF(provider_id IS NULL OR TRIM(provider_id) = '') as provider_id_missing,
    COUNT_IF(encounter_type IS NULL or TRIM(encounter_type) = '') AS encounter_type_missing,
    COUNT_IF(admit_ts IS NULL OR TRIM(admit_ts) = '') AS admit_ts_missing,
    COUNT_IF(discharge_ts IS NULL OR TRIM(discharge_ts) = '') AS discharge_ts_missing,
    COUNT_IF(status IS NULL or TRIM(status) = '') AS status_missing
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS;


/*
Solo se encontraron 666 registros vacíos en el campo discharge_ts, lo cual sugiere que sean pacientes que se encuentren en tratamiento en curso
*/

SELECT * FROM HC_RAW.EHR.RAW_ENCOUNTERS WHERE discharge_ts IS NULL AND TRIM(UPPER(status)) <> 'OPEN';

/*
Se encontraron 657 registros donde el status es OPEN, lo cual soporta la lógica de que tengan el campo discharge_ts = null
Por otra parte, 9 registros con discharge_ts = null tienen status = 'closed', validar con el equipo fuente si el error está en status y son registros con status real = 'open'
*/



-- 4. VALIDITY: formatos

SELECT
    encounter_id, COUNT(*)
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
WHERE
    encounter_id IS NULL OR NOT REGEXP_LIKE(encounter_id, 'ENC[0-9]{7}')
GROUP BY
    1;

SELECT
    patient_id, COUNT(*)
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
WHERE
    patient_id IS NULL OR NOT REGEXP_LIKE(patient_id, 'PT[0-9]{6}')
GROUP BY
    1;


SELECT
    provider_id, COUNT(*)
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
WHERE
    provider_id IS NULL OR NOT REGEXP_LIKE(provider_id, 'PRV[0-9]{4}')
GROUP BY
    1;


/*
Los formatos de claves primarias y foráneas son correctos
*/

-- 5. DOMAIN: valores crudos vs. valores normalizados.

SELECT encounter_type, COUNT(*) AS n FROM HC_RAW.EHR.RAW_ENCOUNTERS GROUP BY 1 ORDER BY 2 DESC;

/*
9 valores distintos para 3 valores reales:

ENCOUNTER_TYPE,N
OP,2294
Outpatient,1175
outpatient ,1143
IP,774
ER,755
Emergency,435
emergency,386
inpatient,373
Inpatient,361

*/

SELECT status, COUNT(*) AS n FROM HC_RAW.EHR.RAW_ENCOUNTERS GROUP BY 1 ORDER BY 2 DESC;

/*
8 valores distintos para 3 valores reales:
STATUS,N
CLOSED,3391
Closed ,1741
closed,1738
OPEN,329
Open,328
Cancelled,64
canceled,56
CANCELLED,49




*/


SELECT REGEXP_REPLACE(admit_ts, '[0-9]', '9') AS formato_fecha,
       COUNT(*)                               AS n,
       MIN(admit_ts)                          AS ejemplo
FROM HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY 1
ORDER BY 2 DESC;


/*
3 formatos de fecha distintintos: YYYY-MM-DD HH:MI:ss, DD/MM/YYYY HH:MI o MM/DD/YYYY HH:MI, YYYYMMDD
*/

SELECT REGEXP_REPLACE(discharge_ts, '[0-9]', '9') AS formato_fecha,
       COUNT(*)                               AS n,
       MIN(discharge_ts)                          AS ejemplo
FROM HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY 1
ORDER BY 2 DESC;

/*
Los mismos tres formatos que en la query anterior
*/

SELECT
  COUNT_IF(TRY_TO_NUMBER(SPLIT_PART(admit_ts, '/', 1)) > 12) AS primera_parte_mayor_12,
  COUNT_IF(TRY_TO_NUMBER(SPLIT_PART(admit_ts, '/', 2)) > 12) AS segunda_parte_mayor_12
FROM HC_RAW.EHR.RAW_ENCOUNTERS
WHERE admit_ts LIKE '%/%';

/*
Este SELECT comprueba que el formato en duda de fechas en admit_ts es MM/DD/YYYY ya que existen  530 registros con la segunda parte > 12 y 0 con la primera parte > 12.
*/


SELECT
  COUNT_IF(TRY_TO_NUMBER(SPLIT_PART(discharge_ts, '/', 1)) > 12) AS primera_parte_mayor_12,
  COUNT_IF(TRY_TO_NUMBER(SPLIT_PART(discharge_ts, '/', 2)) > 12) AS segunda_parte_mayor_12
FROM HC_RAW.EHR.RAW_ENCOUNTERS
WHERE discharge_ts LIKE '%/%';

/*
568 y 0 registros en las mismas condiciones. El formato es MM/DD/YYYY
*/


-- 6. Consistency:


SELECT 
    DISTINCT(e.patient_id),
    _SOURCE_FILE
FROM 
    HC_RAW.EHR.RAW_ENCOUNTERS e
WHERE 
    NOT EXISTS (SELECT p.patient_id FROM HC_RAW.EHR.RAW_PATIENTS p WHERE e.patient_id = p.patient_id);

/*
Existen 75 claves foráneas HC_RAW.EHR.RAW_ENCOUNTERS.patient_id con valores que no existen en la tabla maestro de pacientes, proveniente de ambas ingestas, casi mitad para cada una.
*/



SELECT 
    DISTINCT(e.provider_id),
    _SOURCE_FILE
FROM 
    HC_RAW.EHR.RAW_ENCOUNTERS e
WHERE 
    NOT EXISTS (SELECT p.provider_id FROM HC_RAW.EHR.RAW_PROVIDERS p WHERE e.provider_id = p.provider_id);



/*
Hay consistencia entre las claves foráneas referentes a proveedores y la tabla maestra de proveedores. No existen registros huérfanos.
*/




WITH fechas AS (
  SELECT
      encounter_id,
      admit_ts,
      discharge_ts,
      COALESCE(
        TRY_TO_TIMESTAMP(admit_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(admit_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(admit_ts, 'YYYYMMDD')
      ) AS admit_conv,
      COALESCE(
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(discharge_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYYMMDD')
      ) AS discharge_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
)
SELECT
  COUNT_IF(discharge_conv < admit_conv)                                   AS alta_antes_de_ingreso,
  COUNT_IF(TRIM(admit_ts) <> '' AND admit_conv IS NULL)               AS admit_no_convertible,
  COUNT_IF(TRIM(discharge_ts)  <> '' AND discharge_conv IS NULL)               AS discharge_no_convertible
FROM fechas;

/*
Existen inconsistencias en las fechas donde la fecha de alta es menor a la fecha de ingreso. 300 registros cumplen con esta condición. Sin embargo el formato YYYYMMDD no cuenta con hora y eso puede entregar falsos positivos. Se hará un segundo chequeo para corroborar que esto no se debe a la hora.
*/


WITH fechas AS (
  SELECT
      encounter_id,
      admit_ts,
      discharge_ts,
      COALESCE(
        TRY_TO_TIMESTAMP(admit_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(admit_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(admit_ts, 'YYYYMMDD')
      ) AS admit_conv,
      COALESCE(
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(discharge_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYYMMDD')
      ) AS discharge_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
)
SELECT
  COUNT_IF(DATE(discharge_conv) < DATE(admit_conv))                                   AS alta_antes_de_ingreso,
  COUNT_IF(TRIM(admit_ts) <> '' AND admit_conv IS NULL)               AS admit_no_convertible,
  COUNT_IF(TRIM(discharge_ts)  <> '' AND discharge_conv IS NULL)               AS discharge_no_convertible
FROM fechas;


/*
Efectivamente, utilizando solo la fecha, solo existen 62 encounters donde la fecha de entrada es mayor a la fecha de salida, lo cual implica una inconsistencia.
No hay formatos no convertibles en ningúno de los dos campos.
*/



WITH v AS (
  SELECT encounter_id, _source_file,
         COALESCE(TRY_TO_TIMESTAMP(updated_at, 'YYYY-MM-DD HH24:MI:SS'),
                  TRY_TO_TIMESTAMP(updated_at, 'MM/DD/YYYY HH24:MI'),
                  TRY_TO_TIMESTAMP(updated_at, 'YYYYMMDD')) AS updated_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
  WHERE encounter_id IN (SELECT encounter_id FROM HC_RAW.EHR.RAW_ENCOUNTERS
                         GROUP BY 1 HAVING COUNT(DISTINCT _source_file) > 1)
),
r AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id
                               ORDER BY updated_conv DESC NULLS LAST) AS rn
  FROM v
)
SELECT _source_file, COUNT(*) AS veces_es_la_mas_reciente
FROM r WHERE rn = 1
GROUP BY 1;













/**/


WITH fechas AS (
  SELECT
      encounter_id,
      admit_ts,
      discharge_ts,
      COALESCE(
        TRY_TO_TIMESTAMP(admit_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(admit_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(admit_ts, 'YYYYMMDD')
      ) AS admit_conv,
      COALESCE(
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(discharge_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYYMMDD')
      ) AS discharge_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
)

SELECT
  LISTAGG(encounter_id, ', ') lista_encounters,
  COUNT_IF(DATE(discharge_conv) < DATE(admit_conv))                                   AS alta_antes_de_ingreso,
  COUNT_IF(TRIM(admit_ts) <> '' AND admit_conv IS NULL)               AS admit_no_convertible,
  COUNT_IF(TRIM(discharge_ts)  <> '' AND discharge_conv IS NULL)               AS discharge_no_convertible
FROM fechas
WHERE DATE(discharge_conv) < DATE(admit_conv);

/*

Se conservará esta query para obtener el listado de encounters que cumplen con dicha inconsistencia.

["ENC0003642, ENC0002789, ENC0001456, ENC0000225, ENC0001602, ENC0003997, ENC0003573, ENC0004136, ENC0001763, ENC0002507, ENC0002740, ENC0003213, ENC0001814, ENC0002301, ENC0001680, ENC0003793, ENC0001285, ENC0002913, ENC0001156, ENC0001903, ENC0000406, ENC0000682, ENC0001184, ENC0003697, ENC0002681, ENC0002822, ENC0000233, ENC0003685, ENC0002506, ENC0003426, ENC0000009, ENC0001205, ENC0003301, ENC0000794, ENC0002152, ENC0004420, ENC0004650, ENC0004826, ENC0004977, ENC0005063, ENC0005091, ENC0005098, ENC0005138, ENC0005167, ENC0005314, ENC0005367, ENC0005550, ENC0005600, ENC0005602, ENC0005797, ENC0006047, ENC0006132, ENC0006243, ENC0006425, ENC0006465, ENC0006482, ENC0006543, ENC0006625, ENC0006989, ENC0007013, ENC0007195, ENC0007246"]
*/


WITH fechas AS (
  SELECT
      encounter_id,
      admit_ts,
      discharge_ts,
      COALESCE(
        TRY_TO_TIMESTAMP(admit_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(admit_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(admit_ts, 'YYYYMMDD')
      ) AS admit_conv,
      COALESCE(
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYY-MM-DD HH24:MI:SS'),
        TRY_TO_TIMESTAMP(discharge_ts, 'MM/DD/YYYY HH24:MI'),   -- según lo que decidas en el paso 1
        TRY_TO_TIMESTAMP(discharge_ts, 'YYYYMMDD')
      ) AS discharge_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
)
SELECT COUNT(*)                       AS filas,
       COUNT(DISTINCT encounter_id)   AS encounters,
       LISTAGG(DISTINCT encounter_id, ', ') AS ids
FROM fechas
WHERE DATE(discharge_conv) < DATE(admit_conv);



-- 7. Versioning:

SELECT 
    encounter_id, 
    COUNT(*), 
    LISTAGG(patient_id, ', ') AS patients_ids,
    LISTAGG(encounter_type, ', ') AS encounters_types,
    LISTAGG(status, ', ') AS statuses,
    LISTAGG(_source_file, ', ') AS source_files
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1
ORDER BY
    2;


SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1;

/*
Existen muchos registros del mismo encounter_id que provienen de distintos archivos y que el estado cambia, por lo cual, podríamos asumir que no es un duplicado sino más bien un cambio de estado.
Existen otros casos en los que el registro está duplicado y proviene del mismo archivo, en esos casos si se descartará uno de ellos.
*/



WITH f
AS
    (SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1)

SELECT SUM(status_change) FROM f WHERE n_files > 1;

WITH f
AS
    (SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1)
SELECT * FROM f WHERE n_files > 1;

/*
55 encounter_id provienen de archivos distintos y cuentan con cambio de estado entre ellos.
*/


WITH f
AS
    (SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1)

SELECT COUNT(*) FROM f WHERE status_change = 0 AND n_files = 1;


/*
79 encounter_id corresponden a encounters donde se repite el encounter_id, el status no cambia y provienen
del mismo archivo. Estos son realmente duplicados.
*/



WITH f
AS
    (SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1)

SELECT COUNT(*) FROM f WHERE f.status_change = 0 AND f.n_files > 1;


/*
Existen 20 encounters con con el mismo encounter_id en dos archivos distintos pero sin cambio de estado.
*/



WITH f
AS
    (SELECT 
    encounter_id,
    COUNT(*) AS n,
    COUNT(DISTINCT(_source_file)) as n_files,
    CASE
      WHEN COUNT(DISTINCT(TRIM(UPPER(status)))) > 1 THEN 1
      ELSE 0
    END
      AS status_change
FROM
    HC_RAW.EHR.RAW_ENCOUNTERS
GROUP BY
    1
HAVING
    COUNT(*) > 1)

SELECT COUNT(*) FROM f WHERE n_files = 1 AND status_change = 1;


/*
No existen encounters repetidos que provengan del mismo archivo y que tengan cambio de estado
*/




WITH f AS (
  SELECT encounter_id, COUNT(*) AS n
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
  GROUP BY 1
  HAVING COUNT(*) > 1
)
SELECT COUNT(*) AS grupos, SUM(n - 1) AS filas_sobrantes, MAX(n) AS max_repeticiones
FROM f;



WITH f AS (
  SELECT encounter_id,
         COUNT(DISTINCT _source_file) AS n_files,
         COUNT(DISTINCT HASH(patient_id, provider_id, encounter_type,
                             admit_ts, discharge_ts, status, updated_at)) AS n_versiones
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
  GROUP BY 1
  HAVING COUNT(*) > 1
)
SELECT n_files > 1    AS entre_archivos,
       n_versiones = 1 AS identicas,
       COUNT(*)        AS encounter_ids
FROM f
GROUP BY 1, 2;


/*
ENTRE_ARCHIVOS,IDENTICAS,ENCOUNTER_IDS
TRUE,FALSE,55
FALSE,TRUE,79
TRUE,TRUE,20


*/




SELECT DISTINCT(status) FROM HC_RAW.EHR.RAW_ENCOUNTERS;



WITH v AS (
  SELECT encounter_id, _source_file,
         COALESCE(TRY_TO_TIMESTAMP(updated_at, 'YYYY-MM-DD HH24:MI:SS'),
                  TRY_TO_TIMESTAMP(updated_at, 'MM/DD/YYYY HH24:MI'),
                  TRY_TO_TIMESTAMP(updated_at, 'YYYYMMDD')) AS updated_conv
  FROM HC_RAW.EHR.RAW_ENCOUNTERS
  WHERE encounter_id IN (SELECT encounter_id FROM HC_RAW.EHR.RAW_ENCOUNTERS
                         GROUP BY 1 HAVING COUNT(DISTINCT _source_file) > 1)
),
r AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id
                               ORDER BY updated_conv DESC NULLS LAST) AS rn
  FROM v
)
SELECT _source_file, COUNT(*) AS veces_es_la_mas_reciente
FROM r WHERE rn = 1
GROUP BY 1;