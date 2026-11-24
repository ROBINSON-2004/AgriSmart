-- ==============================================================================
-- Script de Inicialización 01: Extensiones y Esquema Base
-- Base de Datos: campamento_agro_db
-- ==============================================================================

-- Asegurar codificación y zona horaria
SET client_encoding = 'UTF8';
SET timezone = 'UTC';

-- Extensiones útiles para IoT y UUIDs nativos
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "btree_gist";

-- Creación de un esquema dedicado para evitar ensuciar public en producción
CREATE SCHEMA IF NOT EXISTS agrismart;

-- Permisos al usuario de la aplicación
GRANT ALL PRIVILEGES ON SCHEMA agrismart TO agrismart_admin;
GRANT ALL PRIVILEGES ON SCHEMA public TO agrismart_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA agrismart GRANT ALL ON TABLES TO agrismart_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA agrismart GRANT ALL ON SEQUENCES TO agrismart_admin;
