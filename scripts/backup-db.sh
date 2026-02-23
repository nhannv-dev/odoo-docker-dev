#!/bin/bash
# ==============================================================================
# Backup Odoo Database
# ==============================================================================
# Usage: ./scripts/backup-db.sh <version> <database_name> [backup_dir]
# Example: ./scripts/backup-db.sh 17 my_test_db ./backups
# ==============================================================================

set -e

VERSION=$1
DB_NAME=$2
BACKUP_DIR=${3:-./backups}

if [ -z "$VERSION" ] || [ -z "$DB_NAME" ]; then
    echo "Usage: $0 <version> <database_name> [backup_dir]"
    echo "Example: $0 17 my_test_db ./backups"
    exit 1
fi

POSTGRES_CONTAINER="odoo-postgres${VERSION}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_v${VERSION}_${TIMESTAMP}.sql"

echo "========================================"
echo "Backing up Odoo Database"
echo "========================================"
echo "Database: ${DB_NAME}"
echo "Version: ${VERSION}"
echo "Backup file: ${BACKUP_FILE}"
echo ""

# Check if PostgreSQL container is running
if ! docker ps | grep -q "${POSTGRES_CONTAINER}"; then
    echo "Error: Container ${POSTGRES_CONTAINER} is not running"
    echo "Start it with: docker-compose up -d postgres${VERSION}"
    exit 1
fi

# Create backup directory if not exists
mkdir -p "${BACKUP_DIR}"

# Backup database
echo "Creating backup..."
docker exec ${POSTGRES_CONTAINER} pg_dump -U odoo -F p -b -v -f /tmp/backup.sql ${DB_NAME}
docker cp ${POSTGRES_CONTAINER}:/tmp/backup.sql "${BACKUP_FILE}"
docker exec ${POSTGRES_CONTAINER} rm /tmp/backup.sql

# Compress backup
echo "Compressing backup..."
gzip "${BACKUP_FILE}"

echo ""
echo "========================================"
echo "Backup completed successfully!"
echo "========================================"
echo "Backup file: ${BACKUP_FILE}.gz"
echo "Size: $(du -h "${BACKUP_FILE}.gz" | cut -f1)"
echo ""
echo "To restore:"
echo "gunzip ${BACKUP_FILE}.gz"
echo "./scripts/restore-db.sh ${VERSION} ${DB_NAME} ${BACKUP_FILE}"
echo ""
