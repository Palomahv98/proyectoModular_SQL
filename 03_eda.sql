-- ============================================================
-- PROYECTO SQL: PeopleIT - Consultora Tecnológica de RRHH
-- Archivo: 03_eda.sql
-- Descripción: Análisis Exploratorio de Datos (EDA) completo.
--              Limpieza, validación, métricas y insights de negocio.
-- Motor: SQLite
-- IMPORTANTE: Ejecutar DESPUÉS de 01_schema.sql y 02_data.sql
-- ============================================================


-- ============================================================
-- SECCIÓN A: CALIDAD DE DATOS Y LIMPIEZA
-- ============================================================

-- ----------------------------------------------------------
-- A.1 Detectar valores NULL en campos clave de fact_contratos
-- Insight: Las asignaciones sin satisfacción no pueden incluirse
-- en rankings de calidad. Cuantificamos el problema.
-- ----------------------------------------------------------
SELECT
    COUNT(*)                                           AS total_registros,
    COUNT(satisfaccion)                                AS con_satisfaccion,
    COUNT(*) - COUNT(satisfaccion)                     AS sin_satisfaccion,
    ROUND(
        (COUNT(*) - COUNT(satisfaccion)) * 100.0 / COUNT(*), 1
    )                                                  AS pct_nulos
FROM fact_contratos;


-- ----------------------------------------------------------
-- A.2 UPDATE: Rellenar satisfacción nula con la media del proyecto
-- Usamos subquery escalar para calcular la media por proyecto.
-- Esto preserva el contexto del cliente en la valoración.
-- ----------------------------------------------------------
UPDATE fact_contratos
SET satisfaccion = (
    SELECT CAST(ROUND(AVG(f2.satisfaccion)) AS INTEGER)
    FROM fact_contratos f2
    WHERE f2.id_proyecto = fact_contratos.id_proyecto
      AND f2.satisfaccion IS NOT NULL
)
WHERE satisfaccion IS NULL;

-- Verificamos que ya no hay nulos
SELECT COUNT(*) AS nulos_restantes
FROM fact_contratos
WHERE satisfaccion IS NULL;


-- ----------------------------------------------------------
-- A.3 Detectar posibles duplicados en fact_contratos
-- Un duplicado sería: mismo empleado, mismo proyecto y misma fecha.
-- Usamos GROUP BY + HAVING para encontrarlos.
-- ----------------------------------------------------------
SELECT
    id_empleado,
    id_proyecto,
    fecha,
    COUNT(*) AS num_registros
FROM fact_contratos
GROUP BY id_empleado, id_proyecto, fecha
HAVING COUNT(*) > 1;
-- Resultado esperado: 0 filas (sin duplicados reales)


-- ----------------------------------------------------------
-- A.4 Detectar duplicados con función ventana RANK()
-- Alternativa más expresiva para auditoría de duplicados.
-- ----------------------------------------------------------
SELECT *
FROM (
    SELECT
        id_contrato,
        id_empleado,
        id_proyecto,
        fecha,
        RANK() OVER (
            PARTITION BY id_empleado, id_proyecto, fecha
            ORDER BY id_contrato
        ) AS rk
    FROM fact_contratos
) ranked
WHERE rk > 1;


-- ----------------------------------------------------------
-- A.5 Outliers: Detectar importe_facturado fuera de rango
-- Un importe negativo o superior a 50.000€ en una sola
-- asignación sería sospechoso para PeopleIT.
-- ----------------------------------------------------------
SELECT
    id_contrato,
    id_empleado,
    id_proyecto,
    horas_asignadas,
    coste_hora,
    importe_facturado
FROM fact_contratos
WHERE importe_facturado < 0
   OR importe_facturado > 50000;
-- En nuestros datos no hay outliers; si los hubiera los revisaríamos


-- ----------------------------------------------------------
-- A.6 Verificar consistencia: importe = horas * coste_hora
-- Detecta registros donde el importe facturado no cuadra.
-- ----------------------------------------------------------
SELECT
    id_contrato,
    horas_asignadas,
    coste_hora,
    importe_facturado,
    ROUND(horas_asignadas * coste_hora, 2)           AS importe_calculado,
    ROUND(importe_facturado - horas_asignadas * coste_hora, 2) AS diferencia
FROM fact_contratos
WHERE ROUND(importe_facturado, 2) <> ROUND(horas_asignadas * coste_hora, 2);


