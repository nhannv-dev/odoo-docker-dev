#!/bin/bash
# ==============================================================================
# Initialize Odoo Database
# ==============================================================================
# Usage: ./scripts/init-db.sh <version> <database_name>
# Example: ./scripts/init-db.sh 17 my_test_db
# ==============================================================================

set -e

VERSION=$1
DB_NAME=$2

if [ -z "$VERSION" ] || [ -z "$DB_NAME" ]; then
    echo "Usage: $0 <version> <database_name>"
    echo "Example: $0 17 my_test_db"
    exit 1
fi

CONTAINER="odoo${VERSION}"
POSTGRES_CONTAINER="odoo-postgres${VERSION}"

echo "========================================"
echo "Initializing Odoo ${VERSION} Database"
echo "========================================"
echo "Database: ${DB_NAME}"
echo "Container: ${CONTAINER}"
echo ""

# Check if container is running
if ! docker ps | grep -q "${CONTAINER}"; then
    echo "Error: Container ${CONTAINER} is not running"
    echo "Start it with: docker-compose up -d ${CONTAINER}"
    exit 1
fi

# Check if database already exists
DB_EXISTS=$(docker exec ${POSTGRES_CONTAINER} psql -U odoo -tAc "SELECT 1 FROM pg_database WHERE datname='${DB_NAME}'")

if [ "$DB_EXISTS" = "1" ]; then
    echo "Warning: Database ${DB_NAME} already exists"
    read -p "Do you want to drop and recreate it? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Dropping database ${DB_NAME}..."
        docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "DROP DATABASE ${DB_NAME};"
    else
        echo "Aborted."
        exit 0
    fi
fi

# Create database
echo "Creating database ${DB_NAME}..."
docker exec ${POSTGRES_CONTAINER} psql -U odoo -c "CREATE DATABASE ${DB_NAME} ENCODING 'UTF8' TEMPLATE template0;"

# Initialize Odoo database
echo "Initializing Odoo..."
docker exec ${CONTAINER} python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d ${DB_NAME} \
    -i base \
    --stop-after-init \
    --without-demo=False

echo ""
echo "========================================"
echo "Database initialized successfully!"
echo "========================================"
echo "Access at: http://localhost:80${VERSION}"
echo "Database: ${DB_NAME}"
echo "Admin password: admin"
echo ""
