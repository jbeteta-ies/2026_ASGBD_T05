-- Laboratorio Tema 5 — Copias de seguridad
-- Base de datos de ejemplo para prácticas de backup y restauración
-- Se ejecuta automáticamente en la primera inicialización del contenedor.

CREATE DATABASE IF NOT EXISTS backup_lab_2;
USE backup_lab_2;

-- Tabla: clientes
CREATE TABLE IF NOT EXISTS clientes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    fecha_alta DATE NOT NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1
);

INSERT INTO clientes (nombre, email, fecha_alta, activo) VALUES
    ('Ana García López',     'ana.garcia@example.com',    '2024-01-15', 1),
    ('Carlos Martínez Ruiz', 'carlos.martinez@example.com','2024-02-20', 1),
    ('Elena Fernández Díaz', 'elena.fernandez@example.com','2024-03-10', 1),
    ('David Gómez Sánchez',  'david.gomez@example.com',    '2024-04-05', 1),
    ('Laura Pérez Torres',   'laura.perez@example.com',    '2024-05-12', 1);

-- Tabla: productos
CREATE TABLE IF NOT EXISTS productos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0
);

INSERT INTO productos (nombre, precio, stock) VALUES
    ('Portátil ProBook 450',  899.00, 15),
    ('Monitor 27" 4K',        450.00,  8),
    ('Teclado mecánico RGB',   89.99, 25),
    ('Ratón inalámbrico',      39.50, 30),
    ('Hub USB-C 7 puertos',    55.00, 12);

-- Tabla: pedidos
CREATE TABLE IF NOT EXISTS pedidos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    cliente_id INT NOT NULL,
    producto_id INT NOT NULL,
    cantidad INT NOT NULL DEFAULT 1,
    fecha_pedido DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (cliente_id) REFERENCES clientes(id),
    FOREIGN KEY (producto_id) REFERENCES productos(id)
);

INSERT INTO pedidos (cliente_id, producto_id, cantidad, fecha_pedido) VALUES
    (1, 1, 1, '2025-09-01 10:30:00'),
    (1, 3, 2, '2025-09-01 10:31:00'),
    (2, 2, 1, '2025-09-02 12:00:00'),
    (3, 4, 3, '2025-09-03 09:15:00'),
    (4, 5, 1, '2025-09-04 14:00:00');
