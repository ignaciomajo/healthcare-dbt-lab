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
Pero también existen casos de duplicidad en la clave primaria (encounter_id), y que el status no es consistente, es decir por ejemplo un registro con mismo encounter_id para un mismo patient_id pero que un registro tiene status = closed y otro status = cancelled. Esto será un problema. Hay que validar con el negocio para definir como curar estos datos.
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

SELECT * FROM HC_RAW.EHR.RAW_ENCOUNTERS WHERE discharge_ts IS NULL AND UPPER(status) <> 'OPEN';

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

SELECT DISTINCT(encounter_type) FROM HC_RAW.EHR.RAW_ENCOUNTERS;

/*
9 valores distintos para 3 valores reales:
sugiero utilizar siglas para ahorrar almacenamiento y luego normalizar cuando se disponga la información
*/

SELECT DISTINCT(status) FROM HC_RAW.EHR.RAW_ENCOUNTERS;

/*
8 valores distintos para 3 valores reales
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

-- 6. Consistency:


    -- Con NOT EXISTS
SELECT 
    DISTINCT(e.patient_id),
    _SOURCE_FILE,
FROM 
    HC_RAW.EHR.RAW_ENCOUNTERS e
WHERE 
    NOT EXISTS (SELECT p.patient_id FROM HC_RAW.EHR.RAW_PATIENTS p WHERE e.patient_id = p.patient_id);

/*
Existen 75 claves foráneas HC_RAW.EHR.RAW_ENCOUNTERS.patient_id con valores que no existen en la tabla maestro de pacientes, proveniente de ambas ingestas, casi mitad para cada una.
*/



SELECT 
    DISTINCT(e.provider_id),
    _SOURCE_FILE,
FROM 
    HC_RAW.EHR.RAW_ENCOUNTERS e
WHERE 
    NOT EXISTS (SELECT p.provider_id FROM HC_RAW.EHR.RAW_PROVIDERS p WHERE e.provider_id = p.provider_id);



/*
Hay consistencia entre las claves foráneas referentes a proveedores y la tabla maestra de proveedores. No existen registros huérfanos.
*/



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


/*
Existen muchos registros del mismo encounter_id que provienen de distintos archivos y que el estado cambia, por lo cual, podríamos asumir que no es un duplicado sino más bien un cambio de estado.
Existen otros casos en los que el registro está duplicado y proviene del mismo archivo, en esos casos si se descartará uno de ellos.
*/