#!/bin/bash
# Entrypoint simplificado para el laboratorio de copias de seguridad.
# Basado en el patrón del laboratorio Tema 2.
set -Eeuo pipefail

DATADIR=/var/lib/mysql
SOCKET=/var/run/mysqld/mysqld.sock
INIT_DIR=/docker-entrypoint-initdb.d

# --- Asegurar directorios ---
mkdir -p /var/run/mysqld /var/log/mysql
chown -R mysql:mysql /var/run/mysqld /var/log/mysql

# --- Función para arrancar servidor temporal ---
start_temp_server() {
    echo "Starting temporary server for initialization..."
    mysqld --user=mysql --datadir="$DATADIR" --socket="$SOCKET" \
           --skip-networking --skip-log-bin &
    MYSQLD_PID=$!

    # Esperar a que el socket esté disponible
    for i in $(seq 1 60); do
        if [ -S "$SOCKET" ]; then
            sleep 1
            break
        fi
        sleep 1
    done
}

# --- Inicializar el directorio de datos si está vacío ---
if [ ! -f "$DATADIR/ibdata1" ] && [ ! -f "$DATADIR/mysql.ibd" ]; then
    echo "Initializing data directory..."
    mysqld --initialize-insecure --user=mysql --datadir="$DATADIR" 2>&1
    echo "Data directory initialized."

    start_temp_server

    # --- Configurar credenciales root ---
    ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-change_me_root}"
    mysql --socket="$SOCKET" -u root <<-EOSQL
        ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PASSWORD}';
        CREATE USER IF NOT EXISTS 'root'@'%' IDENTIFIED BY '${ROOT_PASSWORD}';
        GRANT ALL PRIVILEGES ON *.* TO 'root'@'%' WITH GRANT OPTION;
        FLUSH PRIVILEGES;
EOSQL

    # --- Crear usuario alumno si se ha definido ---
    if [ -n "${MYSQL_USER:-}" ] && [ -n "${MYSQL_PASSWORD:-}" ]; then
        mysql --socket="$SOCKET" -u root -p"${ROOT_PASSWORD}" <<-EOSQL
            CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
            GRANT ALL PRIVILEGES ON *.* TO '${MYSQL_USER}'@'%' WITH GRANT OPTION;
            FLUSH PRIVILEGES;
EOSQL
    fi

    # --- Ejecutar scripts de inicialización si existen ---
    if [ -d "$INIT_DIR" ]; then
        for f in "$INIT_DIR"/*.sql; do
            [ -e "$f" ] || continue
            echo "Running init script: $f"
            mysql --socket="$SOCKET" -u root -p"${ROOT_PASSWORD}" < "$f"
        done
    fi

    # --- Detener servidor temporal ---
    mysqladmin --socket="$SOCKET" -u root -p"${ROOT_PASSWORD}" shutdown 2>/dev/null || true
    wait "$MYSQLD_PID" 2>/dev/null || true

    echo "Initialization complete. Starting MySQL server..."
else
    echo "Data directory already initialized. Starting MySQL server..."
fi

# --- Arrancar servidor principal ---
exec mysqld --user=mysql --datadir="$DATADIR" --socket="$SOCKET"
