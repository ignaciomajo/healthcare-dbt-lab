-- =============================================================================================
-- 04_migrate_raw_claims.sql
-- Corrije la estructura de la tabla RAW_CLAIMS por modificación en la estructura del archivo de origen.
-- Se ejecuta con: LOADER (tiene ALTER TABLE en RAW).
-- =============================================================================================


USE ROLE LOADER;
USE SECONDARY ROLES NONE;



ALTER TABLE HC_RAW.BILLING.RAW_CLAIMS
  ADD COLUMN IF NOT EXISTS denial_reason_code VARCHAR(255) BEFORE updated_at;
