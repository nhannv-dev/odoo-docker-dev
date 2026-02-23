# Odoo Multi-Version Development Environment

## 🎯 Professional architecture for Odoo Developers

This environment is designed for:
- Debugging into ORM core, API internals
- Testing migrations between versions
- Performance profiling and optimization
- Custom workflow phức tạp (cron, approval, subcontracting)
- OWL JS development với hot reload

## 📁 Directory structure

```
odoo-docker-dev/
├── docker-compose.yml          # Multi-version orchestration
├── Dockerfile                  # Python base image với full dependencies
├── README.md                   # File này
├── .env.example               # Environment variables template
├── configs/                    # Odoo configuration files
│   ├── odoo15.conf
│   ├── odoo16.conf
│   ├── odoo17.conf
│   ├── odoo18.conf
│   └── odoo19.conf
├── scripts/                    # Utility scripts
│   ├── init-db.sh
│   ├── reset-db.sh
│   └── backup-db.sh
├── .vscode/
│   └── launch.json            # VSCode debugger config
└── versions/                   # Source code mount points
    ├── 15/
    │   ├── community/         # Clone odoo/odoo branch 15.0
    │   ├── enterprise/        # Clone odoo/enterprise branch 15.0
    │   └── custom/            # Your custom addons
    ├── 16/
    │   ├── community/
    │   ├── enterprise/
    │   └── custom/
    ├── 17/
    │   ├── community/
    │   ├── enterprise/
    │   └── custom/
    ├── 18/
    │   ├── community/
    │   ├── enterprise/
    │   └── custom/
    └── 19/
        ├── community/
        ├── enterprise/
        └── custom/
```

## 🚀 Setup ban đầu

### 1. Clone Odoo source code

```bash
# Odoo 15
mkdir -p versions/15
cd versions/15
git clone --depth 1 --branch 15.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 15.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom

# Odoo 16
cd ../..
mkdir -p versions/16
cd versions/16
git clone --depth 1 --branch 16.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 16.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom

# Odoo 17
cd ../..
mkdir -p versions/17
cd versions/17
git clone --depth 1 --branch 17.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 17.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom

# Odoo 18
cd ../..
mkdir -p versions/18
cd versions/18
git clone --depth 1 --branch 18.0 https://github.com/odoo/odoo.git community
git clone --depth 1 --branch 18.0 https://github.com/odoo/enterprise.git enterprise
mkdir custom

# Odoo 19
cd ../..
mkdir -p versions/19
cd versions/19
git clone --depth 1 --branch master https://github.com/odoo/odoo.git community
git clone --depth 1 --branch master https://github.com/odoo/enterprise.git enterprise
mkdir custom

cd ../..
```

### 2. Copy environment file

```bash
cp .env.example .env
# Edit .env với thông tin của bạn
```

### 3. Build Docker image

```bash
docker-compose build
```

## 🎮 Usage

### Start a specific version

```bash
# Odoo 15
docker-compose up -d odoo15 postgres15

# Odoo 17
docker-compose up -d odoo17 postgres17

# Tất cả versions (không khuyến khích - tốn RAM)
docker-compose up -d
```

### Access

| Version | URL | Debug Port |
|---------|-----|------------|
| Odoo 15 | http://localhost:8015 | 5015 |
| Odoo 16 | http://localhost:8016 | 5016 |
| Odoo 17 | http://localhost:8017 | 5017 |
| Odoo 18 | http://localhost:8018 | 5018 |
| Odoo 19 | http://localhost:8019 | 5019 |

### View logs

```bash
docker-compose logs -f odoo17
```

### Enter shell container

```bash
docker-compose exec odoo17 bash
```

### Odoo shell

```bash
docker-compose exec odoo17 python3 /mnt/community/odoo-bin shell -c /etc/odoo/odoo.conf -d your_database
```

### Scaffold module

```bash
docker-compose exec odoo17 python3 /mnt/community/odoo-bin scaffold my_module /mnt/custom
```

## 🐛 Debug with VSCode

1. Mở VSCode trong thư mục `odoo-docker-dev`
2. Khởi động Odoo container: `docker-compose up -d odoo17`
3. Mở Debug panel (Ctrl+Shift+D)
4. Chọn configuration: "Attach to Odoo 17"
5. Nhấn F5 để attach debugger
6. Đặt breakpoint ở bất kỳ đâu (kể cả trong core Odoo)

