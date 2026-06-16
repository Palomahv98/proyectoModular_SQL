-- ============================================================
-- PROYECTO SQL: PeopleIT - Consultora Tecnológica de RRHH
-- Archivo: 01_schema.sql
-- Descripción: Creación del modelo dimensional limpio con PK,
--              FK, constraints, índices, vistas y función.
-- Motor: SQLite
-- ============================================================

-- ============================================================
-- LIMPIEZA PREVIA: Eliminar tablas si existen (orden inverso
-- para respetar dependencias de FK simuladas)
-- ============================================================

DROP TABLE IF EXISTS fact_contratos;
DROP TABLE IF EXISTS dim_empleados;
DROP TABLE IF EXISTS dim_proyectos;
DROP TABLE IF EXISTS dim_clientes;
DROP TABLE IF EXISTS dim_departamentos;
DROP TABLE IF EXISTS dim_calendario;

DROP VIEW IF EXISTS v_resumen_contratos;
DROP VIEW IF EXISTS v_coste_por_departamento;


-- ============================================================
-- TABLA DIMENSIÓN: dim_departamentos
-- Granularidad: 1 fila por departamento interno de PeopleIT.
-- PK: id_departamento — clave surrogate simple y estable.
-- ============================================================

CREATE TABLE IF NOT EXISTS dim_departamentos (
    id_departamento   INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre            TEXT    NOT NULL UNIQUE,          -- nombre único del departamento
    area              TEXT    NOT NULL,                 -- área funcional (Tecnología, Operaciones, etc.)
    ubicacion         TEXT    NOT NULL DEFAULT 'Madrid' -- sede física por defecto Madrid
);


-- ============================================================
-- TABLA DIMENSIÓN: dim_clientes
-- Granularidad: 1 fila por empresa cliente de PeopleIT.
-- PK: id_cliente — surrogate autoincremental.
-- UNIQUE en cif para evitar duplicados de empresa.
-- ============================================================

CREATE TABLE IF NOT EXISTS dim_clientes (
    id_cliente   INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre       TEXT    NOT NULL,
    cif          TEXT    NOT NULL UNIQUE,               -- identificador fiscal único
    sector       TEXT    NOT NULL,
    pais         TEXT    NOT NULL DEFAULT 'España',
    activo       INTEGER NOT NULL DEFAULT 1             -- 1=activo, 0=baja (CHECK simula booleano)
        CHECK (activo IN (0, 1))
);


-- ============================================================
-- TABLA DIMENSIÓN: dim_proyectos
-- Granularidad: 1 fila por proyecto contratado.
-- FK a dim_clientes: un proyecto pertenece a un cliente.
-- CHECK en estado para controlar valores válidos.
-- ============================================================

CREATE TABLE IF NOT EXISTS dim_proyectos (
    id_proyecto     INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre_proyecto TEXT    NOT NULL,
    id_cliente      INTEGER NOT NULL,                  -- FK → dim_clientes
    tipo_servicio   TEXT    NOT NULL,                  -- Selección, Formación, Consultoría, Outsourcing
    fecha_inicio    TEXT    NOT NULL,                  -- ISO 8601: YYYY-MM-DD
    fecha_fin       TEXT,                              -- NULL si el proyecto sigue abierto
    estado          TEXT    NOT NULL DEFAULT 'Activo'
        CHECK (estado IN ('Activo', 'Cerrado', 'Pausado')),
    presupuesto     REAL    NOT NULL
        CHECK (presupuesto > 0),                       -- presupuesto siempre positivo

    FOREIGN KEY (id_cliente) REFERENCES dim_clientes(id_cliente)
);


-- ============================================================
-- TABLA DIMENSIÓN: dim_empleados
-- Granularidad: 1 fila por empleado de PeopleIT.
-- FK a dim_departamentos: cada empleado pertenece a un depto.
-- CHECK en salario_base y fecha_alta para integridad básica.
-- ============================================================

CREATE TABLE IF NOT EXISTS dim_empleados (
    id_empleado       INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre            TEXT    NOT NULL,
    apellidos         TEXT    NOT NULL,
    email             TEXT    NOT NULL UNIQUE,          -- email corporativo único
    id_departamento   INTEGER NOT NULL,                 -- FK → dim_departamentos
    cargo             TEXT    NOT NULL,
    salario_base      REAL    NOT NULL
        CHECK (salario_base > 0),
    fecha_alta        TEXT    NOT NULL,                 -- fecha de incorporación a PeopleIT
    fecha_baja        TEXT,                             -- NULL si sigue activo
    activo            INTEGER NOT NULL DEFAULT 1
        CHECK (activo IN (0, 1)),

    FOREIGN KEY (id_departamento) REFERENCES dim_departamentos(id_departamento)
);


-- ============================================================
-- TABLA DIMENSIÓN: dim_calendario
-- Granularidad: 1 fila por día.
-- Permite análisis temporal sin depender de funciones de fecha.
-- PK natural: la propia fecha en formato TEXT ISO 8601.
-- ============================================================

CREATE TABLE IF NOT EXISTS dim_calendario (
    fecha       TEXT PRIMARY KEY,                      -- YYYY-MM-DD, PK natural
    anio        INTEGER NOT NULL,
    trimestre   INTEGER NOT NULL CHECK (trimestre BETWEEN 1 AND 4),
    mes         INTEGER NOT NULL CHECK (mes BETWEEN 1 AND 12),
    semana      INTEGER NOT NULL,
    dia_semana  TEXT    NOT NULL,                      -- Lunes, Martes, ...
    es_festivo  INTEGER NOT NULL DEFAULT 0
        CHECK (es_festivo IN (0, 1))
);


