#!/usr/bin/env python3
"""
Generador de datos sinteticos de salud (US healthcare) con defectos realistas.

Produce 2 batches "landing" (como si vinieran de un EHR + sistema de billing):
  batch_01 -> extract 2025-10-01  (carga inicial / backfill)
  batch_02 -> extract 2025-10-08  (carga incremental: cambios de estado, replays, schema drift)

Uso:
    python data_generator/generate_data.py --out data/landing --seed 42

Solo libreria estandar. Los datos son 100% ficticios (no hay PHI real).
Genera ademas data_generator/ANSWER_KEY.md con el inventario de defectos inyectados:
NO LO ABRAS hasta terminar el profiling de la Etapa 3 -- la gracia es que los descubras vos.
"""
import argparse
import csv
import json
import os
import random
from collections import Counter
from datetime import date, datetime, timedelta

ap = argparse.ArgumentParser()
ap.add_argument("--out", default="data/landing")
ap.add_argument("--seed", type=int, default=42)
ap.add_argument("--patients", type=int, default=2000)
args = ap.parse_args()

R = random.Random(args.seed)
KEY = Counter()  # inventario de defectos inyectados

B1_DATE, B2_DATE = date(2025, 10, 1), date(2025, 10, 8)
START = date(2025, 1, 1)

FIRST = ["James", "Mary", "Robert", "Patricia", "John", "Jennifer", "Michael", "Linda", "David", "Elizabeth",
         "William", "Barbara", "Richard", "Susan", "Joseph", "Jessica", "Thomas", "Sarah", "Carlos", "Maria",
         "Luis", "Ana", "Wei", "Priya", "Ahmed", "Fatima", "Kevin", "Emily", "Daniel", "Olivia"]
LAST = ["Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller", "Davis", "Rodriguez", "Martinez",
        "Hernandez", "Lopez", "Gonzalez", "Wilson", "Anderson", "Thomas", "Taylor", "Moore", "Jackson", "Martin",
        "Lee", "Perez", "Thompson", "White", "Harris", "Sanchez", "Clark", "Ramirez", "Lewis", "Patel"]
GEO = [("MA", "02115"), ("MA", "01002"), ("NJ", "07030"), ("NY", "10001"), ("NY", "11201"), ("TX", "75001"),
       ("TX", "77002"), ("FL", "33101"), ("CA", "90001"), ("CA", "94103"), ("IL", "60601"), ("PA", "19104"),
       ("CT", "06103"), ("OH", "44101"), ("GA", "30301")]
PAYERS = {  # canonico -> variantes sucias
    "BCBS": ["BCBS", "Blue Cross Blue Shield", "BlueCross BlueShield", "bcbs"],
    "AETNA": ["Aetna", "AETNA", "Aetna Inc."],
    "UHC": ["UHC", "UnitedHealthcare", "United Healthcare", "UNITED HEALTHCARE"],
    "MEDICARE": ["Medicare", "MEDICARE", "CMS Medicare"],
    "MEDICAID": ["Medicaid", "MEDICAID", "State Medicaid"],
    "CIGNA": ["Cigna", "CIGNA", "Cigna Health"],
    "SELF": ["Self-Pay", "SELF PAY", "self pay"],
}
PAYER_W = [22, 12, 20, 18, 12, 10, 6]
ICD = [("E11.9", "Type 2 diabetes mellitus without complications"), ("I10", "Essential (primary) hypertension"),
       ("J18.9", "Pneumonia, unspecified organism"), ("N39.0", "Urinary tract infection, site not specified"),
       ("M54.50", "Low back pain, unspecified"), ("K21.9", "Gastro-esophageal reflux disease without esophagitis"),
       ("F32.9", "Major depressive disorder, single episode, unspecified"), ("J45.909", "Unspecified asthma, uncomplicated"),
       ("I50.9", "Heart failure, unspecified"), ("R07.9", "Chest pain, unspecified"),
       ("Z00.00", "Encounter for general adult medical exam"), ("E78.5", "Hyperlipidemia, unspecified"),
       ("A41.9", "Sepsis, unspecified organism"), ("N18.30", "Chronic kidney disease, stage 3 unspecified"),
       ("S72.001A", "Fracture of unspecified part of neck of right femur, initial encounter")]
