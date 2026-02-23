#!/bin/bash
# ==============================================================================
# Odoo Multi-Version Development Environment - Setup Script
# ==============================================================================
# This script automates the initial setup process
# ==============================================================================

set -e

echo "========================================"
echo "Odoo Multi-Version Development Setup"
echo "========================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo "Checking prerequisites..."

# Check Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Error: Docker is not installed${NC}"
    echo "Please install Docker from: https://docs.docker.com/get-docker/"
    exit 1
fi
echo -e "${GREEN}✓ Docker found${NC}"

# Check Docker Compose
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}Error: Docker Compose is not installed${NC}"
    echo "Please install Docker Compose from: https://docs.docker.com/compose/install/"
    exit 1
fi
echo -e "${GREEN}✓ Docker Compose found${NC}"

# Check Git
if ! command -v git &> /dev/null; then
    echo -e "${RED}Error: Git is not installed${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Git found${NC}"

echo ""

# Ask which versions to setup
echo "Which Odoo versions do you want to setup?"
echo "1) Odoo 15 (LTS)"
echo "2) Odoo 16"
echo "3) Odoo 17 (Recommended)"
echo "4) Odoo 18"
echo "5) Odoo 19 (Latest)"
echo "6) All versions"
echo ""
read -p "Enter your choice (1-6) or comma-separated (e.g., 1,3,5): " version_choice

# Parse version choice
setup_versions=()
if [[ $version_choice == "6" ]]; then
    setup_versions=(15 16 17 18 19)
else
    IFS=',' read -ra CHOICES <<< "$version_choice"
    for choice in "${CHOICES[@]}"; do
        case $choice in
            1) setup_versions+=(15) ;;
            2) setup_versions+=(16) ;;
            3) setup_versions+=(17) ;;
            4) setup_versions+=(18) ;;
            5) setup_versions+=(19) ;;
        esac
    done
fi

if [ ${#setup_versions[@]} -eq 0 ]; then
    echo -e "${RED}No valid version selected${NC}"
    exit 1
fi

echo ""
echo "Setting up versions: ${setup_versions[*]}"
echo ""

# Create .env file
if [ ! -f .env ]; then
    echo "Creating .env file..."
    cp .env.example .env
    echo -e "${GREEN}✓ .env file created${NC}"
else
    echo -e "${YELLOW}! .env file already exists, skipping${NC}"
fi

# Make scripts executable
echo "Making scripts executable..."
chmod +x scripts/*.sh
echo -e "${GREEN}✓ Scripts are now executable${NC}"

# Clone Odoo source code for each version
for version in "${setup_versions[@]}"; do
    echo ""
    echo "========================================"
    echo "Setting up Odoo ${version}"
    echo "========================================"
    
    # Create version directory
    mkdir -p "versions/${version}"
    
    # Determine branch name
    if [ "$version" == "19" ]; then
        branch="master"
    else
        branch="${version}.0"
    fi
    
    # Clone community
    if [ ! -d "versions/${version}/community" ]; then
        echo "Cloning Odoo Community ${version}..."
        git clone --depth 1 --branch ${branch} https://github.com/odoo/odoo.git "versions/${version}/community"
        echo -e "${GREEN}✓ Community cloned${NC}"
    else
        echo -e "${YELLOW}! Community already exists, skipping${NC}"
    fi
    
    # Clone enterprise
    echo ""
    read -p "Do you want to clone Enterprise edition for Odoo ${version}? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if [ ! -d "versions/${version}/enterprise" ]; then
            echo "Cloning Odoo Enterprise ${version}..."
            echo -e "${YELLOW}Note: You need access to odoo/enterprise repository${NC}"
            git clone --depth 1 --branch ${branch} https://github.com/odoo/enterprise.git "versions/${version}/enterprise" || {
                echo -e "${RED}Failed to clone enterprise. Skipping...${NC}"
                mkdir -p "versions/${version}/enterprise"
            }
        else
            echo -e "${YELLOW}! Enterprise already exists, skipping${NC}"
        fi
    else
        mkdir -p "versions/${version}/enterprise"
        echo -e "${YELLOW}! Enterprise skipped, created empty directory${NC}"
    fi
    
    # Create custom directory
    mkdir -p "versions/${version}/custom"
    echo -e "${GREEN}✓ Custom directory created${NC}"
done

echo ""
echo "========================================"
echo "Building Docker Image"
echo "========================================"
echo "This may take 5-10 minutes..."
echo ""

docker-compose build

echo ""
echo -e "${GREEN}✓ Docker image built successfully${NC}"

echo ""
echo "========================================"
echo "Setup Complete!"
echo "========================================"
echo ""
echo "Next steps:"
echo ""
echo "1. Start Odoo (example for version 17):"
echo "   docker-compose up -d odoo17 postgres17"
echo ""
echo "2. Initialize database:"
echo "   ./scripts/init-db.sh 17 mydb"
echo ""
echo "3. Access Odoo:"
echo "   http://localhost:8017"
echo "   Email: admin"
echo "   Password: admin"
echo ""
echo "4. Setup VSCode debugger:"
echo "   - Open this folder in VSCode"
echo "   - Press F5"
echo "   - Select 'Attach to Odoo 17'"
echo ""
echo "For more information, read:"
echo "- QUICKSTART.md - Quick start guide"
echo "- README.md - Full documentation"
echo "- ARCHITECTURE.md - Architecture details"
echo "- EXAMPLES.md - Practical examples"
echo ""
echo -e "${GREEN}Happy coding! 🎉${NC}"
echo ""
