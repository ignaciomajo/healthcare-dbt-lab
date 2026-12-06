-- =========================================================================
-- Grants
-- 04_grants.sql 
-- Se ejecuta con: SECURITYADMIN.
-- Definición de accesos necesarios para cada rol funcional del proyecto.
-- =========================================================================

--- ===== LOADER =====

-- Acceso al warehouse
GRANT USAGE ON WAREHOUSE WH_LOADER                     TO ROLE LOADER;

-- Acceso a la base de datos y esquemas de capa RAW
GRANT USAGE ON DATABASE HC_RAW                         TO ROLE LOADER;


GRANT USAGE ON SCHEMA   HC_RAW.EHR                     TO ROLE LOADER;
GRANT USAGE ON SCHEMA   HC_RAW.Billing                 TO ROLE LOADER;


-- Acceso de lectura a las tablas de capa RAW. (Se hace por esquema)
GRANT SELECT ON ALL    TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que existen hoy
GRANT SELECT ON ALL    TABLES IN SCHEMA HC_RAW.Billing TO ROLE LOADER;  


GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.Billing TO ROLE LOADER;  


-- Acceso de escritura a las tablas de capa RAW. (Se hace por esquema)    
GRANT INSERT ON ALL    TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que existen hoy
GRANT INSERT ON ALL    TABLES IN SCHEMA HC_RAW.Billing TO ROLE LOADER;  


GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR     TO ROLE LOADER;  -- las que se creen mañana
GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_RAW.Billing TO ROLE LOADER; 


-- ===== TRANSFORMER=====

-- Acceso al warehouse
GRANT USAGE ON WAREHOUSE WH_TRANSFORMER                     TO ROLE TRANSFORMER;

-- Acceso a la base de datos y esquemas

-- RAW
GRANT USAGE ON DATABASE HC_RAW                           TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_RAW.EHR                       TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_RAW.Billing                   TO ROLE TRANSFORMER;

-- DEV
GRANT USAGE ON DATABASE HC_DEV                           TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_DEV.EHR                       TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA HC_DEV.Billing                     TO ROLE TRANSFORMER;

-- PROD
GRANT USAGE ON DATABASE HC_PROD                          TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA   HC_PROD.EHR                      TO ROLE TRANSFORMER;
GRANT USAGE ON SCHEMA HC_PROD.Billing                    TO ROLE TRANSFORMER;


-- Acceso de lectura a las tablas de capa RAW.
GRANT SELECT ON ALL TABLES IN SCHEMA HC_RAW.EHR          TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT SELECT ON ALL TABLES IN SCHEMA HC_RAW.Billing      TO ROLE TRANSFORMER;  

GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.EHR       TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_RAW.Billing   TO ROLE TRANSFORMER;  


-- Acceso de lectura a las tablas de capa DEV. 
GRANT SELECT ON ALL TABLES IN SCHEMA HC_DEV.EHR          TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT SELECT ON ALL TABLES IN SCHEMA HC_DEV.Billing      TO ROLE TRANSFORMER; 

GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_DEV.EHR       TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_DEV.Billing   TO ROLE TRANSFORMER;  

-- Acceso de escritura a las tablas de capa DEV. 
GRANT INSERT ON ALL TABLES IN SCHEMA HC_DEV.EHR          TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT INSERT ON ALL TABLES IN SCHEMA HC_DEV.Billing      TO ROLE TRANSFORMER;  

GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_DEV.EHR       TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_DEV.Billing   TO ROLE TRANSFORMER;  

-- Acceso de lectura a las tablas de capa PROD. 
GRANT SELECT ON ALL TABLES IN SCHEMA HC_PROD.EHR         TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT SELECT ON ALL TABLES IN SCHEMA HC_PROD.Billing     TO ROLE TRANSFORMER; 

GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_PROD.EHR      TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_PROD.Billing  TO ROLE TRANSFORMER;  

-- Acceso de escritura a las tablas de capa PROD. 
GRANT INSERT ON ALL TABLES IN SCHEMA HC_PROD.EHR         TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT INSERT ON ALL TABLES IN SCHEMA HC_PROD.Billing     TO ROLE TRANSFORMER;  

GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_PROD.EHR      TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT INSERT ON FUTURE TABLES IN SCHEMA HC_PROD.Billing  TO ROLE TRANSFORMER;  












GRANT USAGE  ON DATABASE HC_DEMO                      TO ROLE TRANSFORMER;
GRANT USAGE  ON SCHEMA   HC_DEMO.EHR                  TO ROLE TRANSFORMER;
GRANT SELECT ON ALL    TABLES IN SCHEMA HC_DEMO.EHR   TO ROLE TRANSFORMER;  -- las que existen hoy
GRANT SELECT ON FUTURE TABLES IN SCHEMA HC_DEMO.EHR   TO ROLE TRANSFORMER;  -- las que se creen mañana
GRANT USAGE  ON WAREHOUSE WH_DEMO                     TO ROLE TRANSFORMER;