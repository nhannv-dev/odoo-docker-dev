# 🏗️ Architecture Deep Dive

## Tại sao mount full source code thay vì dùng Odoo image?

### ❌ Vấn đề với Odoo Official Image

```dockerfile
FROM odoo:17.0
# Source code đã được copy vào image tại build time
# → Không thể sửa core code
# → Không thể debug sâu vào ORM
# → Phải rebuild image mỗi khi thay đổi
```

**Hạn chế:**
1. Source code bị "đóng băng" trong image
2. Không thể đặt breakpoint trong core Odoo
3. Không thể test monkey patching
4. Không thể so sánh behavior giữa versions
5. Rebuild image mất thời gian

### ✅ Giải pháp: Mount Source Code

```yaml
volumes:
  - ./versions/17/community:/mnt/community:rw
  - ./versions/17/enterprise:/mnt/enterprise:rw
  - ./versions/17/custom:/mnt/custom:rw
```

**Ưu điểm:**
1. ✅ Sửa code trực tiếp trên host
2. ✅ Debug anywhere (core, addons, custom)
3. ✅ Hot reload với dev_mode=all
4. ✅ Test migration scripts
5. ✅ Performance profiling trong core
6. ✅ Không cần rebuild image

---

## Kiến trúc Multi-Version

### Container Isolation

```
┌─────────────────────────────────────────────────────────────┐
│                     Docker Network                          │
│                    (odoo-dev-network)                       │
│                                                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐    │
│  │   Odoo 15    │  │   Odoo 17    │  │   Odoo 19    │    │
│  │  Port: 8015  │  │  Port: 8017  │  │  Port: 8019  │    │
│  │  Debug: 5015 │  │  Debug: 5017 │  │  Debug: 5019 │    │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘    │
│         │                  │                  │             │
│         ▼                  ▼                  ▼             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐    │
│  │ PostgreSQL15 │  │ PostgreSQL17 │  │ PostgreSQL19 │    │
│  │  Port: 5415  │  │  Port: 5417  │  │  Port: 5419  │    │
│  └──────────────┘  └──────────────┘  └──────────────┘    │
│                                                             │
└─────────────────────────────────────────────────────────────┘
         ▲                  ▲                  ▲
         │                  │                  │
    Mount from Host    Mount from Host    Mount from Host
         │                  │                  │
    versions/15/       versions/17/       versions/19/
    ├─community/       ├─community/       ├─community/
    ├─enterprise/      ├─enterprise/      ├─enterprise/
    └─custom/          └─custom/          └─custom/
```

### Tại sao mỗi version có PostgreSQL riêng?

**Lý do kỹ thuật:**

1. **Database Schema khác nhau**
   - Odoo 15: PostgreSQL 12-14
   - Odoo 17: PostgreSQL 14-16
   - Odoo 19: PostgreSQL 15-16

2. **Isolation hoàn toàn**
   - Test migration không ảnh hưởng version khác
   - Drop/recreate database tự do
   - Performance testing độc lập

3. **Backup/Restore dễ dàng**
   - Mỗi version có volume riêng
   - Snapshot từng version độc lập

---

## Debug Architecture

### debugpy Integration

```python
# Command trong docker-compose.yml
python3 -m debugpy 
  --listen 0.0.0.0:5678 
  --wait-for-client
  /mnt/community/odoo-bin 
  -c /etc/odoo/odoo.conf
```

**Flow:**

```
VSCode (Host)
    │
    │ TCP Connection
    │ Port: 5017
    ▼
Docker Container (odoo17)
    │
    │ debugpy listening on 0.0.0.0:5678
    │
    ▼
Python Process
    │
    │ Path Mapping:
    │ /mnt/community → ./versions/17/community
    │ /mnt/enterprise → ./versions/17/enterprise
    │ /mnt/custom → ./versions/17/custom
    │
    ▼
Odoo Process Running
```

### Path Mapping Magic

**Trong container:**
```
/mnt/community/odoo/models.py
```

**Trên host:**
```
./versions/17/community/odoo/models.py
```

