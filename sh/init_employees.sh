#!/bin/bash
# ============================================================
#  init_employees.sh — restaura la DB Employees via psql
#  Usa sql/restore.sql (SQL plano) + los .dat en /dataset
#  Funciona tanto dentro del contenedor como en el host.
# ============================================================
set -e

# Desactivar paginación en psql para evitar bloqueos interactivos
export PAGER=cat

# Detectar si estamos ejecutando dentro del contenedor de Docker
INSIDE_CONTAINER=0
if [ -f /.dockerenv ] || { [ "$POSTGRES_USER" != "" ] && [ -x "$(command -v psql)" ]; }; then
    INSIDE_CONTAINER=1
fi

if [ "$INSIDE_CONTAINER" -eq 0 ]; then
    # Estamos en el host. Delegamos la ejecución al contenedor de Docker.
    if ! command -v docker >/dev/null 2>&1; then
        echo "❌ Error: 'docker' no está instalado o no está en el PATH del host."
        exit 1
    fi

    # Verificar si el contenedor postgres_db está activo
    CONTAINER_STATUS=$(docker inspect -f '{{.State.Running}}' postgres_db 2>/dev/null || true)
    if [ "$CONTAINER_STATUS" != "true" ]; then
        echo "❌ Error: El contenedor 'postgres_db' no está en ejecución."
        echo "👉 Por favor, inicia los servicios con: docker compose up -d"
        exit 1
    fi

    echo "🐳 Detectada ejecución desde el host. Delegando al contenedor 'postgres_db'..."
    # Ejecutamos el script dentro del contenedor pasándole todos los argumentos
    DOCKER_OPTS="-i"
    if [ -t 0 ] && [ -t 1 ]; then
        DOCKER_OPTS="-it"
    fi
    docker exec $DOCKER_OPTS postgres_db /docker-entrypoint-initdb.d/init_employees.sh "$@"
    exit $?
fi

# ── A partir de aquí, el código se ejecuta INSIDE el contenedor ─────────────────

USER="${POSTGRES_USER:-admin}"
DB_MAINTENANCE="${POSTGRES_DB:-masterdata}"
SQL_DIR="/sql"

# Analizar argumentos
FORCE_RESET=0
for arg in "$@"; do
    if [ "$arg" == "--force" ] || [ "$arg" == "-f" ] || [ "$arg" == "--reset" ]; then
        FORCE_RESET=1
    fi
done

# Verificar si la base de datos 'Employees' ya existe
DB_EXISTS=$(psql -U "$USER" -d "$DB_MAINTENANCE" -tAc "SELECT 1 FROM pg_database WHERE datname='Employees'" 2>/dev/null || echo "0")

if [ "$DB_EXISTS" == "1" ]; then
    if [ "$FORCE_RESET" -eq 1 ]; then
        echo ">>> ⚠️  [--force] Detectado. Eliminando base de datos 'Employees' existente..."
        # Usamos WITH (FORCE) para desconectar usuarios activos y poder eliminarla en PostgreSQL 13+
        psql -v ON_ERROR_STOP=1 --username "$USER" --dbname "$DB_MAINTENANCE" -c 'DROP DATABASE IF EXISTS "Employees" WITH (FORCE);'
    else
        echo ">>> [!] La base de datos 'Employees' ya existe y está lista."
        echo ">>> Para restablecerla y recrearla desde cero, ejecuta: ./sh/init_employees.sh --force"
        
        # Mostrar verificación de tablas existentes y salir con éxito
        echo ""
        echo ">>> 📊 Tablas actuales en 'Employees':"
        psql --username "$USER" --dbname "Employees" -c "
            SELECT tablename,
                   pg_size_pretty(pg_total_relation_size('public.'||tablename)) AS size
            FROM pg_tables
            WHERE schemaname = 'public'
            ORDER BY tablename;
        "
        exit 0
    fi
fi

# ── 1. Crear base de datos Employees ────────────────────────
echo ">>> [1/2] Creando database Employees..."
psql -v ON_ERROR_STOP=1 \
     --username "$USER" \
     --dbname   "$DB_MAINTENANCE" \
     -c 'CREATE DATABASE "Employees" WITH ENCODING = '"'"'UTF8'"'"';'

# ── 2. Restaurar con psql (SQL plano + COPY desde /dataset) ─
echo ">>> [2/2] Restaurando tablas desde $SQL_DIR/restore.sql ..."
psql -v ON_ERROR_STOP=1 \
     --username "$USER" \
     --dbname   "Employees" \
     -f "$SQL_DIR/restore.sql"

# ── Verificación final ───────────────────────────────────────
echo ""
echo ">>> ✅ Setup completo. Tablas restauradas:"
psql --username "$USER" --dbname "Employees" -c "
    SELECT tablename,
           pg_size_pretty(pg_total_relation_size('public.'||tablename)) AS size
    FROM pg_tables
    WHERE schemaname = 'public'
    ORDER BY tablename;
"
