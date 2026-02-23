#!/bin/bash
# ==============================================================================
# Open Odoo Shell for debugging
# ==============================================================================
# Usage: ./scripts/odoo-shell.sh <version> <database_name>
# Example: ./scripts/odoo-shell.sh 17 my_test_db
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

echo "========================================"
echo "Opening Odoo Shell"
echo "========================================"
echo "Version: ${VERSION}"
echo "Database: ${DB_NAME}"
echo ""

# Check if container is running
if ! docker ps | grep -q "${CONTAINER}"; then
    echo "Error: Container ${CONTAINER} is not running"
    echo "Start it with: docker-compose up -d ${CONTAINER}"
    exit 1
fi

echo "Starting Odoo shell..."
echo "Available objects: env, self"
echo "Example: env['res.partner'].search([])"
echo ""

docker exec -it ${CONTAINER} python3 /mnt/community/odoo-bin shell \
    -c /etc/odoo/odoo.conf \
    -d ${DB_NAME}