**VSCode biết mapping này qua launch.json:**
```json
"pathMappings": [
    {
        "localRoot": "${workspaceFolder}/versions/17/community",
        "remoteRoot": "/mnt/community"
    }
]
```

Khi bạn đặt breakpoint trong `versions/17/community/odoo/models.py`, VSCode sẽ:
1. Map path sang `/mnt/community/odoo/models.py`
2. Gửi breakpoint command tới debugpy
3. debugpy set breakpoint trong container
4. Khi code chạy tới đó → pause và gửi state về VSCode

---

## Development Workflow

### Scenario 1: Debug ORM Core

**Mục tiêu:** Hiểu cách Odoo xử lý `create()` method

```python
# 1. Mở file: versions/17/community/odoo/models.py
# 2. Tìm method create() (line ~4500)
# 3. Đặt breakpoint

@api.model_create_multi
@api.returns('self', lambda value: value.id)
def create(self, vals_list):
    # BREAKPOINT HERE
    ...
```

**4. Trong Odoo web, tạo record mới**
→ Debugger pause tại breakpoint
→ Inspect variables: `vals_list`, `self`, `self.env`

**5. Step through code:**
- F10: Step over
- F11: Step into
- Shift+F11: Step out

**Kết quả:** Hiểu rõ ORM flow, cache mechanism, computed fields

### Scenario 2: Override Core Method

**Mục tiêu:** Customize `_compute_display_name` cho tất cả models

```python
# File: versions/17/custom/my_core_override/models/base.py

from odoo import models

class Base(models.AbstractModel):
    _inherit = 'base'
    
    def _compute_display_name(self):
        # BREAKPOINT HERE - debug original behavior
        super()._compute_display_name()
        
        # Your custom logic
        for record in self:
            record.display_name = f"[CUSTOM] {record.display_name}"
```

**Test:**
1. Set breakpoint trong custom code
2. Set breakpoint trong core: `versions/17/community/odoo/models.py`
3. Trigger compute
4. See both breakpoints hit!

### Scenario 3: Migration Testing

**Mục tiêu:** Test upgrade từ Odoo 15 → 17

```bash
# 1. Backup database từ Odoo 15
docker-compose exec postgres15 pg_dump -U odoo odoo15_prod > backup_v15.sql

# 2. Restore vào Odoo 17 PostgreSQL
docker-compose exec -T postgres17 psql -U odoo -c "CREATE DATABASE migration_test;"
docker-compose exec -T postgres17 psql -U odoo migration_test < backup_v15.sql

# 3. Run migration
docker-compose exec odoo17 python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d migration_test \
    -u all \
    --stop-after-init
```

**Debug migration:**
- Set breakpoint trong migration scripts
- Set breakpoint trong `odoo/modules/migration.py`
- Watch SQL queries: `docker-compose logs -f odoo17 | grep SQL`

### Scenario 4: Performance Profiling

**Mục tiêu:** Tìm bottleneck trong custom module

```python
# File: versions/17/custom/my_module/models/heavy_model.py

import cProfile
import pstats
from io import StringIO

def my_heavy_method(self):
    pr = cProfile.Profile()
    pr.enable()
    
    # Your heavy code
    for i in range(10000):
        self.env['res.partner'].search([])
    
    pr.disable()
    s = StringIO()
    ps = pstats.Stats(pr, stream=s).sort_stats('cumulative')
    ps.print_stats(20)  # Top 20 slowest
    
    _logger.info(s.getvalue())
```

**Hoặc dùng py-spy (đã cài trong image):**

```bash
# Trong container
docker-compose exec odoo17 bash

# Find Odoo process
ps aux | grep odoo-bin

# Profile for 30 seconds
py-spy record -o profile.svg --pid <PID> --duration 30

# Copy ra host
docker cp odoo17:/profile.svg ./
```

### Scenario 5: OWL Component Development

**Mục tiêu:** Debug OWL component

```javascript
// File: versions/17/custom/my_module/static/src/components/my_component.js

import { Component } from "@odoo/owl";

export class MyComponent extends Component {
    setup() {
        // BREAKPOINT trong Chrome DevTools
        console.log("Component setup");
        debugger; // Browser sẽ pause tại đây
    }
}
```