CPT = ["99213", "99214", "99283", "99285", "99223", "99232", "93000", "71046", "80053", "36415"]
SPECIALTY = ["Internal Medicine", "Emergency Medicine", "Cardiology", "Family Medicine", "Orthopedics", "Hospitalist"]
FACILITIES = ["Boston General Hospital", "Hudson Valley Medical Center", "Lone Star Health", "Sunshine Clinic Network"]


def w(path, rows, header, delim=","):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", newline="", encoding="utf-8") as f:
        wr = csv.writer(f, delimiter=delim, quoting=csv.QUOTE_MINIMAL)
        wr.writerow(header)
        for r in rows:
            wr.writerow([("" if r.get(h) is None else r.get(h)) for h in header])


def ts(d):  # datetime -> string ISO
    return d.strftime("%Y-%m-%d %H:%M:%S")


# ---------------------------------------------------------------- patients
def dirty_dob(d):
    x = R.random()
    if x < 0.025:
        KEY["patients.dob: NULL / placeholder 1900-01-01 / futuro"] += 1
        return R.choice([None, "", "1900-01-01", "2031-05-14"])
    if x < 0.25:
        KEY["patients.dob: formato MM/DD/YYYY"] += 1
        return d.strftime("%m/%d/%Y")
    if x < 0.32:
        KEY["patients.dob: formato DD-Mon-YYYY"] += 1
        return d.strftime("%d-%b-%Y")
    return d.strftime("%Y-%m-%d")


def dirty_sex(s):
    pool = {"M": ["M"] * 8 + ["Male", "male", "m"], "F": ["F"] * 8 + ["Female", "female", "f"], "U": ["U", "Unknown", "", None]}
    v = R.choice(pool[s])
    if v not in ("M", "F"):
        KEY["patients.sex: valores no canonicos (Male/female/Unknown/vacio)"] += 1
    return v


def dirty_zip(z):
    x = R.random()
    if x < 0.03 and z.startswith("0"):
        KEY["patients.zip: perdio el cero inicial (4 digitos)"] += 1
        return str(int(z))
    if x < 0.10:
        KEY["patients.zip: ZIP+4"] += 1
        return f"{z}-{R.randint(1000, 9999)}"
    if x < 0.12:
        KEY["patients.zip: vacio"] += 1
        return ""
    return z


def dirty_phone():
    n = f"617555{R.randint(1000, 9999)}"
    return R.choice([f"({n[:3]}) {n[3:6]}-{n[6:]}", f"{n[:3]}-{n[3:6]}-{n[6:]}", n, f"+1 {n[:3]} {n[3:6]} {n[6:]}", None])


def make_patient(i):
    st, z = R.choice(GEO)
    sex = "U" if R.random() < 0.01 else R.choice(["M", "F"])
    age = int(abs(R.gauss(48, 22))) % 96
    dob = date(2025, 1, 1) - timedelta(days=age * 365 + R.randint(0, 364))
    fn, ln = R.choice(FIRST), R.choice(LAST)
    pk = R.choices(list(PAYERS), PAYER_W)[0]
    created = datetime.combine(START, datetime.min.time()) - timedelta(days=R.randint(10, 900))
    return {"pid": f"PT{i:06d}", "mrn": f"MRN{R.randint(10**7, 10**8 - 1)}", "fn": fn, "ln": ln, "dob": dob, "sex": sex,
            "state": st, "zip": z, "payer": pk, "created": created, "updated": created}