-- ============================================================
-- TABLA DE HECHOS: fact_contratos
-- Granularidad: 1 fila por asignación de un empleado
--               a un proyecto en una fecha concreta.
-- Es la tabla central del modelo estrella.
-- Métricas: horas_asignadas, coste_hora, importe_facturado.
-- ============================================================

CREATE TABLE IF NOT EXISTS fact_contratos (
    id_contrato       INTEGER PRIMARY KEY AUTOINCREMENT,
    id_empleado       INTEGER NOT NULL,                -- FK → dim_empleados
    id_proyecto       INTEGER NOT NULL,                -- FK → dim_proyectos
    fecha             TEXT    NOT NULL,                -- FK → dim_calendario (fecha de la asignación)
    horas_asignadas   REAL    NOT NULL CHECK (horas_asignadas > 0),
    coste_hora        REAL    NOT NULL CHECK (coste_hora > 0),
    importe_facturado REAL    NOT NULL CHECK (importe_facturado >= 0),
    rol_en_proyecto   TEXT    NOT NULL,                -- rol del empleado en ese proyecto
    satisfaccion      INTEGER                          -- valoración cliente 1-5, puede ser NULL
        CHECK (satisfaccion BETWEEN 1 AND 5),

    FOREIGN KEY (id_empleado) REFERENCES dim_empleados(id_empleado),
    FOREIGN KEY (id_proyecto) REFERENCES dim_proyectos(id_proyecto),
    FOREIGN KEY (fecha)       REFERENCES dim_calendario(fecha)
);


-- ============================================================
-- ÍNDICES
-- Motivo: las consultas más frecuentes filtran y agrupan por
-- id_proyecto e id_empleado en fact_contratos. El índice
-- compuesto acelera JOINs y GROUP BY sobre estas columnas,
-- evitando full table scans en la tabla de hechos.
-- ============================================================

CREATE INDEX IF NOT EXISTS idx_fact_proyecto_empleado
    ON fact_contratos (id_proyecto, id_empleado);

-- Índice adicional en fecha para filtros temporales (EDA)
CREATE INDEX IF NOT EXISTS idx_fact_fecha
    ON fact_contratos (fecha);


-- ============================================================
-- VISTA DE NEGOCIO 1: v_resumen_contratos
-- Muestra cada contrato con los nombres descriptivos de todas
-- las dimensiones. Evita repetir JOINs en las consultas EDA.
-- ============================================================

CREATE VIEW IF NOT EXISTS v_resumen_contratos AS
SELECT
    fc.id_contrato,
    fc.fecha,
    dc.anio,
    dc.trimestre,
    dc.mes,
    e.nombre || ' ' || e.apellidos   AS empleado,
    e.cargo,
    dp.nombre                         AS departamento,
    p.nombre_proyecto,
    p.tipo_servicio,
    cl.nombre                         AS cliente,
    cl.sector,
    fc.rol_en_proyecto,
    fc.horas_asignadas,
    fc.coste_hora,
    fc.importe_facturado,
    fc.satisfaccion
FROM fact_contratos fc
INNER JOIN dim_empleados    e  ON fc.id_empleado = e.id_empleado
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
INNER JOIN dim_proyectos    p  ON fc.id_proyecto = p.id_proyecto
INNER JOIN dim_clientes     cl ON p.id_cliente   = cl.id_cliente
LEFT  JOIN dim_calendario   dc ON fc.fecha        = dc.fecha;


-- ============================================================
-- VISTA DE NEGOCIO 2: v_coste_por_departamento
-- Agrega el coste total y horas por departamento y trimestre.
-- Útil para el cuadro de mando de dirección de PeopleIT.
-- ============================================================

CREATE VIEW IF NOT EXISTS v_coste_por_departamento AS
SELECT
    dp.nombre                         AS departamento,
    dp.area,
    dc.anio,
    dc.trimestre,
    COUNT(fc.id_contrato)             AS num_asignaciones,
    SUM(fc.horas_asignadas)           AS total_horas,
    SUM(fc.importe_facturado)         AS total_facturado,
    ROUND(AVG(fc.satisfaccion), 2)    AS satisfaccion_media
FROM fact_contratos fc
INNER JOIN dim_empleados    e  ON fc.id_empleado    = e.id_empleado
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
LEFT  JOIN dim_calendario   dc ON fc.fecha           = dc.fecha
GROUP BY dp.nombre, dp.area, dc.anio, dc.trimestre;


-- ============================================================
-- FUNCIÓN ESCALAR (simulada como VIEW en SQLite)
-- SQLite no soporta CREATE FUNCTION en SQL puro.
-- La lógica equivalente se documenta aquí y se usa con CASE
-- en el EDA. En PostgreSQL sería una función pl/pgsql.
--
-- Función: clasificar_satisfaccion(valor INTEGER)
-- Devuelve: 'Alta' (4-5), 'Media' (3), 'Baja' (1-2), 'Sin datos'
--
-- Uso en consulta:
--   CASE
--     WHEN satisfaccion >= 4 THEN 'Alta'
--     WHEN satisfaccion = 3  THEN 'Media'
--     WHEN satisfaccion <= 2 THEN 'Baja'
--     ELSE 'Sin datos'
--   END AS nivel_satisfaccion
-- ============================================================

-- ============================================================
-- FIN DE 01_schema.sql
-- ============================================================