-- ----------------------------------------------------------
-- A.7 Validar tipos de fecha (campo texto en SQLite)
-- Detecta fechas con formato incorrecto (no YYYY-MM-DD).
-- ----------------------------------------------------------
SELECT fecha
FROM dim_calendario
WHERE fecha NOT GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]';

-- Lo mismo para las fechas de proyectos
SELECT id_proyecto, fecha_inicio, fecha_fin
FROM dim_proyectos
WHERE fecha_inicio NOT GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]';


-- ----------------------------------------------------------
-- A.8 Outliers en salarios: detectar salarios fuera de banda
-- Para una consultora IT en España, rangos 25k-100k son normales.
-- ----------------------------------------------------------
SELECT
    nombre || ' ' || apellidos AS empleado,
    cargo,
    salario_base
FROM dim_empleados
WHERE salario_base < 25000
   OR salario_base > 100000;


-- ============================================================
-- SECCIÓN B: EDA DESCRIPTIVO — ENTENDER LOS DATOS
-- ============================================================

-- ----------------------------------------------------------
-- B.1 Visión general del modelo: cuántos registros tiene cada tabla
-- ----------------------------------------------------------
SELECT 'dim_departamentos' AS tabla, COUNT(*) AS registros FROM dim_departamentos
UNION ALL SELECT 'dim_clientes',   COUNT(*) FROM dim_clientes
UNION ALL SELECT 'dim_proyectos',  COUNT(*) FROM dim_proyectos
UNION ALL SELECT 'dim_empleados',  COUNT(*) FROM dim_empleados
UNION ALL SELECT 'dim_calendario', COUNT(*) FROM dim_calendario
UNION ALL SELECT 'fact_contratos', COUNT(*) FROM fact_contratos;


-- ----------------------------------------------------------
-- B.2 Estadísticas descriptivas de las métricas de la fact table
-- COUNT, SUM, AVG, MIN, MAX para tener una foto del negocio.
-- ----------------------------------------------------------
SELECT
    COUNT(*)                              AS num_asignaciones,
    SUM(horas_asignadas)                  AS total_horas,
    ROUND(AVG(horas_asignadas), 1)        AS media_horas,
    MIN(horas_asignadas)                  AS min_horas,
    MAX(horas_asignadas)                  AS max_horas,
    ROUND(SUM(importe_facturado), 2)      AS total_facturado,
    ROUND(AVG(importe_facturado), 2)      AS ticket_medio,
    ROUND(AVG(coste_hora), 2)             AS coste_hora_medio,
    ROUND(AVG(satisfaccion), 2)           AS satisfaccion_media
FROM fact_contratos;


-- ----------------------------------------------------------
-- B.3 Distribución de proyectos por tipo de servicio
-- Vemos qué línea de negocio genera más actividad.
-- ----------------------------------------------------------
SELECT
    tipo_servicio,
    COUNT(*)                              AS num_proyectos,
    SUM(presupuesto)                      AS presupuesto_total,
    ROUND(AVG(presupuesto), 0)            AS presupuesto_medio
FROM dim_proyectos
GROUP BY tipo_servicio
ORDER BY presupuesto_total DESC;


-- ----------------------------------------------------------
-- B.4 Empleados activos vs bajas por departamento
-- Uso de CASE para clasificar estado del empleado.
-- ----------------------------------------------------------
SELECT
    dp.nombre                             AS departamento,
    COUNT(*)                              AS total_empleados,
    SUM(CASE WHEN e.activo = 1 THEN 1 ELSE 0 END) AS activos,
    SUM(CASE WHEN e.activo = 0 THEN 1 ELSE 0 END) AS bajas
FROM dim_empleados e
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
GROUP BY dp.nombre
ORDER BY total_empleados DESC;


-- ----------------------------------------------------------
-- B.5 Conversión de tipo: calcular antigüedad de empleados
-- Las fechas están en TEXT; usamos CAST y funciones de fecha
-- para calcular los años de antigüedad de cada empleado.
-- ----------------------------------------------------------
SELECT
    nombre || ' ' || apellidos            AS empleado,
    cargo,
    fecha_alta,
    CAST(
        (julianday('now') - julianday(fecha_alta)) / 365.25
    AS INTEGER)                           AS anios_antiguedad,
    CASE
        WHEN activo = 0 THEN 'Baja'
        ELSE 'Activo'
    END                                   AS estado
FROM dim_empleados
ORDER BY anios_antiguedad DESC;


-- ============================================================
-- SECCIÓN C: CONSULTAS ANALÍTICAS DE NEGOCIO
-- ============================================================