def render_patient(p, updated=None):
    fn, ln = p["fn"], p["ln"]
    if R.random() < 0.04:
        KEY["patients.name: casing/espacios inconsistentes"] += 1
        fn, ln = R.choice([(fn.upper(), ln.upper()), (fn.lower(), ln.lower()), (f" {fn} ", ln)])
    email = None if R.random() < 0.3 else f"{fn.strip().lower()}.{ln.lower()}{R.randint(1, 99)}@example.com"
    return {"patient_id": p["pid"], "mrn": p["mrn"], "first_name": fn, "last_name": ln, "dob": dirty_dob(p["dob"]),
            "sex": dirty_sex(p["sex"]), "address_state": p["state"], "zip": dirty_zip(p["zip"]),
            "phone": dirty_phone(), "email": email, "primary_payer": R.choice(PAYERS[p["payer"]]),
            "created_at": ts(p["created"]), "updated_at": ts(updated or p["created"])}


patients = [make_patient(i) for i in range(1, args.patients + 1)]
P_HDR = ["patient_id", "mrn", "first_name", "last_name", "dob", "sex", "address_state", "zip", "phone", "email",
         "primary_payer", "created_at", "updated_at"]
p_rows_b1 = [render_patient(p) for p in patients]

# duplicados "MPI": misma persona, 2 patient_id distintos (typo en nombre, mismo dob)
for p in R.sample(patients, int(len(patients) * 0.025)):
    dup = dict(p)
    dup["pid"] = f"PT{len(patients) + len(p_rows_b1) + R.randint(1, 99999):06d}"
    dup["fn"] = p["fn"][:-1] if len(p["fn"]) > 3 else p["fn"] + "e"
    dup["mrn"] = p["mrn"] if R.random() < 0.5 else f"MRN{R.randint(10**7, 10**8 - 1)}"
    KEY["patients: duplicados 'MPI' (misma persona, distinto patient_id)"] += 1
    p_rows_b1.append(render_patient(dup))
# duplicados exactos / versiones del mismo patient_id
for r in R.sample(p_rows_b1[:len(patients)], int(len(patients) * 0.02)):
    KEY["patients: filas duplicadas con mismo patient_id (exactas)"] += 1
    p_rows_b1.append(dict(r))
R.shuffle(p_rows_b1)

# ---------------------------------------------------------------- providers
providers = []
for i in range(1, 61):
    npi = str(R.randint(10**9, 10**10 - 1))
    providers.append({"provider_id": f"PRV{i:04d}", "npi": npi, "provider_name": f"Dr. {R.choice(FIRST)} {R.choice(LAST)}",
                      "specialty": R.choice(SPECIALTY), "facility_name": R.choice(FACILITIES)})
for r in R.sample(providers, 3):
    r["npi"] = r["npi"][:9]
    KEY["providers.npi: 9 digitos (invalido)"] += 1
providers[10]["npi"] = providers[11]["npi"]
KEY["providers.npi: NPI duplicado entre 2 providers"] += 1
for r in R.sample(providers, 6):
    r["specialty"] = R.choice([r["specialty"].upper(), r["specialty"].lower(), r["specialty"] + " "])
    KEY["providers.specialty: casing/espacios"] += 1

# ---------------------------------------------------------------- encounters
ENC = []  # verdad


def make_encounters(plist, d0, d1, start_idx):
    out, idx = [], start_idx
    for p in plist:
        for _ in range(R.choices([0, 1, 2, 3, 4, 6], [10, 30, 25, 18, 10, 7])[0]):
            idx += 1
            etype = R.choices(["OP", "ER", "IP"], [60, 20, 20])[0]
            admit = datetime.combine(d0 + timedelta(days=R.randint(0, (d1 - d0).days)), datetime.min.time()) + timedelta(
                hours=R.randint(6, 21), minutes=R.randint(0, 59))
            los = {"OP": 0, "ER": R.choice([0, 0, 1]), "IP": R.randint(2, 9)}[etype]
            dis = admit + timedelta(days=los, hours=R.randint(1, 5))
            out.append({"eid": f"ENC{idx:07d}", "pid": p["pid"], "prv": R.choice(providers)["provider_id"], "type": etype,
                        "admit": admit, "dis": dis, "status": "CLOSED", "dx_n": R.choices([1, 2, 3, 4], [35, 35, 20, 10])[0],
                        "updated": dis + timedelta(hours=R.randint(1, 30))})
    return out, idx


