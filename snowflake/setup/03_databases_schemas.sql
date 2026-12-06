-- =======================================================================================
-- CREACIÓN DE BASES DE DATOS Y ESQUEMAS
-- 03_databases_schemas.sql
-- Se ejecuta con: SYSADMIN.
-- Creación de bases de datos y esquemas destinados para las distintas tareas del proyecto
-- =======================================================================================


-- ===== RAW =====

CREATE DATABASE IF NOT EXISTS HC_RAW
  COMMENT = 'Capa RAW. Contiene los datos tal como llegan desde la fuente.';

CREATE SCHEMA IF NOT EXISTS HC_RAW.EHR
  COMMENT = 'Esquema para datos de la fuente EHR. Contiene tablas con los datos tal como llegan desde la fuente.';

CREATE SCHEMA IF NOT EXISTS HC_RAW.Billing 
  COMMENT = 'Esquema para datos de la fuente Billing. Contiene tablas con los datos tal como llegan desde la fuente.';


-- ===== DEV =====
CREATE DATABASE IF NOT EXISTS HC_DEV
  COMMENT = 'Capa DEV. Contiene los datos transformados y listos para ser consumidos por reporting.';



-- ===== STAGE (PROD) ====

CREATE DATABASE IF NOT EXISTS HC_PROD
  COMMENT = 'Capa PROD. Contiene los datos listos para ser consumidos por reporting.';