-- ----------------------------------------------------------
-- INSIGHT 1: ¿Qué clientes generan más ingresos para PeopleIT?
-- Ranking de clientes por facturación total con JOIN múltiple.
-- Permite identificar las cuentas más estratégicas.
-- ----------------------------------------------------------
SELECT
    cl.nombre                             AS cliente,
    cl.sector,
    COUNT(DISTINCT p.id_proyecto)         AS num_proyectos,
    COUNT(fc.id_contrato)                 AS num_asignaciones,
    SUM(fc.horas_asignadas)               AS total_horas,
    ROUND(SUM(fc.importe_facturado), 2)   AS total_facturado,
    ROUND(AVG(fc.satisfaccion), 2)        AS satisfaccion_media
FROM fact_contratos fc
INNER JOIN dim_proyectos    p  ON fc.id_proyecto = p.id_proyecto
INNER JOIN dim_clientes     cl ON p.id_cliente   = cl.id_cliente
GROUP BY cl.nombre, cl.sector
ORDER BY total_facturado DESC;


-- ----------------------------------------------------------
-- INSIGHT 2: ¿Cuál es la evolución trimestral de facturación?
-- Análisis temporal para detectar estacionalidad del negocio.
-- JOIN con dim_calendario para obtener dimensión temporal.
-- ----------------------------------------------------------
SELECT
    dc.anio,
    dc.trimestre,
    COUNT(fc.id_contrato)                 AS asignaciones,
    SUM(fc.horas_asignadas)               AS total_horas,
    ROUND(SUM(fc.importe_facturado), 2)   AS facturacion,
    ROUND(AVG(fc.satisfaccion), 2)        AS satisfaccion_media
FROM fact_contratos fc
LEFT JOIN dim_calendario dc ON fc.fecha = dc.fecha
GROUP BY dc.anio, dc.trimestre
ORDER BY dc.anio, dc.trimestre;


-- ----------------------------------------------------------
-- INSIGHT 3: ¿Quiénes son los empleados más rentables?
-- Ranking de empleados por facturación generada.
-- Clave para decisiones de retención y bonus.
-- ----------------------------------------------------------
SELECT
    e.nombre || ' ' || e.apellidos        AS empleado,
    dp.nombre                             AS departamento,
    e.cargo,
    COUNT(fc.id_contrato)                 AS num_asignaciones,
    SUM(fc.horas_asignadas)               AS total_horas,
    ROUND(SUM(fc.importe_facturado), 2)   AS total_facturado,
    ROUND(SUM(fc.importe_facturado) /
          SUM(fc.horas_asignadas), 2)     AS rentabilidad_hora
FROM fact_contratos fc
INNER JOIN dim_empleados    e  ON fc.id_empleado    = e.id_empleado
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
GROUP BY e.id_empleado, e.nombre, e.apellidos, dp.nombre, e.cargo
ORDER BY total_facturado DESC;


-- ----------------------------------------------------------
-- INSIGHT 4: Análisis de satisfacción por tipo de servicio
-- ¿Qué línea de negocio satisface más a los clientes?
-- Usamos la función clasificar_satisfaccion con CASE.
-- ----------------------------------------------------------
SELECT
    p.tipo_servicio,
    COUNT(fc.id_contrato)                 AS asignaciones,
    ROUND(AVG(fc.satisfaccion), 2)        AS satisfaccion_media,
    MIN(fc.satisfaccion)                  AS min_satisfaccion,
    MAX(fc.satisfaccion)                  AS max_satisfaccion,
    CASE
        WHEN AVG(fc.satisfaccion) >= 4 THEN 'Alta'
        WHEN AVG(fc.satisfaccion) >= 3 THEN 'Media'
        ELSE 'Baja'
    END                                   AS nivel_satisfaccion
FROM fact_contratos fc
INNER JOIN dim_proyectos p ON fc.id_proyecto = p.id_proyecto
GROUP BY p.tipo_servicio
ORDER BY satisfaccion_media DESC;