enc1, last_idx = make_encounters(patients, START, date(2025, 9, 30), 0)
for e in enc1:
    e["updated"] = min(e["updated"], datetime(2025, 9, 30, 23, 59))
# estados: algunos IP recientes quedan OPEN, algunos cancelados
for e in enc1:
    if e["type"] == "IP" and e["admit"].date() >= date(2025, 9, 24):
        e["status"], e["dis"] = "OPEN", None
        e["updated"] = e["admit"] + timedelta(hours=2)
    elif R.random() < 0.03:
        e["status"] = "CANCELLED"
        e["updated"] = e["admit"] + timedelta(hours=1)

E_HDR = ["encounter_id", "patient_id", "provider_id", "encounter_type", "admit_ts", "discharge_ts", "status", "updated_at"]
TYPE_V = {"OP": ["OP", "OP", "Outpatient", "outpatient "], "ER": ["ER", "ER", "Emergency", "emergency"], "IP": ["IP", "IP", "Inpatient", "inpatient"]}
STAT_V = {"OPEN": ["OPEN", "Open"], "CLOSED": ["CLOSED", "CLOSED", "closed", "Closed "], "CANCELLED": ["CANCELLED", "Cancelled", "canceled"]}


def dirty_ts(d):
    if d is None:
        return None
    x = R.random()
    if x < 0.20:
        KEY["encounters.admit/discharge_ts: formato MM/DD/YYYY HH:MM"] += 1
        return d.strftime("%m/%d/%Y %H:%M")
    if x < 0.25:
        KEY["encounters.admit/discharge_ts: formato YYYYMMDD (sin hora)"] += 1
        return d.strftime("%Y%m%d")
    return ts(d)


def render_enc(e, orphan_ok=True):
    pid = e["pid"]
    if orphan_ok and R.random() < 0.01:
        pid = f"PT9{R.randint(10000, 99999)}"
        KEY["encounters.patient_id: huerfano (no existe en patients)"] += 1
    et = R.choice(TYPE_V[e["type"]])
    if et not in ("OP", "ER", "IP"):
        KEY["encounters.encounter_type: variantes (Outpatient/Emergency/Inpatient/espacios)"] += 1
    st = R.choice(STAT_V[e["status"]])
    if st not in ("OPEN", "CLOSED", "CANCELLED"):
        KEY["encounters.status: variantes de casing / 'canceled'"] += 1
    dis = e["dis"]
    if e["status"] == "CLOSED" and e["type"] == "IP" and R.random() < 0.015:
        dis = None
        KEY["encounters: IP CLOSED sin discharge_ts (nulo critico)"] += 1
    elif dis is not None and R.random() < 0.01:
        dis = e["admit"] - timedelta(days=R.randint(1, 3))
        KEY["encounters: discharge_ts < admit_ts"] += 1
    return {"encounter_id": e["eid"], "patient_id": pid, "provider_id": e["prv"], "encounter_type": et,
            "admit_ts": dirty_ts(e["admit"]), "discharge_ts": dirty_ts(dis), "status": st, "updated_at": ts(e["updated"])}


e_rows_b1 = [render_enc(e) for e in enc1]
for r in R.sample(e_rows_b1, int(len(e_rows_b1) * 0.02)):
    e_rows_b1.append(dict(r))
    KEY["encounters: filas duplicadas exactas"] += 1
R.shuffle(e_rows_b1)

