USE SECONDARY ROLES NONE;
SELECT CURRENT_ROLE(), CURRENT_SECONDARY_ROLES();

-- ===== PRUEBA 1 =====
-- Corroborar si TRANSFORMER puede crear tablas y views en HC_PROD.MARTS
-- Corroborar si REPORTER puede leer ambos objetos.
USE ROLE TRANSFORMER;

CREATE TABLE HC_PROD.MARTS.T_TEST(
    A INT
);

CREATE VIEW HC_PROD.MARTS.V_TEST AS SELECT * FROM HC_PROD.MARTS.T_TEST;


USE ROLE REPORTER;

SELECT * FROM HC_PROD.MARTS.T_TEST;
SELECT * FROM HC_PROD.MARTS.V_TEST;

-- RESULTADO: OK


-- ===== PRUEBA 2 =====
-- Corroborar que TRANSFORMER puede crear tabla en HC_PROD.STAGING
-- Corroborar que REPORTER NO puede leer HC_PROD.STAGING

USE ROLE TRANSFORMER;

CREATE TABLE HC_PROD.STAGING.T_TEST(
    A INT
);

INSERT INTO HC_PROD.STAGING.T_TEST(A)
VALUES (1);


USE ROLE REPORTER;

SELECT * FROM HC_PROD.STAGING.T_TEST;

-- RESULTADO: OK. SQL compilation error: Schema 'HC_PROD.STAGING' does not exist or not authorized. Your primary role REPORTER must have USAGE or any other privilege granted on SCHEMA HC_PROD.STAGING.


-- ===== PRUEBA 3 =====
-- Corroborar que REPORTER no puede leer en HC_RAW

USE ROLE REPORTER;


SELECT * FROM HC_RAW.META.SAMPLES;


-- RESULTADO: Devuelve lo siguiente Cannot perform SELECT. This session does not have a current database. Call 'USE DATABASE', or use a qualified name.
-- NO HAY TABLA, se ejecuta nuevamente después de PRUEBA 4
-- RESULTADO 2: Ok. SQL compilation error: Database 'HC_RAW' does not exist or not authorized. Your primary role REPORTER must have USAGE or any other privilege granted on DATABASE HC_RAW.

-- ===== PRUEBA 4 =====
-- Corroborar que LOADER puede crear tablas en HC_RAW.META y que no puede crear en HC_PROD.MARTS


USE ROLE LOADER;

CREATE TABLE HC_RAW.META.SAMPLES(
    table_name VARCHAR(100),
    num_cols INT
);

CREATE TABLE HC_PROD.MARTS.LOADER_TESTING(
    A INT
);


-- RESULTADO: OK. SQL access control error: Insufficient privileges to operate on schema 'MARTS'. Your primary role LOADER must have CREATE TABLE granted on SCHEMA HC_PROD.MARTS.



-- ===== PRUEBA 5 =====
-- Corroborar que TRANSFORMER puede crear SCHEMA en HC_DEV

USE ROLE TRANSFORMER;


CREATE SCHEMA HC_DEV.DBT_TEST;


-- RESULTADO: OK