### Debug within core Odoo

You can set breakpoints directly in:
- `versions/17/community/odoo/models.py` - ORM core
- `versions/17/community/odoo/api.py` - API decorators
- `versions/17/community/odoo/fields.py` - Field definitions
- `versions/17/community/addons/base/models/ir_model.py` - Model registry
- Any file in community/enterprise/custom

## 🔧 Tính năng nâng cao

### 1. Test Migration Script

```bash
# Backup database từ version cũ
docker-compose exec postgres15 pg_dump -U odoo odoo15_db > backup_v15.sql

# Restore vào version mới
docker-compose exec -T postgres17 psql -U odoo odoo17_db < backup_v15.sql

# Chạy migration
docker-compose exec odoo17 python3 /mnt/community/odoo-bin -c /etc/odoo/odoo.conf -d odoo17_db -u all --stop-after-init
```

### 2. Performance Profiling

Add to your code:
```python
import cProfile
import pstats
from io import StringIO

pr = cProfile.Profile()
pr.enable()

# Your code here

pr.disable()
s = StringIO()
ps = pstats.Stats(pr, stream=s).sort_stats('cumulative')
ps.print_stats()
print(s.getvalue())
```

### 3. Hot Reload OWL Components

With `dev_mode=all`, OWL components will automatically reload when you modify JS files.

### 4. Override Core Method

Example in custom module:
```python
from odoo import models

class IrModel(models.Model):
    _inherit = 'ir.model'
    
    def _original_method(self):
        # Debug original behavior
        import pdb; pdb.set_trace()
        return super()._original_method()
```

## 📊 Database Management

### Reset database

```bash
./scripts/reset-db.sh odoo17_db
```

### Backup database

```bash
./scripts/backup-db.sh odoo17_db
```

### List databases

```bash
docker-compose exec postgres17 psql -U odoo -c "\l"
```

## 🎯 Advantages of this architecture

### 1. Full Control
- Mount toàn bộ source code → sửa bất kỳ file nào
- Không phụ thuộc vào image có sẵn
- Tự do customize Python dependencies

### 2. Multi-Version Support
- Chạy đồng thời nhiều version
- Test compatibility
- So sánh behavior giữa các version

### 3. Professional Debugging
- debugpy cho remote debugging
- Breakpoint ở mọi nơi (core, addons, custom)
- VSCode integration hoàn hảo

### 4. Development Speed
- Hot reload với dev_mode=all
- Không cần rebuild image khi sửa code
- Fast iteration cycle

### 5. Migration Testing
- Dễ dàng test upgrade path
- Compare database structure
- Validate data migration

### 6. Performance Analysis
- Thêm profiling code trực tiếp
- Monitor query performance
- Optimize ORM calls

## 🔐 Security Notes

**CHÚ Ý**: Đây là môi trường DEVELOPMENT, KHÔNG dùng cho production!

- Admin password mặc định: `admin`
- PostgreSQL password: `odoo`
- Tất cả ports exposed ra localhost
- dev_mode=all enabled
- Debug ports open

## 📝 Troubleshooting

### Container không start

```bash
docker-compose logs odoo17
docker-compose down
docker-compose up -d odoo17
```

### Permission issues

```bash
# Trong container
chown -R odoo:odoo /mnt/custom
```

### Database connection failed

```bash
# Check PostgreSQL
docker-compose ps postgres17
docker-compose logs postgres17

# Recreate
docker-compose down postgres17
docker volume rm odoo-docker-dev_postgres17-data
docker-compose up -d postgres17
```

### Debugger không attach được

1. Check container đang chạy: `docker-compose ps`
2. Check port mapping: `docker-compose port odoo17 5017`
3. Check debugpy đang listen: `docker-compose logs odoo17 | grep debugpy`

## 🚀 Next Steps

1. Tạo custom modules trong `versions/{version}/custom/`
2. Config VSCode workspace settings
3. Setup Git hooks cho code quality
4. Integrate với CI/CD pipeline
5. Add pre-commit hooks cho linting

## 📚 Resources

- [Odoo Documentation](https://www.odoo.com/documentation/)
- [debugpy Documentation](https://github.com/microsoft/debugpy)
- [Docker Compose Reference](https://docs.docker.com/compose/)

---

**Happy Coding! 🎉**