# ---------------------------------------------------------------- diagnoses (JSONL anidado)
def dirty_code(c):
    x = R.random()
    if x < 0.025:
        KEY["diagnoses.code: minusculas"] += 1
        return c.lower()
    if x < 0.045:
        KEY["diagnoses.code: sin punto (E119)"] += 1
        return c.replace(".", "")
    if x < 0.06:
        KEY["diagnoses.code: espacios alrededor"] += 1
        return f" {c} "
    if x < 0.07:
        KEY["diagnoses.code: prefijo 'ICD10:'"] += 1
        return f"ICD10:{c}"
    if x < 0.075:
        KEY["diagnoses.code: coma en vez de punto"] += 1
        return c.replace(".", ",")
    if x < 0.085:
        KEY["diagnoses.code: invalido (ZZ99.9) o nulo"] += 1
        return R.choice(["ZZ99.9", None, ""])
    return c


def dx_record(e, ext_dt, correct=False):
    codes = R.sample(ICD, e["dx_n"])
    dx = []
    for i, (c, d) in enumerate(codes, 1):
        dx.append({"seq": i, "code": dirty_code(c), "description": d, "poa": R.choice(["Y", "Y", "N", "U"]),
                   "dx_type": "PRIMARY" if i == 1 else "SECONDARY"})
    if len(dx) > 1 and R.random() < 0.02:
        dx[1]["seq"] = 1
        dx[1]["dx_type"] = "PRIMARY"
        KEY["diagnoses: 2 diagnosticos PRIMARY / seq duplicado en el mismo encounter"] += 1
    payload = {"diagnoses": dx}
    if R.random() < 0.012:
        payload = {"diagnoses": None}
        KEY["diagnoses: array de diagnosticos NULL"] += 1
    return {"encounter_id": e["eid"], "source_system": "EHR_A", "extracted_at": ts(ext_dt), "payload": payload}


dx_b1 = []
for e in enc1:
    if e["status"] == "CANCELLED":
        continue
    if R.random() < 0.015:
        KEY["diagnoses: encounter sin ningun registro de diagnostico"] += 1
        continue
    dx_b1.append(dx_record(e, datetime.combine(B1_DATE, datetime.min.time())))
for r in R.sample(dx_b1, 40):
    r2 = json.loads(json.dumps(r))
    r2["extracted_at"] = ts(datetime.combine(B1_DATE, datetime.min.time()) - timedelta(days=2))
    dx_b1.append(r2)
    KEY["diagnoses: encounter re-extraido (2 versiones, distinto extracted_at)"] += 1

# ---------------------------------------------------------------- claims
C_HDR_B1 = ["claim_id", "encounter_id", "patient_id", "payer", "cpt_code", "service_date", "submitted_date", "billed_amount",
            "allowed_amount", "paid_amount", "claim_status", "updated_at"]
STATUS_V = {"SUBMITTED": ["SUBMITTED", "Submitted"], "PENDING": ["PENDING", "Pending", "PEND"],
            "PAID": ["PAID", "Paid", "PD", "paid "], "DENIED": ["DENIED", "Denied", "DEN"], "APPEALED": ["APPEALED", "Appealed"],
            "VOID": ["VOID", "Voided"]}


def money(v, allow_dirty=True):
    if v is None:
        return None
    x = R.random()
    if not allow_dirty or x < 0.55:
        return f"{v:.2f}"
    if x < 0.80:
        KEY["claims.amounts: con '$' y separador de miles"] += 1
        return f"${v:,.2f}"
    if x < 0.95:
        return f"{v:,.2f}"
    if v < 0:
        KEY["claims.amounts: negativos con parentesis (contable)"] += 1
        return f"({abs(v):,.2f})"
    return f"{v:.2f}"


def dirty_cpt(c):
    x = R.random()
    if x < 0.02:
        KEY["claims.cpt_code: 4 digitos / truncado"] += 1
        return c[:4]
    if x < 0.04:
        KEY["claims.cpt_code: nulo"] += 1
        return None
    if x < 0.06:
        return f" {c}"
    return c


