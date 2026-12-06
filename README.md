# healthcare-dbt-lab

Proyecto de entrenamiento end-to-end: **Snowflake + dbt** sobre datos de salud sinteticos (EE.UU.).
Simula las primeras semanas de un Analytics Engineer en un payer/provider: ingesta de extractos sucios,
source-to-target mapping, modelado en capas, historizacion (SCD2), tests, documentacion y gobernanza.

> Todos los datos son ficticios. No hay PHI real.

## Escenario

Una red hospitalaria ficticia (EHR + sistema de billing) nos manda extractos semanales:

| Archivo | Formato | Fuente | Grain esperado (a descubrir) |
|---|---|---|---|
| `patients_*.csv` | CSV | EHR | ? |
| `providers_*.csv` | CSV | EHR | ? |
| `encounters_*.csv` | CSV | EHR | ? |
| `diagnoses_*.jsonl` | JSON Lines (anidado) | EHR | ? |
| `claims_*.psv` | pipe-delimited | Billing | ? |

Dos entregas: `batch_01` (carga inicial, extract 2025-10-01) y `batch_02` (incremental, extract 2025-10-08).

Objetivo de negocio: un mart que responda **"cuanto facturamos, cuanto nos pagaron y cuanto nos denegaron, por payer,
tipo de encuentro y mes, con cada claim en su estado vigente"**, mas un historial confiable de domicilio/payer del paciente.

## Generar los datos

```bash
python3 data_generator/generate_data.py --out data/landing --seed 42
```

`data_generator/ANSWER_KEY.md` lista los defectos inyectados. **No lo abras hasta terminar el profiling (Etapa 3).**

## Estructura del repo

```
healthcare-dbt-lab/
├── data_generator/        # generador de datos sinteticos (+ ANSWER_KEY.md)
├── data/                  # gitignored: landing de archivos
├── snowflake/
│   ├── setup/             # DDL de infraestructura: roles, warehouses, DBs, schemas, grants (versionado, idempotente)
│   └── ingest/            # stages, file formats, COPY INTO, tablas RAW
├── dbt/                   # proyecto dbt (Etapa 4)
├── docs/                  # source-to-target mapping, decisiones (ADRs), git workflow
└── .github/workflows/     # CI (Etapa 5)
```

## Roadmap

| Etapa | Tema | Estado |
|---|---|---|
| 0 | Repo + Git workflow | todo |
| 1 | Setup y arquitectura en Snowflake | todo |
| 2 | Ingesta y data cruda (RAW) | todo |
| 3 | Source-to-target mapping | todo |
| 4 | dbt: staging -> intermediate -> marts, incremental, snapshots | todo |
| 5 | Tests, docs, seguridad, CI | todo |

Ver `docs/git_workflow.md` para las reglas de trabajo.
