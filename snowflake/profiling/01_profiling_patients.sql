-- =====================================================================
-- 01_profile_patients.sql
-- Profiling de HC_RAW.EHR.RAW_PATIENTS. Solo lectura.
-- Se ejecuta con: TRANSFORMER (perfila quien transforma, no quien carga).
-- =====================================================================

USE ROLE TRANSFORMER;
USE SECONDARY ROLES NONE;
USE WAREHOUSE WH_TRANSFORMER;



SELECT * FROM HC_RAW.EHR.RAW_PATIENTS LIMIT 1;



-- 1. GRAIN: Filas totales vs. claves distintas

SELECT COUNT(*)                   AS rows_total,
       COUNT(DISTINCT patient_id) AS distinct_patient_id,
       COUNT(DISTINCT mrn)        AS distinct_mrn
FROM
    HC_RAW.EHR.RAW_PATIENTS;

/*

RESULTADO 

| rows_total   | distinct_patient_id    | distinct_mrn     |
|--------------|------------------------|------------------|
| 2215         | 2080                   | 2053             |

*/

-- 2. UNIQUENESS

SELECT 
    mrn, 
    COUNT(*), 
    LISTAGG(CONCAT(first_name, ' ', last_name), ', ') AS full_names, 
    LISTAGG(patient_id, ', ') AS patients_ids
FROM
    HC_RAW.EHR.RAW_PATIENTS
GROUP BY
    1
HAVING
    COUNT(*) > 1
ORDER BY
    2;

/*

NOTA sobre lo observado en esta query:

* 159 registros con más de un count en MRN
* Hay duplicados de MRN que cuentan con distintos patient_id pero inconsistencias en el nombre (espacios en blanco al principio, mal escrito,
  mayúsculas o minúsculas, etc. en alguno de los registros)
* Otros son duplicados tanto en nombre como en patient_id. Es posible que el segundo nombre tenga un espacio en blanco y no se aprecie en 
  la interfaz. Habrá que hacer un TRIM y GROUP para ver si junta ambos nombres.
* Existen 3 registros que cuentan con TRIPLICADO, 2 de ellos repiten el mismo patient_id las tres veces, otro cuenta con 2 patient_id repetido y otro distinto.
* Cuando el nombre está mal escrito, ahí es donde cambia el patient_id, de ahí a que haya duplicados. Hay que basarse en MRN y limpiar en base a patient_id
*/


-- 3. COMPLETENESS: nulos y vacios (TRIM atrapa los campos de solo espacios).


SELECT
    patient_id, mrn
FROM
    HC_RAW.EHR.RAW_PATIENTS
WHERE
    mrn IS NULL OR NOT REGEXP_LIKE(mrn, 'MRN[0-9]{8}');


-- No hay valores nulos o con error de formato en MRN



SELECT
    COUNT_IF(mrn IS NULL or TRIM(mrn) = '') AS mrn_missing,
    COUNT_IF(patient_id IS NULL OR TRIM(patient_id) = '') as patient_id_missing,
    COUNT_IF(DOB IS NULL OR TRIM(DOB) = '') as dob_missing,
    COUNT_IF(sex IS NULL or TRIM(sex) = '') AS sex_missing,
    COUNT_IF(address_state IS NULL OR TRIM(address_state) = '') AS address_state_missing,
    COUNT_IF(zip IS NULL OR TRIM(zip) = '') AS zip_missing,
    COUNT_IF(phone IS NULL or TRIM(phone) = '') AS phone_missing,
    COUNT_IF(email IS NULL or TRIM(email) = '') AS email_missing,
    COUNT_IF(primary_payer IS NULL OR TRIM(primary_payer) = '') AS primary_payer_missing
FROM
    HC_RAW.EHR.RAW_PATIENTS;
    

SELECT * FROM HC_RAW.EHR.RAW_PATIENTS WHERE sex IS NULL OR TRIM(sex) = '';

SELECT * FROM HC_RAW.EHR.RAW_PATIENTS WHERE zip IS NULL OR TRIM(zip) = '';


SELECT * FROM HC_RAW.EHR.RAW_PATIENTS WHERE phone IS NULL AND email IS NULL;

/*
Se cuenta con varios registros con campos vacíos.

20 registros que no cuentan con DOB
11 registros que no indican el sexo del paciente
41 registros con código ZIP faltante
456 registros con número de teléfono faltante
665 registros con email faltante
CRÍTICO: existen 126 registros con valores faltantes tanto en phone como en email, es decir, no se cuenta con ninguna vía de comunicación con el paciente.

*/


-- 4. VALIDITY:

SELECT
    patient_id, mrn
FROM
    HC_RAW.EHR.RAW_PATIENTS
WHERE
    mrn IS NULL OR NOT REGEXP_LIKE(mrn, 'MRN[0-9]{8}');


-- No hay valores nulos o con error de formato en MRN



SELECT DISTINCT(SEX) FROM HC_RAW.EHR.RAW_PATIENTS;

/*
11 valores distintos para esta columna (entre ellos NULL y Unknown que implicarían lo mismo)
*/

SELECT 
    UPPER(DISTINCT(address_state)) AS norm_state,
    

-- 5. DOMAIN: valores crudos vs. valores normalizados.
--    raw_variants > 1 significa que el mismo valor se escribe de varias formas.
SELECT UPPER(TRIM(address_state))       AS state_norm,
       COUNT(*)                         AS n,
       COUNT(DISTINCT address_state)    AS raw_variants
FROM HC_RAW.EHR.RAW_PATIENTS
GROUP BY 1
ORDER BY 2 DESC;

/*
address_state está limpio
*/


SELECT UPPER(TRIM(primary_payer))       AS payer_norm,
       COUNT(*)                         AS n,
       COUNT(DISTINCT primary_payer)    AS raw_variants
FROM HC_RAW.EHR.RAW_PATIENTS
GROUP BY 1
ORDER BY 2 DESC;

/*
Varios registros están escritos de 2 maneras distintas
Existe además BLUE CROSS BLUE SHIELD Y BLUECROSS BLUESHIELD (misma empresa escrita de dos maneras distintas)
*/


SELECT * FROM HC_RAW.EHR.RAW_PATIENTS WHERE email NOT LIKE '%@%';

/*
No hay registros de email que no tengan el siguiente formato algo@algo
*/


SELECT phone FROM HC_RAW.EHR.RAW_PATIENTS LIMIT 50;


/*
Diferentes convenciones para los números telefónicos. Definir y unificar
*/


SELECT DOB FROM HC_RAW.EHR.RAW_PATIENTS LIMIT 50;
SELECT DOB FROM HC_RAW.EHR.RAW_PATIENTS WHERE DOB IS NULL LIMIT 1;
/*
Inconsistencias en el formato de fechas: YYYY/MM/DD, YYYY-MM-DD, MM/DD/YYYY, DD-M-YYYY, MM/DD/YYYY
Incluso casos que no se puede descifrar si es MM/DD o DD/MM (por regla general tomaría MM/DD siendo que así escriben en USA, pero no es 100% correcto hacer estas asunciones)
*/