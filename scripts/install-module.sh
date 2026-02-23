#!/bin/bash
# ==============================================================================
# Install Odoo Module
# ==============================================================================
# Usage: ./scripts/install-module.sh <version> <database_name> <module_name>
# Example: ./scripts/install-module.sh 17 my_test_db my_custom_module
# ==============================================================================

set -e

VERSION=$1
DB_NAME=$2
MODULE_NAME=$3

if [ -z "$VERSION" ] || [ -z "$DB_NAME" ] || [ -z "$MODULE_NAME" ]; then
    echo "Usage: $0 <version> <database_name> <module_name>"
    echo "Example: $0 17 my_test_db my_custom_module"
    exit 1
fi

CONTAINER="odoo${VERSION}"

echo "========================================"
echo "Installing Odoo Module"
echo "========================================"
echo "Version: ${VERSION}"
echo "Database: ${DB_NAME}"
echo "Module: ${MODULE_NAME}"
echo ""

# Check if container is running
if ! docker ps | grep -q "${CONTAINER}"; then
    echo "Error: Container ${CONTAINER} is not running"
    echo "Start it with: docker-compose up -d ${CONTAINER}"
    exit 1
fi

# Install module
echo "Installing module..."
docker exec ${CONTAINER} python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d ${DB_NAME} \
    -i ${MODULE_NAME} \
    --stop-after-init

echo ""
echo "========================================"
echo "Module installed successfully!"
echo "========================================"
echo "Module: ${MODULE_NAME}"
echo "Database: ${DB_NAME}"
echo "Access at: http://localhost:80${VERSION}"
echo ""
