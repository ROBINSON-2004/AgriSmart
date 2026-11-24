-- ==============================================================================
-- Script de Inicialización 02: Tablas de Verificación de Infraestructura
-- ==============================================================================

-- Tabla para verificar la persistencia y salud de la base de datos
CREATE TABLE IF NOT EXISTS agrismart.infrastructure_health_audit (
    id SERIAL PRIMARY KEY,
    event_type VARCHAR(50) NOT NULL,
    description TEXT,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    server_hostname VARCHAR(100) DEFAULT 'offline-node'
);

-- Inserción inicial para validar arranque de infraestructura
INSERT INTO agrismart.infrastructure_health_audit (event_type, description)
VALUES 
    ('INIT', 'Inicialización exitosa del contenedor PostgreSQL 16 para campamento_agro_db'),
    ('STORAGE_CHECK', 'Volumen persistente montado y accesible');