**Với dev_mode=all:**
- Sửa JS file → Refresh browser → Code updated!
- No webpack rebuild needed
- Source maps enabled

---

## Configuration Deep Dive

### odoo.conf Explained

```ini
# Workers = 0 → Single process mode
workers = 0
# ✅ Easier debugging (only one process)
# ✅ No need to attach to multiple processes
# ❌ Slower (no parallel processing)
# → Perfect for development

# dev_mode = all
dev_mode = all
# Enables:
# - Python hot reload (no restart needed)
# - XML hot reload
# - JS/CSS hot reload
# - Asset debug mode
# - QWeb template debug

# log_level = debug
log_level = debug
# Shows:
# - All SQL queries
# - Cache operations
# - RPC calls
# - Internal operations
```

### Addons Path Strategy

```ini
addons_path = /mnt/community/addons,/mnt/enterprise,/mnt/custom
```

**Load order:**
1. `/mnt/community/addons` - Core modules
2. `/mnt/enterprise` - Enterprise modules
3. `/mnt/custom` - Your modules

**Tại sao thứ tự này?**
- Custom modules có thể override enterprise
- Enterprise modules có thể override core
- Dependency resolution từ trái sang phải

---

## Memory & Performance

### Container Resources

```yaml
# Recommended for development
deploy:
  resources:
    limits:
      cpus: '2.0'
      memory: 4G
    reservations:
      cpus: '1.0'
      memory: 2G
```

**Per version:**
- Odoo container: ~1-2GB RAM
- PostgreSQL: ~500MB RAM
- Total per version: ~2-3GB

**Running 3 versions simultaneously:**
- Total RAM needed: ~8-10GB
- Recommended system: 16GB RAM

### Database Size Management

```bash
# Check database size
docker-compose exec postgres17 psql -U odoo -c "
SELECT 
    pg_database.datname,
    pg_size_pretty(pg_database_size(pg_database.datname)) AS size
FROM pg_database
ORDER BY pg_database_size(pg_database.datname) DESC;
"

# Vacuum database
docker-compose exec postgres17 psql -U odoo -d mydb -c "VACUUM FULL;"
```

---

## Security Considerations

### ⚠️ Development Only!

**KHÔNG BAO GIỜ dùng setup này cho production!**

**Lý do:**

1. **Hardcoded passwords**
   ```
   admin_passwd = admin
   db_password = odoo
   ```

2. **Debug ports exposed**
   ```
   5015-5019 → debugpy
   ```

3. **dev_mode enabled**
   ```
   dev_mode = all
   → Exposes internal info
   ```

4. **No SSL**
   ```
   http:// only
   ```

5. **Database listing enabled**
   ```
   list_db = True
   ```

### Production Checklist

Nếu muốn deploy production, cần:
- [ ] Change all passwords
- [ ] Disable debug ports
- [ ] Set `dev_mode = False`
- [ ] Enable SSL/TLS
- [ ] Set `list_db = False`
- [ ] Use workers > 0
- [ ] Setup reverse proxy (nginx)
- [ ] Enable firewall
- [ ] Setup monitoring
- [ ] Regular backups

---

## Advanced Use Cases

### 1. Compare Behavior Between Versions

```python
# Test same code in Odoo 15 vs 17

# Odoo 15
docker-compose exec odoo15 python3 /mnt/community/odoo-bin shell -d test15
>>> env['sale.order'].create({'partner_id': 1})

# Odoo 17
docker-compose exec odoo17 python3 /mnt/community/odoo-bin shell -d test17
>>> env['sale.order'].create({'partner_id': 1})

# Compare SQL logs
docker-compose logs odoo15 | grep "SELECT\|INSERT"
docker-compose logs odoo17 | grep "SELECT\|INSERT"
```

### 2. Test Concurrent Users