-- ----------------------------------------------------------
-- INSIGHT 5: CTE encadenada — Rentabilidad vs coste de empleados
-- ¿Cuánto genera cada empleado en relación a su salario?
-- Ratio facturado/salario como proxy de rentabilidad RRHH.
-- ----------------------------------------------------------
WITH facturacion_empleado AS (
    -- CTE 1: total facturado por empleado
    SELECT
        id_empleado,
        ROUND(SUM(importe_facturado), 2)  AS total_facturado,
        SUM(horas_asignadas)              AS total_horas
    FROM fact_contratos
    GROUP BY id_empleado
),
empleados_enriquecidos AS (
    -- CTE 2: añadir datos del empleado y calcular ratio
    SELECT
        e.nombre || ' ' || e.apellidos    AS empleado,
        e.cargo,
        dp.nombre                         AS departamento,
        e.salario_base,
        fe.total_facturado,
        fe.total_horas,
        ROUND(fe.total_facturado / e.salario_base, 2) AS ratio_rentabilidad
    FROM facturacion_empleado fe
    INNER JOIN dim_empleados    e  ON fe.id_empleado    = e.id_empleado
    INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
)
SELECT *
FROM empleados_enriquecidos
ORDER BY ratio_rentabilidad DESC;


-- ----------------------------------------------------------
-- INSIGHT 6: Funciones ventana — Ranking por departamento
-- ¿Quién es el top performer dentro de cada departamento?
-- RANK() OVER PARTITION BY para rankear sin colapsar filas.
-- ----------------------------------------------------------
SELECT *
FROM (
    SELECT
        dp.nombre                             AS departamento,
        e.nombre || ' ' || e.apellidos        AS empleado,
        ROUND(SUM(fc.importe_facturado), 2)   AS facturado,
        ROUND(AVG(fc.satisfaccion), 2)        AS satisfaccion_media,
        RANK() OVER (
            PARTITION BY dp.nombre
            ORDER BY SUM(fc.importe_facturado) DESC
        )                                     AS ranking_depto
    FROM fact_contratos fc
    INNER JOIN dim_empleados    e  ON fc.id_empleado    = e.id_empleado
    INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
    GROUP BY dp.nombre, e.id_empleado, e.nombre, e.apellidos
) ranked
WHERE ranking_depto <= 2   -- top 2 por departamento
ORDER BY departamento, ranking_depto;


-- ----------------------------------------------------------
-- INSIGHT 7: LEFT JOIN — Empleados sin asignaciones en 2025
-- Detecta empleados activos que no han trabajado en proyectos
-- en 2025. Alerta de subutilización de plantilla.
-- ----------------------------------------------------------
SELECT
    e.nombre || ' ' || e.apellidos        AS empleado,
    e.cargo,
    dp.nombre                             AS departamento,
    e.fecha_alta
FROM dim_empleados e
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
LEFT JOIN (
    -- Subquery: empleados con al menos una asignación en 2025
    SELECT DISTINCT fc.id_empleado
    FROM fact_contratos fc
    INNER JOIN dim_calendario dc ON fc.fecha = dc.fecha
    WHERE dc.anio = 2025
) asig_2025 ON e.id_empleado = asig_2025.id_empleado
WHERE e.activo = 1
  AND asig_2025.id_empleado IS NULL
ORDER BY dp.nombre;


-- ----------------------------------------------------------
-- INSIGHT 8: Proyectos que superaron o van a superar presupuesto
-- Compara lo facturado hasta ahora vs el presupuesto del proyecto.
-- Alerta temprana de desviación presupuestaria.
-- ----------------------------------------------------------
WITH facturado_por_proyecto AS (
    SELECT
        id_proyecto,
        SUM(importe_facturado)            AS total_facturado
    FROM fact_contratos
    GROUP BY id_proyecto
)
SELECT
    p.nombre_proyecto,
    cl.nombre                             AS cliente,
    p.tipo_servicio,
    p.estado,
    p.presupuesto,
    ROUND(fp.total_facturado, 2)          AS facturado_actual,
    ROUND(fp.total_facturado / p.presupuesto * 100, 1) AS pct_consumido,
    CASE
        WHEN fp.total_facturado > p.presupuesto THEN '⚠ SOBREPASADO'
        WHEN fp.total_facturado / p.presupuesto > 0.8 THEN '⚡ ALERTA 80%'
        ELSE '✓ OK'
    END                                   AS estado_presupuesto
FROM dim_proyectos p
INNER JOIN dim_clientes          cl ON p.id_cliente   = cl.id_cliente
INNER JOIN facturado_por_proyecto fp ON p.id_proyecto = fp.id_proyecto
ORDER BY pct_consumido DESC;


-- ----------------------------------------------------------
-- INSIGHT 9: Vista materializada de negocio — Resumen mensual
-- Usa la vista v_resumen_contratos para evitar repetir JOINs.
-- Muestra la facturación mensual por tipo de servicio.
-- ----------------------------------------------------------
SELECT
    anio,
    mes,
    tipo_servicio,
    COUNT(*)                              AS asignaciones,
    SUM(horas_asignadas)                  AS horas_totales,
    ROUND(SUM(importe_facturado), 2)      AS facturacion,
    ROUND(AVG(satisfaccion), 2)           AS satisfaccion
