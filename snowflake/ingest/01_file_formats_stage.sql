-- =====================================================================
-- 01_file_formats_stages.sql
-- Define COMO se leen los archivos (file formats) y DONDE aterrizan (stages).
-- Se ejecuta con: LOADER (tiene CREATE FILE FORMAT / CREATE STAGE en RAW).
-- =====================================================================

-- LOADER crea los objetos (es su dueño. Es parte del ownership model.)
USE ROLE LOADER;
USE SECONDARY ROLES NONE;


-- ===== EHR: CSV separado por comas =====
CREATE FILE FORMAT IF NOT EXISTS HC_RAW.EHR.FF_CSV_COMMA
  TYPE = CSV                                -- formato de texto delimitado
  FIELD_DELIMITER = ','                     -- separador de columnas
  SKIP_HEADER = 1                           -- la primera linea es el header, no es dato
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'        -- soporta valores entre comillas, ej. "Smith, John"
  TRIM_SPACE = FALSE                        -- NO limpiar espacios: los defectos se corrigen en staging
  EMPTY_FIELD_AS_NULL = TRUE                -- campo vacio -> NULL
  ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE     -- si el archivo tiene otro nro de columnas, que falle ruidosamente
  COMMENT = 'CSV con coma, header en la primera linea. Capa RAW: sin limpieza.';

-- STAGE: carpeta interna donde se suben los archivos.
CREATE STAGE IF NOT EXISTS HC_RAW.EHR.STG_EHR_LANDING
  DIRECTORY = (ENABLE = TRUE)               -- permite listar los archivos con SQL
  COMMENT = 'Landing de archivos del EHR. Un subdirectorio por batch.';


-- ===== EHR: JSON =====

CREATE FILE FORMAT IF NOT EXISTS HC_RAW.EHR.FF_JSON
  TYPE = JSON
  STRIP_OUTER_ARRAY = FALSE
  STRIP_NULL_VALUES = FALSE
  TRIM_SPACE = FALSE
  COMMENT = 'JSON. Capa RAW: sin limpieza.';




-- ===== BILLING: CSV separado por pipes (|) =====
CREATE FILE FORMAT IF NOT EXISTS HC_RAW.BILLING.FF_CSV_PIPE
  TYPE = CSV                                -- formato de texto delimitado
  FIELD_DELIMITER = '|'                     -- separador de columnas
  SKIP_HEADER = 1                           -- la primera linea es el header, no es dato
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'        -- soporta valores entre comillas, ej. "Smith, John"
  TRIM_SPACE = FALSE                        -- NO limpiar espacios: los defectos se corrigen en staging
  EMPTY_FIELD_AS_NULL = TRUE                -- campo vacio -> NULL
  ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE     -- si el archivo tiene otro nro de columnas, que falle ruidosamente
  COMMENT = 'CSV con pipe, header en la primera linea. Capa RAW: sin limpieza.';


-- STAGE: carpeta interna donde se suben los archivos.
CREATE STAGE IF NOT EXISTS HC_RAW.BILLING.STG_BILLING_LANDING
  DIRECTORY = (ENABLE = TRUE)               -- permite listar los archivos con SQL
  COMMENT = 'Landing de archivos de BILLING. Un subdirectorio por batch.';




-- Validacion: que existan los objetos.
SHOW FILE FORMATS IN SCHEMA HC_RAW.EHR;
SHOW STAGES IN SCHEMA HC_RAW.EHR;


SHOW FILE FORMATS IN SCHEMA HC_RAW.BILLING;
SHOW STAGES IN SCHEMA HC_RAW.BILLING;