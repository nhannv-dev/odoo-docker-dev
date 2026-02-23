#!/bin/bash
# ==============================================================================
# Reset Odoo Database (Drop and Recreate)
# ==============================================================================
# Usage: ./scripts/reset-db.sh <version> <database_name>
# Example: ./scripts/reset-db.sh 17 my_test_db
# ==============================================================================

set -e

VERSION=$1
DB_NAME=$2

if [ -z "$VERSION" ] || [ -z "$DB_NAME" ]; then
    echo "Usage: $0 <version> <database_name>"
    echo "Example: $0 17 my_test_db"
    exit 1
fi

POSTGRES_CONTAINER="odoo-postgres${VERSION}"

echo "========================================"
echo "Resetting Database"
echo "========================================"
echo "Database: ${DB_NAME}"
echo "Version: ${VERSION}"
echo ""

# Check if PostgreSQL container is running
if ! docker ps | grep -q "${POSTGRES_CONTAINER}"; then
    echo "Error: Container ${POSTGRES_CONTAINER} is not running"
    echo "Start it with: docker-compose up -d postgres${VERSION}"
    exit 1
fi

# Confirm action
read -p "This will DELETE all data in ${DB_NAME}. Continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

# Terminate connections
echo "Terminating active connections..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "
    SELECT pg_terminate_backend(pg_stat_activity.pid)
    FROM pg_stat_activity
    WHERE pg_stat_activity.datname = '${DB_NAME}'
    AND pid <> pg_backend_pid();
"

# Drop database
echo "Dropping database ${DB_NAME}..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "DROP DATABASE IF EXISTS ${DB_NAME};"

# Recreate database
echo "Creating database ${DB_NAME}..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "CREATE DATABASE ${DB_NAME} ENCODING 'UTF8' TEMPLATE template0;"

echo ""
echo "========================================"
echo "Database reset successfully!"
echo "========================================"
echo "Database ${DB_NAME} is now empty"
echo "Initialize it with: ./scripts/init-db.sh ${VERSION} ${DB_NAME}"
echo ""