FROM v_resumen_contratos
GROUP BY anio, mes, tipo_servicio
ORDER BY anio, mes, facturacion DESC;


-- ----------------------------------------------------------
-- INSIGHT 10: Acumulado de facturación con función ventana
-- SUM() OVER para ver la progresión acumulada del negocio.
-- Útil para gráficas de crecimiento en presentaciones.
-- ----------------------------------------------------------
WITH facturacion_mensual AS (
    SELECT
        dc.anio,
        dc.mes,
        ROUND(SUM(fc.importe_facturado), 2) AS facturacion_mes
    FROM fact_contratos fc
    LEFT JOIN dim_calendario dc ON fc.fecha = dc.fecha
    GROUP BY dc.anio, dc.mes
)
SELECT
    anio,
    mes,
    facturacion_mes,
    ROUND(
        SUM(facturacion_mes) OVER (
            PARTITION BY anio
            ORDER BY mes
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ), 2
    )                                     AS facturacion_acumulada_anio
FROM facturacion_mensual
ORDER BY anio, mes;


-- ----------------------------------------------------------
-- INSIGHT 11: Antigüedad media por departamento y rotación
-- Combina funciones de fecha con agregaciones.
-- KPI clave de RRHH: a mayor antigüedad, menor rotación.
-- ----------------------------------------------------------
SELECT
    dp.nombre                             AS departamento,
    COUNT(e.id_empleado)                  AS total_empleados,
    SUM(CASE WHEN e.activo = 1 THEN 1 ELSE 0 END) AS activos,
    ROUND(
        AVG(
            CAST((julianday('now') - julianday(e.fecha_alta)) / 365.25 AS REAL)
        ), 1
    )                                     AS antiguedad_media_anios,
    ROUND(e.salario_base, 0)              AS salario_referencia
FROM dim_empleados e
INNER JOIN dim_departamentos dp ON e.id_departamento = dp.id_departamento
GROUP BY dp.nombre, e.salario_base   -- salario_base como referencia del grupo
ORDER BY antiguedad_media_anios DESC;


-- ----------------------------------------------------------
-- INSIGHT 12: Subquery correlacionada — Empleado más rentable
-- por sector de cliente. Responde: ¿qué perfil domina en banca,
-- retail, etc.? Útil para configurar equipos por vertical.
-- ----------------------------------------------------------
SELECT
    cl.sector,
    e.nombre || ' ' || e.apellidos        AS empleado_top,
    e.cargo,
    ROUND(SUM(fc.importe_facturado), 2)   AS facturado_en_sector
FROM fact_contratos fc
INNER JOIN dim_proyectos    p  ON fc.id_proyecto = p.id_proyecto
INNER JOIN dim_clientes     cl ON p.id_cliente   = cl.id_cliente
INNER JOIN dim_empleados    e  ON fc.id_empleado = e.id_empleado
GROUP BY cl.sector, e.id_empleado, e.nombre, e.apellidos, e.cargo
HAVING SUM(fc.importe_facturado) = (
    -- Subquery correlacionada: máximo facturado en ese sector
    SELECT MAX(sub_total)
    FROM (
        SELECT SUM(fc2.importe_facturado) AS sub_total
        FROM fact_contratos fc2
        INNER JOIN dim_proyectos p2 ON fc2.id_proyecto = p2.id_proyecto
        INNER JOIN dim_clientes cl2 ON p2.id_cliente   = cl2.id_cliente
        WHERE cl2.sector = cl.sector
        GROUP BY fc2.id_empleado
    )
)
ORDER BY facturado_en_sector DESC;


-- ----------------------------------------------------------
-- COMPROBACIÓN FINAL: Consulta sobre las dos vistas de negocio
-- v_resumen_contratos y v_coste_por_departamento
-- ----------------------------------------------------------

-- Vista 1: Top 5 contratos por importe
SELECT empleado, cliente, nombre_proyecto, importe_facturado, satisfaccion
FROM v_resumen_contratos
ORDER BY importe_facturado DESC
LIMIT 5;

-- Vista 2: Departamento más rentable por trimestre
SELECT departamento, anio, trimestre, total_facturado, satisfaccion_media
FROM v_coste_por_departamento
ORDER BY total_facturado DESC;


-- ============================================================
-- FIN DE 03_eda.sql
-- PeopleIT — Proyecto SQL Master Data Analytics
-- ============================================================
