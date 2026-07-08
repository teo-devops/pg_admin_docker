# 🎓 Lab de Base de Datos para Enseñanza de MCP (Model Context Protocol)

Este laboratorio proporciona un entorno dockerizado completo de PostgreSQL y pgAdmin, precargado con el dataset de muestra **Employees** (más de 70,000 registros). Está especialmente diseñado y optimizado para enseñar y experimentar con la integración de bases de datos utilizando **Model Context Protocol (MCP)**.

---

## 🚀 Inicio Rápido (Quick Start)

### 1. Levantar los Contenedores
Inicia los servicios en segundo plano usando Docker Compose:
```bash
docker compose up -d
```

### 2. Inicializar o Verificar la Base de Datos
Hemos optimizado el script de inicialización para que puedas ejecutarlo directamente desde tu terminal en el host:
```bash
./sh/init_employees.sh
```
* **Comportamiento inteligente:** El script detectará que estás en tu máquina local (host), se conectará automáticamente al contenedor `postgres_db`, verificará si la base de datos `Employees` existe, mostrará su estado y el tamaño de las tablas sin alterar tus datos existentes.

### 3. Restablecer / Recrear desde Cero (Didáctico)
Si durante tus clases o prácticas quieres limpiar la base de datos y volver al estado inicial puro:
```bash
./sh/init_employees.sh --force
```
* **Fuerza Bruta Controlada:** Esta opción desconectará automáticamente cualquier sesión activa (como pgAdmin o el servidor MCP) mediante comandos `WITH (FORCE)` de PostgreSQL 13+, eliminará la base de datos `Employees`, la volverá a crear y cargará todos los registros originales desde los archivos `.dat` en segundos.

### 4. Limpieza y Restablecimiento del Entorno
Para apagar el laboratorio o realizar una limpieza profunda de los recursos de Docker, utiliza el script interactivo incluido:
```bash
./sh/cleanup.sh
```
* **Opciones avanzadas:**
  * `./sh/cleanup.sh --soft` o `-s`: Detiene los contenedores y la red de Docker, pero conserva intactos los datos de PostgreSQL y pgAdmin. Recomendado para pausas rápidas de trabajo.
  * `./sh/cleanup.sh --hard` o `-h`: Detiene los contenedores, redes y **elimina todos los volúmenes de datos**. Esto vacía por completo la base de datos para dejar tu máquina local sin almacenamiento residual.

---

## 🛠️ Arquitectura del Lab

El entorno se compone de tres elementos clave:

1. **PostgreSQL 16 (`postgres_db`):** Base de datos principal expuesta en el puerto local `5432`.
2. **pgAdmin 4 (`pgadmin_ui`):** Interfaz gráfica de administración web expuesta en el puerto `8080`.
3. **Dataset (`dataset/` & `sql/`):** Estructura relacional con 6 tablas principales:
   * `employees`: Datos personales de los trabajadores.
   * `departments`: Catálogo de áreas/departamentos.
   * `dept_emp` y `dept_manager`: Tablas relacionales de pertenencia y liderazgo.
   * `salaries` y `titles`: Historial de remuneraciones y cargos.

---

## 🧑‍💻 Conexión Manual y pgAdmin

### Acceder a pgAdmin
1. Abre tu navegador en [http://localhost:8080](http://localhost:8080).
2. Inicia sesión con las credenciales de tu archivo `.env` (Por defecto: `admin@admin.com` / `admin123`).
3. Registra un nuevo servidor en pgAdmin con los siguientes datos:
   * **Host:** `db` (nombre de servicio dentro de la red Docker) o `localhost` (si te conectas desde fuera del contenedor).
   * **Port:** `5432`
   * **Username:** `admin` (o tu `POSTGRES_USER`)
   * **Password:** `admin123` (o tu `POSTGRES_PASSWORD`)
   * **Maintenance database:** `masterdata` (o tu `POSTGRES_DB`)

---

## 🔌 Integración con MCP (Model Context Protocol)

Este repositorio incluye una configuración lista para usar con el servidor oficial `@modelcontextprotocol/server-postgres`.

### Configuración del MCP Server
El servidor de integración MCP está ubicado fuera de este directorio de Docker (bajo `/home/i2cat/Masterdata/.gemini/mcp-servers/postgres-mcp/`) y está configurado para conectarse directamente a esta base de datos a través de la URI:
```string
postgresql://admin:admin123@localhost:5432/Employees
```

### ¿Cómo interactúa el Agente de IA con este Lab?
Cuando el servidor MCP está activo, el modelo de lenguaje (LLM) recibe un juego de herramientas (tools) potentes como:
* `query`: Ejecutar consultas de lectura (SELECT) seguras.
* `list_tables`: Listar todas las tablas disponibles de la base de datos.
* `describe_table`: Ver las columnas, tipos de datos y restricciones de una tabla específica.

---

## 📖 Actividades Didácticas Sugeridas (Enseñanza de MCP)

Prueba a realizar las siguientes preguntas al asistente de IA que use tu MCP para ver cómo genera y ejecuta SQL de manera autónoma sobre el dataset real:

### 🌟 Nivel Básico: Exploración de Datos
> *"¿Cuántos empleados hay registrados en total en la empresa y cuántos son hombres frente a mujeres?"*
* **Lo que hace el MCP:** Ejecuta un `SELECT gender, count(*) FROM employees GROUP BY gender;` para dar una respuesta precisa basada en los 71,782 registros.

### 📈 Nivel Medio: Relaciones y Joins
> *"¿Cuál es el salario promedio actual de los empleados que pertenecen al departamento de 'Marketing'?"*
* **Lo que hace el MCP:** Genera un JOIN complejo entre `employees`, `salaries`, `dept_emp` y `departments`, filtra por el nombre de departamento y calcula el promedio en tiempo real.

### 🏆 Nivel Avanzado: Análisis Temporal e Histórico
> *"Dime quiénes han sido los managers del departamento de 'Sales' (Ventas) a lo largo del tiempo, mostrando sus nombres y el período en el que lideraron."*
* **Lo que hace el MCP:** Consulta e interpreta la tabla `dept_manager` unida a `departments` y `employees` para ordenar cronológicamente los liderazgos.
