-- =====================================================================
-- 01_roles.sql
-- Creación de roles funcionales del proyecto.
-- Se ejecuta con: SECURITYADMIN.
-- NOTA: Utilizar SELECT CURRENT_USER() y reemplazar en el placeholder "<username>" por el nombre de usuario que se está utilizando 
--       para ejecutar los scripts.
-- =====================================================================

-- Cambia el rol activo de la sesión. Desde acá, todo corre con los
-- privilegios de SECURITYADMIN (puede crear roles y dar grants).
USE ROLE SECURITYADMIN;

-- ===== LOADER =====
-- Rol destinado a escritura en capa RAW. Usado por procesos de ingesta.
CREATE ROLE IF NOT EXISTS LOADER
  COMMENT = 'Escribe en HC_RAW. Usado por procesos de ingesta.';

-- ===== TRANSFORMER =====
-- Rol destinado a lectura de capa RAW y escritura en capa DEV y PROD. Usado por procesos de transformación. Rol de dbt.
CREATE ROLE IF NOT EXISTS TRANSFORMER
  COMMENT = 'Lee de HC_RAW y escribe en HC_DEV y PROD. Usado por procesos de transformación.';

-- ===== REPORTER =====
-- Rol destinado a lectura de capa PROD. Usado por procesos de reporting.
CREATE ROLE IF NOT EXISTS REPORTER
  COMMENT = 'Solo lectura sobre HC_PROD.MARTS.';

USE ROLE ACCOUNTADMIN;
GRANT ROLE LOADER      TO USER "<username>";
GRANT ROLE TRANSFORMER TO USER "<username>";
GRANT ROLE REPORTER    TO USER "<username>";
ALTER USER "<username>" SET DEFAULT_ROLE = TRANSFORMER;


USE ROLE SECURITYADMIN;

-- Jerarquía: GRANT ROLE <hijo> TO ROLE <padre>.
-- Con esto SYSADMIN hereda lo que pueden hacer los tres roles.
-- Para que los objetos que creen estos roles queden dentro alcance de SYSADMIN.
GRANT ROLE LOADER TO ROLE SYSADMIN;
GRANT ROLE TRANSFORMER TO ROLE SYSADMIN;
GRANT ROLE REPORTER TO ROLE SYSADMIN;

-- Le damos los tres roles a tu usuario para poder probar cada uno con USE ROLE
GRANT ROLE LOADER TO USER "<username>";
GRANT ROLE TRANSFORMER TO USER "<username>";
GRANT ROLE REPORTER TO USER "<username>";

-- Rol por defecto al iniciar sesión. Se trabaja con el rol de menor privilegio
ALTER USER "<username>" SET DEFAULT_ROLE = TRANSFORMER;

-- Validación: quién tiene cada rol.
SHOW GRANTS OF ROLE LOADER;
SHOW GRANTS OF ROLE TRANSFORMER;
SHOW GRANTS OF ROLE REPORTER;
