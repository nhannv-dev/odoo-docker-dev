#!/bin/bash
# ==============================================================================
# Scaffold a new Odoo module
# ==============================================================================
# Usage: ./scripts/scaffold-module.sh <version> <module_name>
# Example: ./scripts/scaffold-module.sh 17 my_custom_module
# ==============================================================================

set -e

VERSION=$1
MODULE_NAME=$2

if [ -z "$VERSION" ] || [ -z "$MODULE_NAME" ]; then
    echo "Usage: $0 <version> <module_name>"
    echo "Example: $0 17 my_custom_module"
    exit 1
fi

CONTAINER="odoo${VERSION}"
CUSTOM_DIR="./versions/${VERSION}/custom"

echo "========================================"
echo "Scaffolding Odoo Module"
echo "========================================"
echo "Version: ${VERSION}"
echo "Module: ${MODULE_NAME}"
echo "Location: ${CUSTOM_DIR}/${MODULE_NAME}"
echo ""

# Check if container is running
if ! docker ps | grep -q "${CONTAINER}"; then
    echo "Error: Container ${CONTAINER} is not running"
    echo "Start it with: docker-compose up -d ${CONTAINER}"
    exit 1
fi

# Check if module already exists
if [ -d "${CUSTOM_DIR}/${MODULE_NAME}" ]; then
    echo "Error: Module ${MODULE_NAME} already exists in ${CUSTOM_DIR}"
    exit 1
fi

# Create custom directory if not exists
mkdir -p "${CUSTOM_DIR}"

# Scaffold module
echo "Creating module structure..."
docker exec ${CONTAINER} python3 /mnt/community/odoo-bin scaffold ${MODULE_NAME} /mnt/custom

# Fix permissions
echo "Fixing permissions..."
sudo chown -R $(whoami):$(whoami) "${CUSTOM_DIR}/${MODULE_NAME}"

echo ""
echo "========================================"
echo "Module scaffolded successfully!"
echo "========================================"
echo "Location: ${CUSTOM_DIR}/${MODULE_NAME}"
echo ""
echo "Next steps:"
echo "1. Edit ${CUSTOM_DIR}/${MODULE_NAME}/__manifest__.py"
echo "2. Add your models, views, and logic"
echo "3. Install module: docker exec ${CONTAINER} python3 /mnt/community/odoo-bin -c /etc/odoo/odoo.conf -d your_db -i ${MODULE_NAME} --stop-after-init"
echo ""
