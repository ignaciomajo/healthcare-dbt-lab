-- =======================================================================================
-- CREACIÓN DE BASES DE DATOS Y ESQUEMAS
-- 03_databases_schemas.sql
-- Se ejecuta con: SYSADMIN.
-- Creación de bases de datos y esquemas destinados para las distintas tareas del proyecto
-- =======================================================================================

USE ROLE SYSADMIN;

-- ===== RAW =====

CREATE DATABASE IF NOT EXISTS HC_RAW
  COMMENT = 'Capa RAW. Contiene los datos tal como llegan desde la fuente.';

CREATE SCHEMA IF NOT EXISTS HC_RAW.EHR
  COMMENT = 'Esquema para datos de la fuente EHR. Contiene tablas con los datos tal como llegan desde la fuente.';

CREATE SCHEMA IF NOT EXISTS HC_RAW.BILLING 
  COMMENT = 'Esquema para datos de la fuente BILLING. Contiene tablas con los datos tal como llegan desde la fuente.';

CREATE SCHEMA IF NOT EXISTS HC_RAW.META
    COMMENT = 'Esquema para metadatos de ingesta. Contiene tablas con información de control de los procesos de ingesta.';

-- ===== DEV =====

CREATE DATABASE IF NOT EXISTS HC_DEV
  COMMENT = 'Capa DEV. Contiene los datos transformados y listos para ser consumidos por reporting.';

CREATE SCHEMA IF NOT EXISTS HC_DEV.DBT_USER
  COMMENT = 'Esquema para datos de procesos de limpieza y transformación.';


-- ===== PROD ====

CREATE DATABASE IF NOT EXISTS HC_PROD
  COMMENT = 'Capa PROD. Contiene los datos listos para ser consumidos por reporting.';

CREATE SCHEMA IF NOT EXISTS HC_PROD.STAGING
  COMMENT: 'Esquema para datos en fase de staging.'

CREATE SCHEMA IF NOT EXISTS HC_PROD.INTERMEDIATE 
  COMMENT = 'Esquema para datos intermedios productivos.';

CREATE SCHEMA IF NOT EXISTS HC_PROD.MARTS
  COMMENT = 'Esquema para datos finales productivos. Contiene tablas con los datos listos para ser consumidos por reporting.';

CREATE SCHEMA IF NOT EXISTS HC_PROD.SNAPSHOTS
  COMMENT = 'Esquema para tablas de snapshots productivos.';