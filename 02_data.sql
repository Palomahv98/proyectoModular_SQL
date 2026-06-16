-- ============================================================
-- PROYECTO SQL: PeopleIT - Consultora Tecnológica de RRHH
-- Archivo: 02_data.sql
-- Descripción: Carga de datos con INSERT y limpieza dentro
--              de transacciones controladas (BEGIN/COMMIT).
-- Motor: SQLite
-- IMPORTANTE: Ejecutar DESPUÉS de 01_schema.sql
-- ============================================================


-- ============================================================
-- BLOQUE 1: CARGA DE DIMENSIONES
-- Usamos transacción para que si falla un INSERT,
-- no queden datos a medias en ninguna tabla.
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- dim_departamentos: 6 departamentos de PeopleIT
-- ------------------------------------------------------------
INSERT INTO dim_departamentos (nombre, area, ubicacion) VALUES
    ('Selección de Talento',     'Operaciones RRHH',  'Madrid'),
    ('Desarrollo de Software',   'Tecnología',         'Madrid'),
    ('Consultoría IT',           'Tecnología',         'Barcelona'),
    ('Formación y Desarrollo',   'Operaciones RRHH',  'Madrid'),
    ('Administración y Finanzas','Soporte',            'Madrid'),
    ('Ventas y Cuenta',          'Comercial',          'Barcelona');

-- ------------------------------------------------------------
-- dim_clientes: 8 empresas clientes ficticias
-- ------------------------------------------------------------
INSERT INTO dim_clientes (nombre, cif, sector, pais, activo) VALUES
    ('Banco Digital SAU',        'A12345678', 'Banca',             'España',  1),
    ('RetailTech SL',            'B23456789', 'Retail',            'España',  1),
    ('HealthData SA',            'C34567890', 'Salud',             'España',  1),
    ('Logística Express SL',     'D45678901', 'Logística',         'España',  1),
    ('EnergyCore SA',            'E56789012', 'Energía',           'España',  1),
    ('Telecomunica SL',          'F67890123', 'Telecomunicaciones','España',  1),
    ('Automoción Digital SA',    'G78901234', 'Automoción',        'España',  0),  -- cliente inactivo
    ('FinTech Partners SL',      'H89012345', 'Fintech',           'España',  1);

-- ------------------------------------------------------------
-- dim_proyectos: 10 proyectos para distintos clientes
-- ------------------------------------------------------------
INSERT INTO dim_proyectos (nombre_proyecto, id_cliente, tipo_servicio, fecha_inicio, fecha_fin, estado, presupuesto) VALUES
    ('Selección Backend Engineers',   1, 'Selección',    '2024-01-10', '2024-04-30', 'Cerrado',  45000.00),
    ('Consultoría Agile Banco',       1, 'Consultoría',  '2024-03-01', NULL,         'Activo',   80000.00),
    ('RPO Retail Tech 2024',          2, 'Outsourcing',  '2024-02-01', '2024-12-31', 'Cerrado', 120000.00),
    ('Formación Cloud AWS',           3, 'Formación',    '2024-04-15', '2024-06-30', 'Cerrado',  22000.00),
    ('Selección Directivos Logística',4, 'Selección',    '2024-05-01', '2024-08-31', 'Cerrado',  35000.00),
    ('Outsourcing Dev EnergyCore',    5, 'Outsourcing',  '2024-06-01', NULL,         'Activo',  150000.00),
    ('Consultoría Transformación',    6, 'Consultoría',  '2024-07-01', NULL,         'Activo',   95000.00),
    ('Selección Data Engineers',      8, 'Selección',    '2024-08-01', '2024-11-30', 'Cerrado',  50000.00),
    ('Formación Python & BI',         2, 'Formación',    '2024-09-01', '2024-10-31', 'Cerrado',  18000.00),
    ('RPO FinTech 2025',              8, 'Outsourcing',  '2025-01-01', NULL,         'Activo',  200000.00);

