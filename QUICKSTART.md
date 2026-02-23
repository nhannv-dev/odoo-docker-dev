# 🚀 Quick Start Guide

## Prerequisites

- Docker & Docker Compose installed
- Git installed
- VSCode with Python extension
- At least 8GB RAM available
- 20GB free disk space per Odoo version

## 1. Clone this repository

```bash
git clone <your-repo-url> odoo-docker-dev
cd odoo-docker-dev
```

## 2. Clone Odoo source code

Choose the versions you want to work with:

### Odoo 17 (Recommended for new projects)

```bash
mkdir -p versions/17
cd versions/17
git clone --depth 1 --branch 17.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 17.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom
cd ../..
```

### Odoo 15 (LTS - Long Term Support)

```bash
mkdir -p versions/15
cd versions/15
git clone --depth 1 --branch 15.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 15.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom
cd ../..
```

### Odoo 16

```bash
mkdir -p versions/16
cd versions/16
git clone --depth 1 --branch 16.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 16.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom
cd ../..
```

### Odoo 18

```bash
mkdir -p versions/18
cd versions/18
git clone --depth 1 --branch 18.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 18.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom
cd ../..
```

### Odoo 19 (Latest - Master branch)

```bash
mkdir -p versions/19
cd versions/19
git clone --depth 1 --branch master https://github.com/odoo/odoo.git community
git clone --depth 1 --branch master https://github.com/odoo/enterprise.git enterprise
mkdir custom
cd ../..
```

## 3. Setup environment

```bash
cp .env.example .env
# Edit .env if needed (default values work fine for development)
```

## 4. Make scripts executable

```bash
chmod +x scripts/*.sh
```

## 5. Build Docker image

```bash
docker-compose build
```

This will take 5-10 minutes on first build.

## 6. Start Odoo (Example: Version 17)

```bash
docker-compose up -d odoo17 postgres17
```

Wait for containers to be ready:

```bash
docker-compose logs -f odoo17
```

Look for: `odoo.service.server: HTTP service (werkzeug) running on`

## 7. Initialize database

```bash
./scripts/init-db.sh 17 mydb
```

## 8. Access Odoo

Open browser: http://localhost:8017

- Email: `admin`
- Password: `admin`

## 9. Setup VSCode Debugger

1. Open this folder in VSCode
2. Install Python extension
3. Press F5 → Select "Attach to Odoo 17"
4. Set breakpoints anywhere (even in core Odoo files!)

### Example: Debug ORM

1. Open `versions/17/community/odoo/models.py`
2. Set breakpoint at line ~5000 in `create()` method
3. In Odoo web interface, create a new record
4. Debugger will pause at your breakpoint!

## 10. Create your first custom module

```bash
./scripts/scaffold-module.sh 17 my_awesome_module
```

Edit: `versions/17/custom/my_awesome_module/__manifest__.py`

Install:

```bash
./scripts/install-module.sh 17 mydb my_awesome_module
```

## Common Commands

### Start/Stop

```bash
# Start Odoo 17
docker-compose up -d odoo17

# Stop Odoo 17
docker-compose stop odoo17

# View logs
docker-compose logs -f odoo17

# Restart after config change
docker-compose restart odoo17
```

### Database Management

```bash
# Create new database
./scripts/init-db.sh 17 newdb

# Reset database
./scripts/reset-db.sh 17 mydb

# Backup database
./scripts/backup-db.sh 17 mydb

# Restore database
./scripts/restore-db.sh 17 mydb ./backups/mydb_v17_20240223.sql
```

### Module Management

```bash
# Install module
./scripts/install-module.sh 17 mydb sale

# Update module
./scripts/update-module.sh 17 mydb my_custom_module

# Update all modules
./scripts/update-module.sh 17 mydb all
```

### Development Tools

```bash
# Open Odoo shell
./scripts/odoo-shell.sh 17 mydb

# Access container bash
docker-compose exec odoo17 bash

# View PostgreSQL
docker-compose exec postgres17 psql -U odoo
```

## Multiple Versions Running

You can run multiple versions simultaneously:

```bash
# Start Odoo 15, 16, and 17
docker-compose up -d odoo15 odoo16 odoo17

# Access:
# Odoo 15: http://localhost:8015
# Odoo 16: http://localhost:8016
# Odoo 17: http://localhost:8017
```

## Debugging Tips

### 1. Debug Core Odoo

Set breakpoints in:
- `versions/17/community/odoo/models.py` - ORM operations
- `versions/17/community/odoo/api.py` - API decorators
- `versions/17/community/odoo/fields.py` - Field definitions
- `versions/17/community/addons/base/models/ir_model.py` - Model registry

### 2. Debug Custom Module

Set breakpoints in your custom module files:
- `versions/17/custom/my_module/models/my_model.py`

### 3. View SQL Queries

Check logs:
```bash
docker-compose logs -f odoo17 | grep "SELECT\|INSERT\|UPDATE\|DELETE"
```

### 4. Performance Profiling

Add to your code:
```python
import cProfile
pr = cProfile.Profile()
pr.enable()
# your code
pr.disable()
pr.print_stats(sort='cumulative')
```

## Troubleshooting

### Container won't start

```bash
docker-compose down
docker-compose up -d odoo17
docker-compose logs odoo17
```

### Permission denied

```bash
sudo chown -R $(whoami):$(whoami) versions/17/custom
```

### Database connection error

```bash
docker-compose restart postgres17
docker-compose logs postgres17
```

### Debugger won't attach

1. Check container is running: `docker-compose ps`
2. Check debugpy is listening: `docker-compose logs odoo17 | grep debugpy`
3. Restart container: `docker-compose restart odoo17`

### Port already in use

Edit `docker-compose.yml` and change port mapping:
```yaml
ports:
  - "8117:8069"  # Change 8017 to 8117
```

## Next Steps

1. ✅ Read full [README.md](README.md) for architecture details
2. ✅ Explore Odoo documentation: https://www.odoo.com/documentation/
3. ✅ Join Odoo community: https://www.odoo.com/forum
4. ✅ Create your custom modules in `versions/{version}/custom/`
5. ✅ Setup Git for your custom modules
6. ✅ Learn OWL framework for frontend: https://github.com/odoo/owl

## Pro Tips

1. **Use dev_mode=all** - Already enabled in configs for hot reload
2. **Single worker mode** - Easier debugging (already configured)
3. **Mount source code** - Edit files directly, no rebuild needed
4. **Use Odoo shell** - Quick testing: `./scripts/odoo-shell.sh 17 mydb`
5. **Backup before experiments** - `./scripts/backup-db.sh 17 mydb`

---

**Happy Coding! 🎉**
