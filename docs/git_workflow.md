# Git workflow del proyecto

Simulamos como trabaja un equipo de datos real. Aunque seas el unico dev, trabaja **siempre** asi:

## Reglas

1. `main` esta protegida: nada se commitea directo. Todo entra por Pull Request.
2. Una rama por cambio chico y revisable: `feat/`, `fix/`, `chore/`, `docs/`.
   Ej: `feat/snowflake-roles-warehouses`, `fix/stg-claims-money-parsing`.
3. Commits con **Conventional Commits**: `feat: add LOADER_ROLE and grants`, `fix: handle ZIP+4 in stg_patients`.
4. PRs chicos (< ~300 lineas). Cada PR tiene: que cambia, por que, como lo valide (queries / `dbt build` output).
5. Squash merge a `main`. Historial lineal.
6. Nunca se commitea: credenciales, `profiles.yml`, claves privadas, datos. Si pasa, se rota la credencial (borrar el commit no alcanza).

## Plantilla de PR

```
## Que cambia
## Por que
## Como lo valide
- [ ] queries de validacion / dbt build OK
## Riesgos / rollback
```

## Idempotencia

Todo script de `snowflake/` debe poder correrse dos veces sin romper (`CREATE ... IF NOT EXISTS`, `CREATE OR REPLACE` solo donde corresponde, `GRANT` repetible).
