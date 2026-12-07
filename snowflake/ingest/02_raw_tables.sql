-- =====================================================================
-- 02_raw_tables.sql
-- Define las tablas RAW donde se almacenan los datos una vez cargados.
-- Se ejecuta con: LOADER (tiene CREATE TABLE en RAW).
-- =====================================================================

-- LOADER crea los objetos (es su dueño. Es parte del ownership model.)
USE ROLE LOADER;
USE SECONDARY ROLES NONE;

-- ==== EHR: tabla RAW de pacientes =====
-- patient_id, mrn,first_name, last_name, dob, sex, address_state, zip, phone, email, primary_payer, created_at, updated_at

CREATE TABLE IF NOT EXISTS HC_RAW.EHR.RAW_PATIENTS (
  patient_id VARCHAR(255),
  mrn VARCHAR(255),
  first_name VARCHAR(255),
  last_name VARCHAR(255),
  dob VARCHAR(255),
  sex VARCHAR(255),
  address_state VARCHAR(255),
  zip VARCHAR(255),
  phone VARCHAR(255),
  email VARCHAR(255),
  primary_payer VARCHAR(255),
  created_at VARCHAR(255),
  updated_at VARCHAR(255),
  _source_file VARCHAR(255), -- nombre del archivo original (para trazabilidad)
  _source_row_number NUMBER, -- numero de fila en el archivo original (para trazabilidad)
  _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()  -- fecha y hora de carga (para trazabilidad)
);




-- ==== EHR: tabla RAW de proveedores =====
-- provider_id, npi, provider_name, specialty, facility_name

CREATE TABLE IF NOT EXISTS HC_RAW.EHR.RAW_PROVIDERS (
  provider_id VARCHAR(255),
  npi VARCHAR(255),
  provider_name VARCHAR(255),
  specialty VARCHAR(255),
  facility_name VARCHAR(255),
  _source_file VARCHAR(255), -- nombre del archivo original (para trazabilidad)
  _source_row_number NUMBER, -- numero de fila en el archivo original (para trazabilidad)
  _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()  -- fecha y hora de carga (para trazabilidad)
);




-- ==== EHR: tabla RAW de citas =====
-- encounter_id,patient_id,provider_id,encounter_type,admit_ts,discharge_ts,status,updated_at

CREATE TABLE IF NOT EXISTS HC_RAW.EHR.RAW_ENCOUNTERS (
  encounter_id VARCHAR(255),
  patient_id VARCHAR(255),
  provider_id VARCHAR(255),
  encounter_type VARCHAR(255),
  admit_ts VARCHAR(255),
  discharge_ts VARCHAR(255),
  status VARCHAR(255),
  updated_at VARCHAR(255),
  _source_file VARCHAR(255), -- nombre del archivo original (para trazabilidad)
  _source_row_number NUMBER, -- numero de fila en el archivo original (para trazabilidad)
  _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()  -- fecha y hora de carga (para trazabilidad)
);





-- ==== EHR: tabla RAW de diagnósticos =====
CREATE TABLE IF NOT EXISTS HC_RAW.EHR.RAW_DIAGNOSES (
  raw_json VARIANT,
  _source_file VARCHAR(255), -- nombre del archivo original (para trazabilidad)
  _source_row_number NUMBER, -- numero de fila en el archivo original (para trazabilidad)
  _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()  -- fecha y hora de carga (para trazabilidad)
);




-- ==== BILLING: tabla RAW de solicitudes =====
-- claim_id|encounter_id|patient_id|payer|cpt_code|service_date|submitted_date|billed_amount|allowed_amount
-- paid_amount|claim_status|updated_at


CREATE TABLE IF NOT EXISTS HC_RAW.BILLING.RAW_CLAIMS (
  claim_id VARCHAR(255),
  encounter_id VARCHAR(255),
  patient_id VARCHAR(255),
  payer VARCHAR(255),
  cpt_code VARCHAR(255),
  service_date VARCHAR(255),
  submitted_date VARCHAR(255),
  billed_amount VARCHAR(255),
  allowed_amount VARCHAR(255),
  paid_amount VARCHAR(255),
  claim_status VARCHAR(255),
  updated_at VARCHAR(255),
  _source_file VARCHAR(255), -- nombre del archivo original (para trazabilidad)
  _source_row_number NUMBER, -- numero de fila en el archivo original (para trazabilidad)
  _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()  -- fecha y hora de carga (para trazabilidad)
);





LIST @HC_RAW.EHR.STG_EHR_LANDING;
LIST @HC_RAW.BILLING.STG_BILLING_LANDING;