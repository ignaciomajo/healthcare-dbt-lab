-- =========================================================================
-- WAREHOUSES
-- 02_warehouses.sql 
-- Se ejecuta con: SYSADMIN.
-- Creación de warehouses destinados para las distintas tareas del proyecto
-- =========================================================================


USE ROLE SYSADMIN;

-- ===== WH_LOADER =====
-- Warehouse destinado a procesos de ingesta. Usado por el rol LOADER.
CREATE WAREHOUSE IF NOT EXISTS WH_LOADER
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  STATEMENT_TIMEOUT_IN_SECONDS = 1800
  COMMENT = 'Warehouse para procesos de ingesta.';



-- ==== WH_TRANSFORMER =====
-- Warehouse destinado a procesos de transformación. Usado por el rol TRANSFORMER.
CREATE WAREHOUSE IF NOT EXISTS WH_TRANSFORMER
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  STATEMENT_TIMEOUT_IN_SECONDS = 1800
  COMMENT = 'Warehouse para procesos de transformación.';


-- === WH_REPORTER =====
-- Warehouse destinado a procesos de reporting. Usado por el rol REPORTER.
CREATE WAREHOUSE IF NOT EXISTS WH_REPORTER
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  STATEMENT_TIMEOUT_IN_SECONDS = 1800
  COMMENT = 'Warehouse para procesos de reporting.';




-- =========================
-- === RESOURCE MONITORS ===
-- =========================

-- Resource monitor para controlar el gasto de los warehouses. Se ejecuta con ACCOUNTADMIN.

USE ROLE ACCOUNTADMIN;

-- ===== RM_WAREHOUSES =====
CREATE RESOURCE MONITOR IF NOT EXISTS RM_WAREHOUSES
  WITH CREDIT_QUOTA = 20 FREQUENCY = MONTHLY START_TIMESTAMP = IMMEDIATELY
  TRIGGERS ON 75 PERCENT DO NOTIFY
           ON 90 PERCENT DO NOTIFY
           ON 100 PERCENT DO SUSPEND;


-- ACTIVACIÓN DEL RESOURCE MONITOR PARA LOS WAREHOUSES
ALTER ACCOUNT SET RESOURCE_MONITOR = RM_WAREHOUSES;