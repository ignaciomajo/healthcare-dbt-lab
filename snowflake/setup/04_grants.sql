-- =========================================================================
-- Grants
-- 04_grants.sql 
-- Se ejecuta con: SECURITYADMIN.
-- Definición de accesos necesarios para cada rol funcional del proyecto.
-- =========================================================================

USE ROLE SECURITYADMIN;

--- ===== LOADER =====

-- Acceso al warehouse
GRANT USAGE ON WAREHOUSE WH_LOADER                     TO ROLE LOADER;

-- Acceso a la base de datos y esquemas de capa RAW
GRANT USAGE ON DATABASE HC_RAW                         TO ROLE LOADER;


GRANT USAGE ON SCHEMA   HC_RAW.EHR                     TO ROLE LOADER;
GRANT USAGE ON SCHEMA   HC_RAW.BILLING                 TO ROLE LOADER;


-- Acceso de lectura a las tablas de capa RAW. (Se hace por esquema)
GRANT SELECT ON ALL    TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que existen hoy
GRANT SELECT ON ALL    TABLES IN SCHEMA HC_RAW.BILLING TO ROLE LOADER;  


GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.BILLING TO ROLE LOADER;  


-- Acceso de escritura a las tablas de capa RAW. (Se hace por esquema)    
GRANT INSERT ON ALL    TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que existen hoy
GRANT INSERT ON ALL    TABLES IN SCHEMA HC_RAW.BILLING TO ROLE LOADER;  


GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que se creen mañana
GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_RAW.BILLING TO ROLE LOADER; 

-- Creación de objetos en capa RAW.
GRANT CREATE TABLE, CREATE STAGE, CREATE FILE FORMAT ON SCHEMA HC_RAW.EHR TO ROLE LOADER;
GRANT CREATE TABLE, CREATE STAGE, CREATE FILE FORMAT ON SCHEMA HC_RAW.BILLING TO ROLE LOADER;
GRANT CREATE TABLE ON SCHEMA HC_RAW.META TO ROLE LOADER;




-- ===== TRANSFORMER =====

-- Acceso al warehouse
GRANT USAGE ON WAREHOUSE WH_TRANSFORMER                   TO ROLE TRANSFORMER;

-- Acceso a la base de datos y esquemas

-- RAW
GRANT USAGE ON DATABASE HC_RAW                            TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_RAW.EHR                        TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_RAW.BILLING                    TO ROLE TRANSFORMER;

-- DEV
GRANT USAGE ON DATABASE HC_DEV                            TO ROLE TRANSFORMER;


-- PROD
GRANT USAGE ON DATABASE HC_PROD                           TO ROLE TRANSFORMER;



-- Acceso de lectura a las tablas de capa RAW.
GRANT SELECT ON ALL TABLES IN SCHEMA HC_RAW.EHR           TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT SELECT ON ALL TABLES IN SCHEMA HC_RAW.BILLING       TO ROLE TRANSFORMER;  

GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR        TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.BILLING    TO ROLE TRANSFORMER;  


-- Acceso de creación de SCHEMAS en capa DEV. 
GRANT CREATE SCHEMA ON DATABASE HC_DEV                    TO ROLE TRANSFORMER;


-- Acceso de lectura a las tablas de capa PROD.
GRANT CREATE TABLE, CREATE VIEW ON SCHEMA HC_PROD.STAGING TO ROLE TRANSFORMER;




-- ===== REPORTER =====

-- Acceso al warehouse
GRANT USAGE ON WAREHOUSE WH_REPORTER                      TO ROLE REPORTER;

-- Acceso a la base de datos y esquemas de capa PROD
GRANT USAGE ON DATABASE HC_PROD                           TO ROLE REPORTER;

GRANT USAGE ON SCHEMA   HC_PROD.STAGING                   TO ROLE REPORTER;
GRANT USAGE ON SCHEMA   HC_PROD.INTERMEDIATE              TO ROLE REPORTER;
GRANT USAGE ON SCHEMA   HC_PROD.MARTS                     TO ROLE REPORTER;
GRANT USAGE ON SCHEMA   HC_PROD.SNAPSHOTS                 TO ROLE REPORTER;