-- ------------------------------------------------------------
-- dim_empleados: 15 empleados de PeopleIT
-- ------------------------------------------------------------
INSERT INTO dim_empleados (nombre, apellidos, email, id_departamento, cargo, salario_base, fecha_alta, fecha_baja, activo) VALUES
    ('Laura',    'Martínez Gil',    'l.martinez@peopleit.es',  1, 'Talent Acquisition Lead',  42000, '2022-03-01', NULL,         1),
    ('Carlos',   'Ruiz Soto',       'c.ruiz@peopleit.es',      1, 'Recruiter Senior',          34000, '2022-06-15', NULL,         1),
    ('Ana',      'López Fernández', 'a.lopez@peopleit.es',     2, 'Desarrollador Backend',     48000, '2021-09-01', NULL,         1),
    ('Miguel',   'García Torres',   'm.garcia@peopleit.es',    2, 'Desarrollador Frontend',    45000, '2022-01-10', NULL,         1),
    ('Sara',     'Jiménez Mora',    's.jimenez@peopleit.es',   3, 'Consultora Senior IT',      55000, '2020-11-01', NULL,         1),
    ('David',    'Pérez Castro',    'd.perez@peopleit.es',     3, 'Consultor IT',              47000, '2021-04-01', NULL,         1),
    ('Elena',    'Sánchez Vega',    'e.sanchez@peopleit.es',   4, 'Formadora Tech',            38000, '2023-02-01', NULL,         1),
    ('Pablo',    'Hernández Ruiz',  'p.hernandez@peopleit.es', 4, 'Coordinador Formación',     40000, '2022-08-01', NULL,         1),
    ('Marta',    'Díaz Blanco',     'm.diaz@peopleit.es',      5, 'Responsable Administración',43000, '2020-05-01', NULL,         1),
    ('Javier',   'Moreno León',     'j.moreno@peopleit.es',    6, 'Key Account Manager',       50000, '2021-07-01', NULL,         1),
    ('Lucía',    'Navarro Ríos',    'l.navarro@peopleit.es',   1, 'Recruiter Junior',          28000, '2023-09-01', NULL,         1),
    ('Andrés',   'Romero Ibáñez',   'a.romero@peopleit.es',    2, 'Desarrollador Full Stack',  46000, '2022-11-01', NULL,         1),
    ('Patricia', 'Gómez Serrano',   'p.gomez@peopleit.es',     3, 'Consultora IT Junior',      38000, '2023-05-01', NULL,         1),
    ('Roberto',  'Alonso Medina',   'r.alonso@peopleit.es',    1, 'Recruiter Senior',          35000, '2021-03-01', '2024-06-30', 0), -- empleado que causó baja
    ('Isabel',   'Fuentes Pardo',   'i.fuentes@peopleit.es',   6, 'Sales Executive',           36000, '2022-04-01', NULL,         1);

COMMIT;


-- ============================================================
-- BLOQUE 2: CARGA DEL CALENDARIO (2024-2025)
-- Generamos solo los días necesarios para los contratos.
-- En un proyecto real esto se poblaría con un script Python.
-- ============================================================

BEGIN;