```python
# File: versions/17/custom/load_test/test_concurrent.py

import threading
import xmlrpc.client

def create_sale_order(user_id):
    common = xmlrpc.client.ServerProxy('http://localhost:8017/xmlrpc/2/common')
    uid = common.authenticate('mydb', 'admin', 'admin', {})
    
    models = xmlrpc.client.ServerProxy('http://localhost:8017/xmlrpc/2/object')
    order_id = models.execute_kw('mydb', uid, 'admin',
        'sale.order', 'create',
        [{'partner_id': 1}])
    print(f"User {user_id} created order {order_id}")

# Simulate 10 concurrent users
threads = []
for i in range(10):
    t = threading.Thread(target=create_sale_order, args=(i,))
    threads.append(t)
    t.start()

for t in threads:
    t.join()
```

### 3. Custom Migration Script

```python
# File: versions/17/custom/my_module/migrations/17.0.1.0.0/pre-migrate.py

def migrate(cr, version):
    """Pre-migration script"""
    # Add custom column
    cr.execute("""
        ALTER TABLE sale_order 
        ADD COLUMN IF NOT EXISTS custom_field VARCHAR(255)
    """)
    
    # Migrate data
    cr.execute("""
        UPDATE sale_order 
        SET custom_field = 'migrated'
        WHERE custom_field IS NULL
    """)
```

---

## Troubleshooting Advanced

### Issue: Debugger breaks at wrong location

**Cause:** Path mapping mismatch

**Solution:**
```json
// Check launch.json pathMappings
{
    "localRoot": "${workspaceFolder}/versions/17/community",
    "remoteRoot": "/mnt/community"
}

// Verify in container:
docker-compose exec odoo17 pwd
// Should show: /mnt
```

### Issue: Changes not reflected

**Cause:** Python bytecode cache

**Solution:**
```bash
# Clear __pycache__
find versions/17/custom -type d -name __pycache__ -exec rm -rf {} +

# Restart with --dev=reload
docker-compose restart odoo17
```

### Issue: Database locked

**Cause:** Multiple connections

**Solution:**
```sql
-- Kill all connections
SELECT pg_terminate_backend(pg_stat_activity.pid)
FROM pg_stat_activity
WHERE pg_stat_activity.datname = 'mydb'
AND pid <> pg_backend_pid();
```

---

## Best Practices

### 1. Git Workflow

```bash
# Track custom modules only
cd versions/17/custom
git init
git add .
git commit -m "Initial custom modules"

# Ignore community/enterprise (too large)
# They should be cloned separately
```

### 2. Module Development

```
my_module/
├── __init__.py
├── __manifest__.py
├── models/
│   ├── __init__.py
│   └── my_model.py
├── views/
│   └── my_views.xml
├── security/
│   └── ir.model.access.csv
├── data/
│   └── my_data.xml
└── tests/
    ├── __init__.py
    └── test_my_model.py
```

### 3. Testing Strategy

```python
# File: versions/17/custom/my_module/tests/test_my_model.py

from odoo.tests import TransactionCase, tagged

@tagged('post_install', '-at_install')
class TestMyModel(TransactionCase):
    
    def setUp(self):
        super().setUp()
        self.Model = self.env['my.model']
    
    def test_create(self):
        record = self.Model.create({'name': 'Test'})
        self.assertEqual(record.name, 'Test')
```

Run tests:
```bash
docker-compose exec odoo17 python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d test_db \
    -i my_module \
    --test-enable \
    --stop-after-init
```

---

## Conclusion

Kiến trúc này được thiết kế cho:

✅ **Senior Odoo Developers** cần:
- Debug sâu vào core
- Test migration
- Performance tuning
- Custom complex workflows

✅ **Flexibility:**
- Sửa code bất kỳ đâu
- Test nhiều versions
- Không phụ thuộc image

✅ **Professional:**
- Isolated environments
- Proper debugging tools
- Version control friendly

**Trade-offs:**
- ❌ Setup phức tạp hơn
- ❌ Tốn disk space hơn
- ❌ Cần hiểu Docker & Odoo architecture

**Nhưng đáng giá cho:**
- ✅ Development speed
- ✅ Debugging power
- ✅ Learning opportunity

---

**Happy Architecting! 🏗️**
