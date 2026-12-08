-- =====================================================================
-- 01_profile_providers.sql
-- Profiling de HC_RAW.EHR.RAW_PROVIDERS. Solo lectura.
-- Se ejecuta con: TRANSFORMER (perfila quien transforma, no quien carga).
-- =====================================================================

USE ROLE TRANSFORMER;
USE SECONDARY ROLES NONE;
USE WAREHOUSE WH_TRANSFORMER;



SELECT * FROM HC_RAW.EHR.RAW_PROVIDERS LIMIT 1;


-- 1. GRAIN: filas totales vs. claves distintas.
--    Si rows_total > distinct_provider_id, hay duplicados o versiones.
SELECT COUNT(*)                    AS rows_total,
       COUNT(DISTINCT provider_id) AS distinct_provider_id,
       COUNT(DISTINCT npi)         AS distinct_npi
FROM HC_RAW.EHR.RAW_PROVIDERS;




-- 2. COMPLETENESS: nulos y vacios (TRIM atrapa los campos de solo espacios).
SELECT COUNT_IF(npi IS NULL OR TRIM(npi) = '') AS npi_missing,
       COUNT_IF(specialty IS NULL OR TRIM(specialty) = '') AS specialty_missing
FROM HC_RAW.EHR.RAW_PROVIDERS;




-- 3. VALIDITY: un NPI valido tiene exactamente 10 digitos.
--    REGEXP_LIKE exige que coincida todo el valor. El IS NULL va aparte
--    porque NOT REGEXP_LIKE(NULL) es NULL y la fila se perderia.
SELECT provider_id, npi
FROM HC_RAW.EHR.RAW_PROVIDERS
WHERE npi IS NULL OR NOT REGEXP_LIKE(npi, '[0-9]{10}');



-- 4. DOMAIN: valores crudos vs. valores normalizados.
--    raw_variants > 1 significa que el mismo valor se escribe de varias formas.
SELECT UPPER(TRIM(specialty))       AS specialty_norm,
       COUNT(*)                     AS n,
       COUNT(DISTINCT specialty)    AS raw_variants
FROM HC_RAW.EHR.RAW_PROVIDERS
GROUP BY 1
ORDER BY 2 DESC;


SELECT * FROM HC_RAW.EHR.RAW_PROVIDERS WHERE provider_id IN (SELECT provider_id FROM HC_RAW.EHR.RAW_PROVIDERS WHERE UPPER(specialty) = 'FAMILY MEDICINE');



-- 5. UNIQUENESS: duplicados sobre una clave candidata (NPI).
SELECT npi, COUNT(*) AS n, LISTAGG(provider_id, ', ') AS provider_ids
FROM HC_RAW.EHR.RAW_PROVIDERS
GROUP BY npi
HAVING COUNT(*) > 1;


SELECT * FROM HC_RAW.EHR.RAW_PROVIDERS WHERE provider_id IN ('PRV0011', 'PRV0012');