INSERT INTO dim_calendario (fecha, anio, trimestre, mes, semana, dia_semana, es_festivo) VALUES
-- 2024 - muestra representativa de meses clave
('2024-01-15', 2024, 1, 1, 3,  'Lunes',    0),
('2024-02-10', 2024, 1, 2, 6,  'Sábado',   0),
('2024-03-05', 2024, 1, 3, 10, 'Martes',   0),
('2024-04-02', 2024, 2, 4, 14, 'Martes',   0),
('2024-04-22', 2024, 2, 4, 17, 'Lunes',    0),
('2024-05-10', 2024, 2, 5, 19, 'Viernes',  0),
('2024-06-01', 2024, 2, 6, 22, 'Sábado',   0),
('2024-06-15', 2024, 2, 6, 24, 'Sábado',   0),
('2024-07-08', 2024, 3, 7, 28, 'Lunes',    0),
('2024-07-22', 2024, 3, 7, 30, 'Lunes',    0),
('2024-08-05', 2024, 3, 8, 32, 'Lunes',    0),
('2024-08-19', 2024, 3, 8, 34, 'Lunes',    0),
('2024-09-02', 2024, 3, 9, 36, 'Lunes',    0),
('2024-09-16', 2024, 3, 9, 38, 'Lunes',    0),
('2024-10-07', 2024, 4, 10,41, 'Lunes',    0),
('2024-10-21', 2024, 4, 10,43, 'Lunes',    0),
('2024-11-04', 2024, 4, 11,45, 'Lunes',    0),
('2024-11-18', 2024, 4, 11,47, 'Lunes',    0),
('2024-12-02', 2024, 4, 12,49, 'Lunes',    0),
('2024-12-16', 2024, 4, 12,51, 'Lunes',    0),
-- 2025
('2025-01-13', 2025, 1, 1, 3,  'Lunes',    0),
('2025-02-10', 2025, 1, 2, 7,  'Lunes',    0),
('2025-03-10', 2025, 1, 3, 11, 'Lunes',    0),
('2025-04-07', 2025, 2, 4, 15, 'Lunes',    0),
('2025-05-05', 2025, 2, 5, 19, 'Lunes',    0),
('2025-06-02', 2025, 2, 6, 23, 'Lunes',    0);

COMMIT;


-- ============================================================
-- BLOQUE 3: CARGA DE HECHOS (fact_contratos)
-- 35 registros de asignaciones de empleados a proyectos.
-- importe_facturado = horas_asignadas * coste_hora
-- ============================================================

BEGIN;

INSERT INTO fact_contratos (id_empleado, id_proyecto, fecha, horas_asignadas, coste_hora, importe_facturado, rol_en_proyecto, satisfaccion) VALUES
-- Proyecto 1: Selección Backend Engineers (Banco Digital)
(1,  1, '2024-01-15', 40, 85.00, 3400.00,  'Lead Recruiter',       5),
(2,  1, '2024-01-15', 60, 65.00, 3900.00,  'Recruiter',            5),
(11, 1, '2024-02-10', 30, 50.00, 1500.00,  'Recruiter Junior',     4),

-- Proyecto 2: Consultoría Agile Banco (Banco Digital)
(5,  2, '2024-03-05', 80, 110.00, 8800.00, 'Consultora Principal', 5),
(6,  2, '2024-03-05', 80, 90.00,  7200.00, 'Consultor',            4),
(13, 2, '2024-04-02', 40, 70.00,  2800.00, 'Consultora Junior',    4),

-- Proyecto 3: RPO Retail Tech 2024
(1,  3, '2024-02-10', 50, 80.00,  4000.00, 'Lead Recruiter',       4),
(2,  3, '2024-04-22', 80, 65.00,  5200.00, 'Recruiter',            3),
(14, 3, '2024-02-10', 70, 65.00,  4550.00, 'Recruiter',            3),
(11, 3, '2024-05-10', 40, 50.00,  2000.00, 'Recruiter Junior',     NULL), -- sin valoración aún

-- Proyecto 4: Formación Cloud AWS (HealthData)
(7,  4, '2024-04-22', 60, 75.00,  4500.00, 'Formadora Principal',  5),
(8,  4, '2024-05-10', 30, 65.00,  1950.00, 'Coordinador',          5),

-- Proyecto 5: Selección Directivos Logística
(1,  5, '2024-05-10', 35, 95.00,  3325.00, 'Lead Recruiter',       4),
(2,  5, '2024-06-01', 40, 70.00,  2800.00, 'Recruiter',            4),

-- Proyecto 6: Outsourcing Dev EnergyCore
(3,  6, '2024-06-15', 80, 95.00,  7600.00, 'Backend Developer',    4),
(4,  6, '2024-06-15', 80, 90.00,  7200.00, 'Frontend Developer',   4),
(12, 6, '2024-07-08', 80, 88.00,  7040.00, 'Full Stack Developer', 3),
(3,  6, '2024-07-22', 80, 95.00,  7600.00, 'Backend Developer',    5),