claim_seq = [0]
claims_truth = []


def new_claim(e, payer_key, svc_status):
    claim_seq[0] += 1
    base = {"OP": (120, 1500), "ER": (800, 6000), "IP": (8000, 60000)}[e["type"]]
    billed = round(R.uniform(*base), 2)
    allowed = round(billed * R.uniform(0.4, 0.7), 2)
    sub = e["admit"].date() + timedelta(days=R.randint(1, 10))
    c = {"cid": f"CLM{claim_seq[0]:07d}", "eid": e["eid"], "pid": e["pid"], "payer": payer_key, "cpt": R.choice(CPT),
         "svc": e["admit"].date(), "sub": sub, "billed": billed, "allowed": allowed, "status": svc_status,
         "upd": datetime.combine(sub, datetime.min.time()) + timedelta(days=R.randint(0, 20), hours=R.randint(1, 20))}
    c["paid"] = round(allowed * R.uniform(0.8, 1.0), 2) if svc_status == "PAID" else 0.0
    c["sub"] = min(c["sub"], date(2025, 9, 30))  # nada "del futuro" respecto del extract de batch_01
    c["upd"] = min(c["upd"], datetime(2025, 9, 30, 23, 0))
    return c


def render_claim(c, with_denial=False):
    payer = R.choice(PAYERS[c["payer"]])
    row = {"claim_id": c["cid"], "encounter_id": c["eid"], "patient_id": c["pid"], "payer": payer,
           "cpt_code": dirty_cpt(c["cpt"]), "service_date": c["svc"].strftime("%m/%d/%Y") if R.random() < 0.15 else c["svc"].isoformat(),
           "submitted_date": c["sub"].isoformat(), "billed_amount": money(c["billed"]),
           "allowed_amount": None if c["status"] in ("SUBMITTED", "PENDING") and R.random() < 0.6 else money(c["allowed"]),
           "paid_amount": money(c["paid"]), "claim_status": R.choice(STATUS_V[c["status"]]), "updated_at": ts(c["upd"])}
    if row["service_date"][2] == "/":
        KEY["claims.service_date: formato MM/DD/YYYY"] += 1
    if row["claim_status"] not in ("SUBMITTED", "PENDING", "PAID", "DENIED", "APPEALED", "VOID"):
        KEY["claims.claim_status: variantes (Paid/PD/DEN/PEND/espacios)"] += 1
    if row["allowed_amount"] is None:
        KEY["claims.allowed_amount: nulo en claims pendientes"] += 1
    if with_denial:
        row["denial_reason_code"] = R.choice(["CO-16", "CO-50", "CO-97", "PR-1", "CO-18"]) if c["status"] == "DENIED" else None
    return row


c_rows_b1, live_claims = [], []
for e in enc1:
    if e["status"] in ("CANCELLED", "OPEN") or e["admit"].date() > date(2025, 9, 20):
        continue
    pk = R.choices(list(PAYERS), PAYER_W)[0]
    st = R.choices(["SUBMITTED", "PENDING", "PAID", "DENIED", "APPEALED"], [15, 25, 45, 12, 3])[0]
    c = new_claim(e, pk, st)
    live_claims.append(c)
    c_rows_b1.append(render_claim(c))
    if R.random() < 0.05:  # reclamo duplicado con otro claim_id (resubmission)
        claim_seq[0] += 1
        c2 = dict(c, cid=f"CLM{claim_seq[0]:07d}")
        c_rows_b1.append(render_claim(c2))
        KEY["claims: 2 claim_id distintos para el mismo encounter (resubmission)"] += 1
for r in R.sample(c_rows_b1, 60):
    c_rows_b1.append(dict(r))
    KEY["claims: filas duplicadas exactas"] += 1
R.shuffle(c_rows_b1)

