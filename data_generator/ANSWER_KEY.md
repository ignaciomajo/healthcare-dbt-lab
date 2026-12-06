# ANSWER KEY - defectos inyectados (seed=42)

> No abrir hasta terminar el profiling (Etapa 3). Los conteos son de ocurrencias inyectadas; tu profiling deberia acercarse.

## Filas por archivo

```json
{
  "batch_01": {
    "patients": 2090,
    "providers": 60,
    "encounters": 4354,
    "diagnoses_jsonl": 4106,
    "claims": 4273
  },
  "batch_02": {
    "patients": 125,
    "encounters": 3342,
    "diagnoses_jsonl": 3307,
    "claims": 3897
  }
}
```

## Defectos

| Defecto | Ocurrencias |
|---|---|
| batch_02 claims: SCHEMA DRIFT (columna nueva denial_reason_code + orden de columnas distinto) | 1 |
| batch_02 claims: replay de filas ya enviadas (idempotencia) | 25 |
| batch_02 claims: transicion de estado APPEALED -> DENIED | 30 |
| batch_02 claims: transicion de estado APPEALED -> PAID | 24 |
| batch_02 claims: transicion de estado DENIED -> APPEALED | 123 |
| batch_02 claims: transicion de estado PAID -> VOID | 36 |
| batch_02 claims: transicion de estado PENDING -> DENIED | 149 |
| batch_02 claims: transicion de estado PENDING -> PAID | 392 |
| batch_02 claims: transicion de estado SUBMITTED -> DENIED | 87 |
| batch_02 claims: transicion de estado SUBMITTED -> PAID | 276 |
| batch_02 diagnoses: correccion tardia de diagnosticos de encounters viejos | 40 |
| batch_02 encounters: CLOSED -> CANCELLED (reversion de estado) | 39 |
| batch_02 encounters: cambio de estado OPEN -> CLOSED | 16 |
| batch_02 encounters: replay de filas ya enviadas (idempotencia) | 20 |
| batch_02 patients: cambio de domicilio (candidato SCD2) | 43 |
| batch_02 patients: cambio de payer (candidato SCD2) | 37 |
| batch_02 patients: replay de filas ya enviadas en batch_01 (idempotencia) | 15 |
| claims.allowed_amount: nulo en claims pendientes | 2747 |
| claims.amounts: con '$' y separador de miles | 5435 |
| claims.amounts: negativos con parentesis (contable) | 1 |
| claims.claim_status: variantes (Paid/PD/DEN/PEND/espacios) | 5208 |
| claims.cpt_code: 4 digitos / truncado | 149 |
| claims.cpt_code: nulo | 180 |
| claims.service_date: formato MM/DD/YYYY | 1145 |
| claims: 2 claim_id distintos para el mismo encounter (resubmission) | 204 |
| claims: filas duplicadas exactas | 60 |
| diagnoses.code: coma en vez de punto | 79 |
| diagnoses.code: espacios alrededor | 225 |
| diagnoses.code: invalido (ZZ99.9) o nulo | 128 |
| diagnoses.code: minusculas | 350 |
| diagnoses.code: prefijo 'ICD10:' | 149 |
| diagnoses.code: sin punto (E119) | 296 |
| diagnoses: 2 diagnosticos PRIMARY / seq duplicado en el mismo encounter | 91 |
| diagnoses: array de diagnosticos NULL | 93 |
| diagnoses: encounter re-extraido (2 versiones, distinto extracted_at) | 40 |
| diagnoses: encounter sin ningun registro de diagnostico | 75 |
| encounters.admit/discharge_ts: formato MM/DD/YYYY HH:MM | 2947 |
| encounters.admit/discharge_ts: formato YYYYMMDD (sin hora) | 703 |
| encounters.encounter_type: variantes (Outpatient/Emergency/Inpatient/espacios) | 3829 |
| encounters.patient_id: huerfano (no existe en patients) | 75 |
| encounters.status: variantes de casing / 'canceled' | 3865 |
| encounters: IP CLOSED sin discharge_ts (nulo critico) | 9 |
| encounters: discharge_ts < admit_ts | 62 |
| encounters: filas duplicadas exactas | 85 |
| patients.dob: NULL / placeholder 1900-01-01 / futuro | 46 |
| patients.dob: formato DD-Mon-YYYY | 161 |
| patients.dob: formato MM/DD/YYYY | 517 |
| patients.name: casing/espacios inconsistentes | 87 |
| patients.sex: valores no canonicos (Male/female/Unknown/vacio) | 598 |
| patients.zip: ZIP+4 | 217 |
| patients.zip: perdio el cero inicial (4 digitos) | 24 |
| patients.zip: vacio | 41 |
| patients: duplicados 'MPI' (misma persona, distinto patient_id) | 50 |
| patients: filas duplicadas con mismo patient_id (exactas) | 40 |
| providers.npi: 9 digitos (invalido) | 3 |
| providers.npi: NPI duplicado entre 2 providers | 1 |
| providers.specialty: casing/espacios | 6 |
