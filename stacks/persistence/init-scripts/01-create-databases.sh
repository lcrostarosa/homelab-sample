#!/bin/bash
# =============================================================================
# PostgreSQL Initialization Script
# =============================================================================
# Creates databases and users for all services that share this PostgreSQL instance.
# This script runs automatically on first container start.
# =============================================================================

set -e

# Function to create database and user
create_db_and_user() {
    local db_name=$1
    local db_user=$2
    local db_password=$3
    local extensions=${4:-}

    echo "Creating database: $db_name with user: $db_user"

    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
        -- Create user if not exists
        DO \$\$
        BEGIN
            IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = '$db_user') THEN
                CREATE USER $db_user WITH PASSWORD '$db_password';
            END IF;
        END
        \$\$;

        -- Create database if not exists
        SELECT 'CREATE DATABASE $db_name OWNER $db_user'
        WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$db_name')\gexec

        -- Grant privileges
        GRANT ALL PRIVILEGES ON DATABASE $db_name TO $db_user;
EOSQL

    # Install extensions if specified
    if [ -n "$extensions" ]; then
        IFS=',' read -ra EXT_ARRAY <<< "$extensions"
        for ext in "${EXT_ARRAY[@]}"; do
            echo "Installing extension $ext in database $db_name"
            psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$db_name" <<-EOSQL
                CREATE EXTENSION IF NOT EXISTS $ext;
EOSQL
        done
    fi

    echo "Database $db_name created successfully!"
}

# =============================================================================
# Create Databases
# =============================================================================

# Paperless-ngx
if [ -n "${PAPERLESS_DB_PASSWORD:-}" ]; then
    create_db_and_user "paperless" "paperless" "$PAPERLESS_DB_PASSWORD"
fi

# Immich (requires pgvector for ML features)
if [ -n "${IMMICH_DB_PASSWORD:-}" ]; then
    create_db_and_user "immich" "immich" "$IMMICH_DB_PASSWORD" "vector,earthdistance,cube"
fi

# Nextcloud
if [ -n "${NEXTCLOUD_DB_PASSWORD:-}" ]; then
    create_db_and_user "nextcloud" "nextcloud" "$NEXTCLOUD_DB_PASSWORD"
fi

# Vaultwarden (optional, can also use SQLite)
if [ -n "${VAULTWARDEN_DB_PASSWORD:-}" ]; then
    create_db_and_user "vaultwarden" "vaultwarden" "$VAULTWARDEN_DB_PASSWORD"
fi

# Grafana
if [ -n "${GRAFANA_DB_PASSWORD:-}" ]; then
    create_db_and_user "grafana" "grafana" "$GRAFANA_DB_PASSWORD"
fi

echo "All databases initialized successfully!"
