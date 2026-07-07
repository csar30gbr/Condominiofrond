-- ============================================================================
-- SCRIPT DE BASE DE DATOS PARA CONDOAPP - GESTIÓN DE CONDOMINIO
-- DISEÑADO PARA POSTGRESQL / PGADMIN 4
-- ============================================================================

-- INSTRUCCIONES:
-- 1. Abra pgAdmin 4 y conéctese a su servidor local.
-- 2. Asegúrese de que la base de datos "wms_db" exista (o use la Query Tool en ella).
-- 3. Copie y pegue todo el contenido de este script.
-- 4. Presione F5 para ejecutar.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. LIMPIEZA DE TABLAS PREVIAS (Para evitar conflictos al reiniciar el script)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS recent_activities CASCADE;
DROP TABLE IF EXISTS incidents CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS reservations CASCADE;
DROP TABLE IF EXISTS residents CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS roles CASCADE;

-- También limpiar tablas previas del WMS si llegaran a existir
DROP TABLE IF EXISTS inventory_movements CASCADE;
DROP TABLE IF EXISTS stocks CASCADE;
DROP TABLE IF EXISTS warehouses CASCADE;
DROP TABLE IF EXISTS products CASCADE;

-- ----------------------------------------------------------------------------
-- 2. CREACIÓN DE ESTRUCTURA CONDOAPP
-- ----------------------------------------------------------------------------