# ================================================================ BATCH 02
# ---- patients: nuevos + cambios (zip/estado/payer) + replays
new_pats = [make_patient(len(patients) + i) for i in range(1, 31)]
for p in new_pats:
    p["created"] = datetime(2025, 10, R.randint(1, 7), R.randint(8, 18))
    p["updated"] = p["created"]
p_rows_b2 = [render_patient(p, p["updated"]) for p in new_pats]
changed = R.sample(patients, 80)
for p in changed:
    if R.random() < 0.5:
        p["state"], p["zip"] = R.choice(GEO)
        KEY["batch_02 patients: cambio de domicilio (candidato SCD2)"] += 1
    else:
        p["payer"] = R.choices(list(PAYERS), PAYER_W)[0]
        KEY["batch_02 patients: cambio de payer (candidato SCD2)"] += 1
    p_rows_b2.append(render_patient(p, datetime(2025, 10, R.randint(2, 7), R.randint(8, 18))))
for r in R.sample(p_rows_b1, 15):
    p_rows_b2.append(dict(r))
    KEY["batch_02 patients: replay de filas ya enviadas en batch_01 (idempotencia)"] += 1

# ---- encounters: cierres de OPEN, nuevos
e_rows_b2 = []
for e in enc1:
    if e["status"] == "OPEN":
        if R.random() < 0.8:
            e["status"] = "CLOSED"
            e["dis"] = e["admit"] + timedelta(days=R.randint(2, 9))
            e["updated"] = datetime(2025, 10, R.randint(2, 7), R.randint(8, 20))
            e_rows_b2.append(render_enc(e, orphan_ok=False))
            KEY["batch_02 encounters: cambio de estado OPEN -> CLOSED"] += 1
    elif e["status"] == "CLOSED" and R.random() < 0.01:
        e["status"] = "CANCELLED"
        e["updated"] = datetime(2025, 10, R.randint(2, 7), R.randint(8, 20))
        e_rows_b2.append(render_enc(e, orphan_ok=False))
        KEY["batch_02 encounters: CLOSED -> CANCELLED (reversion de estado)"] += 1
enc2, last_idx = make_encounters(patients[:1500] + new_pats, date(2025, 10, 1), date(2025, 10, 7), last_idx)
for e in enc2:
    e["updated"] = (e["dis"] if e["dis"] else e["admit"]) + timedelta(hours=1)
    if e["type"] == "IP":
        e["status"], e["dis"] = "OPEN", None
    e_rows_b2.append(render_enc(e))
for r in R.sample(e_rows_b1, 20):
    e_rows_b2.append(dict(r))
    KEY["batch_02 encounters: replay de filas ya enviadas (idempotencia)"] += 1

# ---- diagnoses: nuevos + correcciones tardias
dx_b2 = [dx_record(e, datetime.combine(B2_DATE, datetime.min.time())) for e in enc2 if e["status"] != "CANCELLED"]
for e in R.sample([x for x in enc1 if x["status"] == "CLOSED"], 40):
    dx_b2.append(dx_record(e, datetime.combine(B2_DATE, datetime.min.time())))
    KEY["batch_02 diagnoses: correccion tardia de diagnosticos de encounters viejos"] += 1

# ---- claims: transiciones + nuevos + schema drift (denial_reason_code) + orden de columnas distinto
c_rows_b2 = []
for c in live_claims:
    s = c["status"]
    new = None
    if s in ("SUBMITTED", "PENDING") and R.random() < 0.55:
        new = R.choices(["PAID", "DENIED"], [75, 25])[0]
    elif s == "DENIED" and R.random() < 0.25:
        new = "APPEALED"
    elif s == "APPEALED" and R.random() < 0.5:
        new = R.choice(["PAID", "DENIED"])
    elif s == "PAID" and R.random() < 0.02:
        new = "VOID"
    if new:
        c2 = dict(c, status=new, upd=datetime(2025, 10, R.randint(1, 7), R.randint(8, 20)))
        c2["paid"] = round(c["allowed"] * R.uniform(0.8, 1.0), 2) if new == "PAID" else (-c["paid"] if new == "VOID" else 0.0)
        c_rows_b2.append(render_claim(c2, with_denial=True))
        KEY[f"batch_02 claims: transicion de estado {s} -> {new}"] += 1