-- Proyecto 7: Consultoría Transformación (Telecomunica)
(5,  7, '2024-07-08', 90, 115.00,10350.00, 'Consultora Principal', 5),
(6,  7, '2024-08-05', 80,  92.00, 7360.00, 'Consultor',            4),
(13, 7, '2024-08-19', 60,  72.00, 4320.00, 'Consultora Junior',    4),

-- Proyecto 8: Selección Data Engineers (FinTech)
(1,  8, '2024-08-05', 30,  90.00, 2700.00, 'Lead Recruiter',       3),
(2,  8, '2024-09-02', 50,  68.00, 3400.00, 'Recruiter',            3),
(11, 8, '2024-09-16', 30,  52.00, 1560.00, 'Recruiter Junior',     NULL),

-- Proyecto 9: Formación Python & BI (RetailTech)
(7,  9, '2024-09-02', 50,  78.00, 3900.00, 'Formadora Principal',  4),
(8,  9, '2024-10-07', 25,  65.00, 1625.00, 'Coordinador',          4),

-- Proyecto 10: RPO FinTech 2025
(1,  10,'2025-01-13', 60,  88.00, 5280.00, 'Lead Recruiter',       4),
(2,  10,'2025-01-13', 80,  68.00, 5440.00, 'Recruiter',            NULL),
(11, 10,'2025-02-10', 50,  52.00, 2600.00, 'Recruiter Junior',     4),
(14, 10,'2025-01-13', 80,  66.00, 5280.00, 'Recruiter',            NULL), -- Roberto aún figura en datos históricos

-- Registros adicionales para enriquecer el análisis
(10, 2,  '2024-04-02', 20, 100.00,2000.00, 'Key Account',          5),
(15, 7,  '2024-10-21', 15, 100.00,1500.00, 'Key Account',          4),
(9,  6,  '2024-10-21', 10,  80.00, 800.00, 'Gestión Administrativa',3),
(4,  10, '2025-03-10', 80,  88.00,7040.00, 'Frontend Developer',   5),
(12, 10, '2025-04-07', 80,  88.00,7040.00, 'Full Stack Developer', NULL);

COMMIT;


-- ============================================================
-- BLOQUE 4: OPERACIONES DML — UPDATE y DELETE
-- ============================================================

-- UPDATE: El cliente RetailTech amplía presupuesto del RPO
BEGIN;
UPDATE dim_proyectos
SET presupuesto = 135000.00
WHERE id_proyecto = 3
  AND nombre_proyecto = 'RPO Retail Tech 2024';
COMMIT;

-- UPDATE: Corregir salario de Lucía Navarro (error de carga)
BEGIN;
UPDATE dim_empleados
SET salario_base = 29500
WHERE email = 'l.navarro@peopleit.es';
COMMIT;

-- DELETE: Eliminar un contrato duplicado accidental (simulado)
-- Se insertó por error una asignación de prueba
BEGIN;

-- Primero verificamos qué vamos a borrar
-- SELECT * FROM fact_contratos WHERE id_contrato = 999; -- (no existe, es solo demostración)

-- En producción: DELETE FROM fact_contratos WHERE id_contrato = <id_erroneo>;
-- Para la demo usamos un DELETE seguro con condición imposible de cumplir
-- que no borra nada pero muestra la sintaxis con ROLLBACK:

SAVEPOINT antes_delete;

DELETE FROM fact_contratos
WHERE id_empleado = 9
  AND importe_facturado < 0;  -- condición imposible, no borra nada real

-- Si hubiéramos borrado algo por error:
-- ROLLBACK TO SAVEPOINT antes_delete;

RELEASE SAVEPOINT antes_delete;
COMMIT;


-- ============================================================
-- FIN DE 02_data.sql
-- ============================================================