-- Tabla de Roles
CREATE TABLE roles (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Usuarios (Administración)
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role_id INT REFERENCES roles(id) ON DELETE SET NULL,
    remember_token VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Residentes
CREATE TABLE residents (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    unit VARCHAR(50) NOT NULL, -- Ej: A-101, B-205
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(50) DEFAULT '555-0000',
    status VARCHAR(20) DEFAULT 'Activo' CHECK (status IN ('Activo', 'Inactivo')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Reservas de Amenidades
CREATE TABLE reservations (
    id SERIAL PRIMARY KEY,
    resident_id INT REFERENCES residents(id) ON DELETE CASCADE,
    resident_name VARCHAR(255) NOT NULL, -- Nombre a mostrar rápido
    amenity VARCHAR(100) NOT NULL, -- Ej: Salón de Fiestas, Cancha de Tenis, Piscina
    date DATE NOT NULL,
    time VARCHAR(50) NOT NULL, -- Ej: 18:00, 10:00, 14:00
    status VARCHAR(20) DEFAULT 'Confirmada' CHECK (status IN ('Confirmada', 'Pendiente', 'Cancelada')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Pagos
CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    resident_id INT REFERENCES residents(id) ON DELETE CASCADE,
    amount DECIMAL(10, 2) NOT NULL,
    concept VARCHAR(255) NOT NULL, -- Ej: Cuota Mantenimiento Mayo 2026
    status VARCHAR(20) DEFAULT 'Pendiente' CHECK (status IN ('Pagado', 'Pendiente', 'Vencido')),
    due_date DATE NOT NULL,
    paid_date TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Incidencias (Reportes)
CREATE TABLE incidents (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    resident_id INT REFERENCES residents(id) ON DELETE SET NULL,
    status VARCHAR(20) DEFAULT 'Abierta' CHECK (status IN ('Abierta', 'En Proceso', 'Resuelta')),
    priority VARCHAR(20) DEFAULT 'Media' CHECK (priority IN ('Baja', 'Media', 'Alta')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de Bitácora de Actividades Recientes
CREATE TABLE recent_activities (
    id SERIAL PRIMARY KEY,
    description VARCHAR(255) NOT NULL,
    details VARCHAR(255),
    time_ago VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------------------
-- 3. INSERCIÓN DE DATOS DE PRUEBA (SEMILLA)
-- ----------------------------------------------------------------------------

-- Insertar Roles
INSERT INTO roles (id, name) VALUES 
(1, 'Administrador'),
(2, 'Supervisor'),
(3, 'Residente')
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name;

-- Insertar Usuarios Administrativos
INSERT INTO users (id, name, email, password, role_id) VALUES
(1, 'Administrador CondoApp', 'admin@condoapp.com', '$2y$10$7WYauaPuZfBlvCM/eLSm0OlMqi7I4DlJEeZYeLkSj5hqqvSrb79rK', 1),
(2, 'Supervisor General', 'supervisor@condoapp.com', '$2y$10$7WYauaPuZfBlvCM/eLSm0OlMqi7I4DlJEeZYeLkSj5hqqvSrb79rK', 2)
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, email = EXCLUDED.email, password = EXCLUDED.password, role_id = EXCLUDED.role_id;

-- Insertar Residentes (Semilla base)
INSERT INTO residents (id, name, unit, email, phone, status) VALUES
(1, 'Juan Pérez', 'A-101', 'juan@email.com', '555-0101', 'Activo'),
(2, 'María García', 'B-205', 'maria@email.com', '555-0202', 'Activo'),
(3, 'Carlos López', 'C-303', 'carlos@email.com', '555-0303', 'Activo'),
(4, 'Ana Torres', 'D-401', 'ana@email.com', '555-0404', 'Activo'),
(5, 'Pedro Ruiz', 'E-102', 'pedro@email.com', '555-0505', 'Activo'),
(6, 'Laura Méndez', 'F-201', 'laura@email.com', '555-0606', 'Activo')
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, unit = EXCLUDED.unit, email = EXCLUDED.email, phone = EXCLUDED.phone, status = EXCLUDED.status;

-- Insertar Reservas
INSERT INTO reservations (id, resident_id, resident_name, amenity, date, time, status) VALUES
(1, 4, 'Ana Torres', 'Salón de Fiestas', '2026-05-15', '18:00', 'Confirmada'),
(2, 5, 'Pedro Ruiz', 'Cancha de Tenis', '2026-05-16', '10:00', 'Confirmada'),
(3, 6, 'Laura Méndez', 'Piscina', '2026-05-17', '14:00', 'Confirmada')
ON CONFLICT (id) DO UPDATE SET resident_name = EXCLUDED.resident_name, amenity = EXCLUDED.amenity, date = EXCLUDED.date, time = EXCLUDED.time, status = EXCLUDED.status;

-- Insertar Pagos (Para reflejar los 15 pagos pendientes del Dashboard)
INSERT INTO payments (id, resident_id, amount, concept, status, due_date) VALUES
(1, 1, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pendiente', '2026-05-10'),
(2, 2, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pagado', '2026-05-10'),
(3, 3, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pendiente', '2026-05-10'),
(4, 4, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pendiente', '2026-05-10'),
(5, 5, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pendiente', '2026-05-10'),
(6, 6, 1500.00, 'Cuota Mantenimiento Mayo 2026', 'Pendiente', '2026-05-10'),
-- Agregar pagos adicionales para completar los 15 pendientes
(7, 1, 350.00, 'Uso de Salón de Eventos', 'Pendiente', '2026-05-15'),
(8, 2, 200.00, 'Acceso a Estacionamiento Extra', 'Pendiente', '2026-05-10'),
(9, 3, 1500.00, 'Cuota Mantenimiento Abril 2026', 'Vencido', '2026-04-10'),
(10, 4, 1500.00, 'Cuota Mantenimiento Abril 2026', 'Pendiente', '2026-04-10'),
(11, 5, 500.00, 'Penalización por ruido', 'Pendiente', '2026-05-01'),
(12, 6, 1500.00, 'Cuota Mantenimiento Marzo 2026', 'Vencido', '2026-03-10'),
(13, 1, 1500.00, 'Cuota Mantenimiento Abril 2026', 'Pendiente', '2026-04-10'),
(14, 2, 1500.00, 'Cuota Mantenimiento Marzo 2026', 'Pendiente', '2026-03-10'),
(15, 3, 1500.00, 'Cuota Mantenimiento Febrero 2026', 'Pendiente', '2026-02-10'),
(16, 4, 1500.00, 'Cuota Mantenimiento Enero 2026', 'Pendiente', '2026-01-10')
ON CONFLICT (id) DO UPDATE SET amount = EXCLUDED.amount, concept = EXCLUDED.concept, status = EXCLUDED.status, due_date = EXCLUDED.due_date;

-- Insertar Incidencias
INSERT INTO incidents (id, title, description, resident_id, status, priority) VALUES
(1, 'Fuga de agua en estacionamiento', 'Se reporta una fuga constante de agua potable en el cajón B-12.', 1, 'Abierta', 'Alta'),
(2, 'Luz de pasillo fundida', 'La bombilla del pasillo del segundo piso torre A está parpadeando.', 2, 'En Proceso', 'Baja'),
(3, 'Cámara de seguridad inactiva', 'La cámara del área infantil no está transmitiendo señal al centro de control.', 3, 'Abierta', 'Media')
ON CONFLICT (id) DO UPDATE SET title = EXCLUDED.title, description = EXCLUDED.description, status = EXCLUDED.status, priority = EXCLUDED.priority;

-- Insertar Actividad Reciente
INSERT INTO recent_activities (id, description, details, time_ago) VALUES
(1, 'Nuevo residente registrado', 'Juan Pérez', 'Hace 2 horas'),
(2, 'Pago recibido', 'María García', 'Hace 5 horas'),
(3, 'Reserva de salón', 'Carlos López', 'Hace 1 día')
ON CONFLICT (id) DO UPDATE SET description = EXCLUDED.description, details = EXCLUDED.details, time_ago = EXCLUDED.time_ago;

-- ----------------------------------------------------------------------------
-- 4. ACTUALIZACIÓN DE SECUENCIAS AUTO-INCREMENTALES
-- ----------------------------------------------------------------------------
SELECT setval(pg_get_serial_sequence('roles', 'id'), coalesce(max(id), 1)) FROM roles;
SELECT setval(pg_get_serial_sequence('users', 'id'), coalesce(max(id), 1)) FROM users;
SELECT setval(pg_get_serial_sequence('residents', 'id'), coalesce(max(id), 1)) FROM residents;
SELECT setval(pg_get_serial_sequence('reservations', 'id'), coalesce(max(id), 1)) FROM reservations;
SELECT setval(pg_get_serial_sequence('payments', 'id'), coalesce(max(id), 1)) FROM payments;
SELECT setval(pg_get_serial_sequence('incidents', 'id'), coalesce(max(id), 1)) FROM incidents;
SELECT setval(pg_get_serial_sequence('recent_activities', 'id'), coalesce(max(id), 1)) FROM recent_activities;
