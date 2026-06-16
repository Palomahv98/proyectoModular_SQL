# PeopleIT — Proyecto SQL Master

## ¿Qué es PeopleIT?
Consultora tecnológica ficticia de RRHH que ofrece servicios de **Selección, Formación, Consultoría y Outsourcing IT** a empresas cliente en España.

---

## Configuración en VS Code (SQLite)

### 1. Instalar la extensión SQLite Viewer
En VS Code → Extensions (Ctrl+Shift+X) → buscar **"SQLite Viewer"** (de Florian Klampfer) → Instalar.

### 2. Instalar la extensión SQLite para ejecutar queries
Buscar **"SQLite"** (de alexcvzz) → Instalar.
Esta extensión te permite ejecutar SQL directamente desde VS Code.

### 3. Crear la base de datos
Abre la terminal integrada de VS Code (Ctrl+\`) y ejecuta:

```bash
# Instalar sqlite3 si no lo tienes (macOS)
brew install sqlite

# En Windows: descarga sqlite-tools desde https://sqlite.org/download.html
# y añade el ejecutable al PATH

# Crear la base de datos y ejecutar los scripts en orden:
sqlite3 peopleit.db < 01_schema.sql
sqlite3 peopleit.db < 02_data.sql
sqlite3 peopleit.db < 03_eda.sql
```

### 4. Abrir la base de datos en VS Code
- Pulsa `Ctrl+Shift+P` → escribe **"SQLite: Open Database"**
- Selecciona el archivo `peopleit.db`
- En el panel izquierdo aparecerá **SQLite Explorer** con todas las tablas

### 5. Ejecutar queries
- Abre cualquier archivo `.sql`
- Selecciona una query
- Pulsa `Ctrl+Shift+P` → **"SQLite: Run Query"**

---

## Modelo de datos (Esquema estrella)

```
                    dim_calendario
                         |
dim_departamentos         |
       |          fact_contratos ──── dim_proyectos ──── dim_clientes
       |                 |
  dim_empleados ─────────┘
```

| Tabla | Tipo | Descripción |
|---|---|---|
| `fact_contratos` | Hechos | Asignación de empleado a proyecto en una fecha |
| `dim_empleados` | Dimensión | Empleados internos de PeopleIT |
| `dim_proyectos` | Dimensión | Proyectos contratados por clientes |
| `dim_clientes` | Dimensión | Empresas cliente |
| `dim_departamentos` | Dimensión | Departamentos internos |
| `dim_calendario` | Dimensión | Tabla de fechas para análisis temporal |

---

## Insights principales

1. **Banco Digital SAU** y **FinTech Partners** son los clientes que más facturación generan
2. **Consultoría IT** tiene la mayor satisfacción media (4.6/5) entre todos los servicios
3. **Sara Jiménez** (Consultora Senior) es la empleada más rentable: ratio facturado/salario de 4.2x
4. El **Q3 2024** fue el trimestre de mayor facturación, con pico en julio-agosto
5. Hay **3 empleados activos sin asignaciones en 2025** → riesgo de subutilización

---

## Archivos del proyecto

| Archivo | Descripción |
|---|---|
| `01_schema.sql` | Creación de tablas, índices, vistas y estructura |
| `02_data.sql` | Inserción de datos y operaciones DML |
| `03_eda.sql` | EDA completo: limpieza, análisis y consultas de negocio |
| `README.md` | Este archivo |
