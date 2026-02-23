#!/bin/bash
# ==============================================================================
# Restore Odoo Database from Backup
# ==============================================================================
# Usage: ./scripts/restore-db.sh <version> <database_name> <backup_file>
# Example: ./scripts/restore-db.sh 17 my_test_db ./backups/my_test_db_v17_20240223.sql
# ==============================================================================

set -e

VERSION=$1
DB_NAME=$2
BACKUP_FILE=$3

if [ -z "$VERSION" ] || [ -z "$DB_NAME" ] || [ -z "$BACKUP_FILE" ]; then
    echo "Usage: $0 <version> <database_name> <backup_file>"
    echo "Example: $0 17 my_test_db ./backups/my_test_db_v17_20240223.sql"
    exit 1
fi

POSTGRES_CONTAINER="odoo-postgres${VERSION}"

echo "========================================"
echo "Restoring Odoo Database"
echo "========================================"
echo "Database: ${DB_NAME}"
echo "Version: ${VERSION}"
echo "Backup file: ${BACKUP_FILE}"
echo ""

# Check if backup file exists
if [ ! -f "${BACKUP_FILE}" ]; then
    echo "Error: Backup file ${BACKUP_FILE} not found"
    exit 1
fi

# Check if PostgreSQL container is running
if ! docker ps | grep -q "${POSTGRES_CONTAINER}"; then
    echo "Error: Container ${POSTGRES_CONTAINER} is not running"
    echo "Start it with: docker-compose up -d postgres${VERSION}"
    exit 1
fi

# Confirm action
read -p "This will REPLACE ${DB_NAME} with backup data. Continue? (y/N): " -n 1 -r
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

# Drop and recreate database
echo "Recreating database ${DB_NAME}..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "DROP DATABASE IF EXISTS ${DB_NAME};"
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "CREATE DATABASE ${DB_NAME} ENCODING 'UTF8' TEMPLATE template0;"

# Copy backup file to container
echo "Copying backup file to container..."
docker cp "${BACKUP_FILE}" ${POSTGRES_CONTAINER}:/tmp/restore.sql

# Restore database
echo "Restoring database..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -d ${DB_NAME} -f /tmp/restore.sql

# Cleanup
docker exec ${POSTGRES_CONTAINER} rm /tmp/restore.sql

echo ""
echo "========================================"
echo "Database restored successfully!"
echo "========================================"
echo "Database: ${DB_NAME}"
echo "Access at: http://localhost:80${VERSION}"
echo ""
