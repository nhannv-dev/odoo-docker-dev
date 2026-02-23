# ==============================================================================
# Odoo Multi-Version Development - Makefile
# ==============================================================================
# Quick commands for common tasks
# ==============================================================================

.PHONY: help build up down logs shell db-init db-reset db-backup clean

# Default version (change as needed)
VERSION ?= 17
DB ?= mydb

help:
	@echo "Odoo Docker Development - Available Commands"
	@echo "=============================================="
	@echo ""
	@echo "Setup:"
	@echo "  make build              - Build Docker image"
	@echo "  make setup VERSION=17   - Setup Odoo 17 (clone source)"
	@echo ""
	@echo "Container Management:"
	@echo "  make up VERSION=17      - Start Odoo 17"
	@echo "  make down VERSION=17    - Stop Odoo 17"
	@echo "  make restart VERSION=17 - Restart Odoo 17"
	@echo "  make logs VERSION=17    - View logs"
	@echo ""
	@echo "Database:"
	@echo "  make db-init VERSION=17 DB=mydb    - Initialize database"
	@echo "  make db-reset VERSION=17 DB=mydb   - Reset database"
	@echo "  make db-backup VERSION=17 DB=mydb  - Backup database"
	@echo ""
	@echo "Development:"
	@echo "  make shell VERSION=17 DB=mydb      - Open Odoo shell"
	@echo "  make bash VERSION=17               - Container bash"
	@echo "  make scaffold VERSION=17 MODULE=my_module - Scaffold module"
	@echo ""
	@echo "Cleanup:"
	@echo "  make clean              - Remove all containers and volumes"
	@echo "  make clean-cache        - Clear Python cache"
	@echo ""
	@echo "Examples:"
	@echo "  make up VERSION=17"
	@echo "  make db-init VERSION=17 DB=test_db"
	@echo "  make shell VERSION=17 DB=test_db"
	@echo ""

build:
	@echo "Building Docker image..."
	docker-compose build

setup:
	@echo "Setting up Odoo $(VERSION)..."
	@mkdir -p versions/$(VERSION)
	@cd versions/$(VERSION) && \
		git clone --depth 1 --branch $(VERSION).0 https://github.com/odoo/odoo.git community || true && \
		git clone --depth 1 --branch $(VERSION).0 https://github.com/odoo/enterprise.git enterprise || true && \
		mkdir -p custom
	@echo "Setup complete for Odoo $(VERSION)"

up:
	@echo "Starting Odoo $(VERSION)..."
	docker-compose up -d odoo$(VERSION) postgres$(VERSION)
	@echo "Odoo $(VERSION) started at http://localhost:80$(VERSION)"

down:
	@echo "Stopping Odoo $(VERSION)..."
	docker-compose stop odoo$(VERSION) postgres$(VERSION)

restart:
	@echo "Restarting Odoo $(VERSION)..."
	docker-compose restart odoo$(VERSION)

logs:
	docker-compose logs -f odoo$(VERSION)

shell:
	@./scripts/odoo-shell.sh $(VERSION) $(DB)

bash:
	docker-compose exec odoo$(VERSION) bash

db-init:
	@./scripts/init-db.sh $(VERSION) $(DB)

db-reset:
	@./scripts/reset-db.sh $(VERSION) $(DB)

db-backup:
	@./scripts/backup-db.sh $(VERSION) $(DB)

scaffold:
	@./scripts/scaffold-module.sh $(VERSION) $(MODULE)

install:
	@./scripts/install-module.sh $(VERSION) $(DB) $(MODULE)

update:
	@./scripts/update-module.sh $(VERSION) $(DB) $(MODULE)

clean:
	@echo "Stopping all containers..."
	docker-compose down
	@echo "Removing volumes..."
	docker volume prune -f
	@echo "Cleanup complete"

clean-cache:
	@echo "Cleaning Python cache..."
	find versions -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find versions -type f -name "*.pyc" -delete 2>/dev/null || true
	@echo "Cache cleaned"

# Multi-version commands
up-all:
	@echo "Starting all Odoo versions..."
	docker-compose up -d

down-all:
	@echo "Stopping all containers..."
	docker-compose down

status:
	@echo "Container Status:"
	@docker-compose ps

# Development helpers
chmod:
	@echo "Making scripts executable..."
	chmod +x scripts/*.sh
	@echo "Done"

env:
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo ".env file created from .env.example"; \
	else \
		echo ".env file already exists"; \
	fi