# claims tardios para encounters de batch_01 recien cerrados + nuevos de batch_02
for e in [x for x in enc1 if x["status"] == "CLOSED" and x["admit"].date() > date(2025, 9, 20)] + [x for x in enc2 if x["status"] != "OPEN"]:
    c = new_claim(e, R.choices(list(PAYERS), PAYER_W)[0], R.choice(["SUBMITTED", "PENDING"]))
    c["sub"] = max(c["svc"], date(2025, 10, 1))
    c["upd"] = datetime.combine(c["sub"], datetime.min.time()) + timedelta(hours=R.randint(8, 20))
    c_rows_b2.append(render_claim(c, with_denial=True))
for r in R.sample(c_rows_b1, 25):
    r2 = dict(r)
    r2["denial_reason_code"] = None
    c_rows_b2.append(r2)
    KEY["batch_02 claims: replay de filas ya enviadas (idempotencia)"] += 1
R.shuffle(c_rows_b2)

# ---------------------------------------------------------------- escritura
out = args.out
d1, d2 = os.path.join(out, "batch_01"), os.path.join(out, "batch_02")
w(f"{d1}/patients_20251001.csv", p_rows_b1, P_HDR)
w(f"{d1}/providers_20251001.csv", providers, ["provider_id", "npi", "provider_name", "specialty", "facility_name"])
w(f"{d1}/encounters_20251001.csv", e_rows_b1, E_HDR)
w(f"{d1}/claims_20251001.psv", c_rows_b1, C_HDR_B1, delim="|")
w(f"{d2}/patients_20251008.csv", p_rows_b2, P_HDR)
w(f"{d2}/encounters_20251008.csv", e_rows_b2, E_HDR)
# schema drift: columna nueva + orden distinto
C_HDR_B2 = ["claim_id", "encounter_id", "patient_id", "claim_status", "payer", "cpt_code", "service_date", "submitted_date",
            "billed_amount", "allowed_amount", "paid_amount", "denial_reason_code", "updated_at"]
w(f"{d2}/claims_20251008.psv", c_rows_b2, C_HDR_B2, delim="|")
KEY["batch_02 claims: SCHEMA DRIFT (columna nueva denial_reason_code + orden de columnas distinto)"] += 1
for path, rows in ((f"{d1}/diagnoses_20251001.jsonl", dx_b1), (f"{d2}/diagnoses_20251008.jsonl", dx_b2)):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r) + "\n")

counts = {
    "batch_01": {"patients": len(p_rows_b1), "providers": len(providers), "encounters": len(e_rows_b1), "diagnoses_jsonl": len(dx_b1), "claims": len(c_rows_b1)},
    "batch_02": {"patients": len(p_rows_b2), "encounters": len(e_rows_b2), "diagnoses_jsonl": len(dx_b2), "claims": len(c_rows_b2)},
}
print(json.dumps(counts, indent=2))

key_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ANSWER_KEY.md")
with open(key_path, "w", encoding="utf-8") as f:
    f.write("# ANSWER KEY - defectos inyectados (seed=%d)\n\n> No abrir hasta terminar el profiling (Etapa 3). "
            "Los conteos son de ocurrencias inyectadas; tu profiling deberia acercarse.\n\n" % args.seed)
    f.write("## Filas por archivo\n\n```json\n" + json.dumps(counts, indent=2) + "\n```\n\n## Defectos\n\n| Defecto | Ocurrencias |\n|---|---|\n")
    for k, v in sorted(KEY.items()):
        f.write(f"| {k} | {v} |\n")
