-- =================================================
-- 05_load_batch_02.sql
-- Carga de archivos del batch 02 en capa RAW
-- Se ejecuta con: LOADER (tiene COPY INTO en RAW).
-- =================================================





-- LOADER crea los objetos (es su dueño. Es parte del ownership model.)
USE ROLE LOADER;
USE SECONDARY ROLES NONE;

USE WAREHOUSE WH_LOADER;


-- ==============================================================
-- EHR: carga de archivos CSV (patients, providers, encounters)
-- ==============================================================


-- ===== Patients ======
-- patient_id, mrn,first_name, last_name, dob, sex, address_state, zip, phone, email, primary_payer, created_at, updated_at

COPY INTO HC_RAW.EHR.RAW_PATIENTS ( 
  patient_id,
  mrn,
  first_name,
  last_name,
  dob,
  sex,
  address_state,
  zip,
  phone,
  email,
  primary_payer,
  created_at,
  updated_at,
  _source_file,
  _source_row_number
)
  FROM (
    SELECT $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, METADATA$FILENAME, METADATA$FILE_ROW_NUMBER
    FROM
    @HC_RAW.EHR.STG_EHR_LANDING/batch_02/
  )
  PATTERN = '.*patients_.*[.]csv'  -- solo archivos CSV
  FILE_FORMAT = (FORMAT_NAME = HC_RAW.EHR.FF_CSV_COMMA)
  ON_ERROR = 'ABORT_STATEMENT'
;



-- ===== Encounters ======
-- encounter_id,patient_id,provider_id,encounter_type,admit_ts,discharge_ts,status,updated_at

COPY INTO HC_RAW.EHR.RAW_ENCOUNTERS ( 
  encounter_id,
  patient_id,
  provider_id,
  encounter_type,
  admit_ts,
  discharge_ts,
  status,
  updated_at,
  _source_file,
  _source_row_number
)
  FROM (
    SELECT $1, $2, $3, $4, $5, $6, $7, $8, METADATA$FILENAME, METADATA$FILE_ROW_NUMBER
    FROM
    @HC_RAW.EHR.STG_EHR_LANDING/batch_02/
  )
  PATTERN = '.*encounters_.*[.]csv'  -- solo archivos CSV
  FILE_FORMAT = (FORMAT_NAME = HC_RAW.EHR.FF_CSV_COMMA)
  ON_ERROR = 'ABORT_STATEMENT'
;



-- ========================================
-- EHR: carga de archivos JSON (diagnoses)
-- ========================================

COPY INTO HC_RAW.EHR.RAW_DIAGNOSES ( 
  raw_json,
  _source_file,
  _source_row_number
)
  FROM (
    SELECT $1, METADATA$FILENAME, METADATA$FILE_ROW_NUMBER
    FROM
    @HC_RAW.EHR.STG_EHR_LANDING/batch_02/
  )
  PATTERN = '.*diagnoses_.*[.]jsonl'  -- solo archivos JSON
  FILE_FORMAT = (FORMAT_NAME = HC_RAW.EHR.FF_JSON)
  ON_ERROR = 'ABORT_STATEMENT'
;



-- =======================================
-- BILLING: carga de archivos PSV (claims)  #### NUEVA ESTRUCTURA ####
-- =======================================


-- ===== Claims =====
-- Estructura anterior
-- claim_id|encounter_id|patient_id|payer|cpt_code|service_date|submitted_date|billed_amount|allowed_amount
-- paid_amount|claim_status|updated_at


-- Nuva Estructura (agregada denial_reason_code)
-- claim_id|encounter_id|patient_id|claim_status|payer|cpt_code|service_date|submitted_date|billed_amount|allowed_amount|
-- paid_amount|denial_reason_code|updated_at

COPY INTO HC_RAW.BILLING.RAW_CLAIMS ( 
  claim_id,
  encounter_id,
  patient_id,
  payer,
  cpt_code,
  service_date,
  submitted_date,
  billed_amount,
  allowed_amount,
  paid_amount,
  claim_status,
  updated_at,
  denial_reason_code,
  _source_file,
  _source_row_number
)
  FROM (
    SELECT $1, $2, $3, $5, $6, $7, $8, $9, $10, $11, $4, $13, $12, METADATA$FILENAME, METADATA$FILE_ROW_NUMBER
    FROM
    @HC_RAW.BILLING.STG_BILLING_LANDING/batch_02/
  )
  PATTERN = '.*claims_.*[.]psv'  -- solo archivos PSV
  FILE_FORMAT = (FORMAT_NAME = HC_RAW.BILLING.FF_CSV_PIPE)
  ON_ERROR = 'ABORT_STATEMENT'
;


























