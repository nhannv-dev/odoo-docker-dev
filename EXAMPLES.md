# 💡 Practical Examples for Senior Odoo Developers

## Example 1: Debug Cron Job Execution

### Scenario
Bạn có một cron job không chạy đúng và cần debug.

### Setup

```python
# File: versions/17/custom/my_module/models/my_cron.py
from odoo import api, fields, models
import logging

_logger = logging.getLogger(__name__)

class MyCron(models.Model):
    _name = 'my.cron'
    _description = 'My Cron Model'
    
    name = fields.Char()
    
    def process_records(self):
        """Cron method - runs every hour"""
        # SET BREAKPOINT HERE
        records = self.search([])
        for record in records:
            _logger.info("Processing: " + (record.name or ""))
            # Your logic here
```

### Debug Steps

1. **Set breakpoint** trong `process_records()`
2. **Attach debugger**: F5 → "Attach to Odoo 17"
3. **Trigger cron manually**:

```bash
make shell VERSION=17 DB=mydb

# In Odoo shell
>>> env['my.cron'].process_records()
```

4. **Debugger pauses** → inspect variables
5. **Step through code** với F10/F11

### Advanced: Debug Scheduled Cron

```python
# Trigger cron from shell
>>> cron = env.ref('my_module.ir_cron_process_records')
>>> cron.method_direct_trigger()
```

---

## Example 2: Approval Workflow với Mail Tracking

### Scenario
Custom approval workflow với mail.message tracking.

### Implementation

```python
# File: versions/17/custom/approval_workflow/models/purchase_approval.py
from odoo import api, fields, models, _
from odoo.exceptions import UserError

class PurchaseApproval(models.Model):
    _name = 'purchase.approval'
    _inherit = ['mail.thread', 'mail.activity.mixin']
    _description = 'Purchase Approval'
    
    name = fields.Char(required=True, tracking=True)
    state = fields.Selection([
        ('draft', 'Draft'),
        ('submitted', 'Submitted'),
        ('approved', 'Approved'),
        ('rejected', 'Rejected'),
    ], default='draft', tracking=True)
    
    approver_id = fields.Many2one('res.users', tracking=True)
    amount = fields.Float(tracking=True)
    
    def action_submit(self):
        """Submit for approval"""
        # SET BREAKPOINT HERE
        for record in self:
            if record.state != 'draft':
                raise UserError(_('Only draft records can be submitted'))
            
            # Create activity for approver
            record.activity_schedule(
                'approval_workflow.mail_activity_type_approval',
                user_id=record.approver_id.id,
                summary=_('Approval Required: %s') % record.name,
            )
            
            # Post message
            record.message_post(
                body=_('Submitted for approval by %s') % self.env.user.name,
                message_type='notification',
            )
            
            record.state = 'submitted'
    
    def action_approve(self):
        """Approve request"""
        for record in self:
            # Check if current user is approver
            if self.env.user != record.approver_id:
                raise UserError(_('Only approver can approve'))
            
            # Mark activity as done
            activity = record.activity_ids.filtered(
                lambda a: a.user_id == self.env.user
            )
            if activity:
                activity.action_done()
            
            # Post approval message
            record.message_post(
                body=_('Approved by %s') % self.env.user.name,
                message_type='notification',
            )
            
            record.state = 'approved'
```

### Debug Workflow

```bash
# 1. Create approval record
make shell VERSION=17 DB=mydb

>>> approval = env['purchase.approval'].create({
...     'name': 'Test Approval',
...     'approver_id': 2,  # Admin user
...     'amount': 1000.0,
... })

# 2. Submit (with breakpoint)
>>> approval.action_submit()

# 3. Check activities
>>> approval.activity_ids

# 4. Check messages
>>> approval.message_ids
```

---

## Example 3: Subcontracting Workflow

### Scenario
Custom subcontracting logic với stock moves tracking.

### Implementation

```python
# File: versions/17/custom/subcontracting_custom/models/mrp_production.py
from odoo import api, fields, models

class MrpProduction(models.Model):
    _inherit = 'mrp.production'
    
    is_subcontracted = fields.Boolean()
    subcontractor_id = fields.Many2one('res.partner')
    
    def action_send_to_subcontractor(self):
        """Send components to subcontractor"""
        # SET BREAKPOINT HERE
        for production in self:
            if not production.is_subcontracted:
                continue
            
            # Create delivery order
            picking = self.env['stock.picking'].create({
                'partner_id': production.subcontractor_id.id,
                'picking_type_id': self.env.ref('stock.picking_type_out').id,
                'location_id': self.env.ref('stock.stock_location_stock').id,
                'location_dest_id': production.subcontractor_id.property_stock_customer.id,
                'origin': production.name,
            })
            
            # Create stock moves for components
            for move in production.move_raw_ids:
                self.env['stock.move'].create({
                    'name': move.product_id.name,
                    'product_id': move.product_id.id,
                    'product_uom_qty': move.product_uom_qty,
                    'product_uom': move.product_uom.id,
                    'picking_id': picking.id,
                    'location_id': picking.location_id.id,
                    'location_dest_id': picking.location_dest_id.id,
                })
            
            # Confirm picking
            picking.action_confirm()
            picking.action_assign()
            
            # Post message
            production.message_post(
                body=_('Components sent to subcontractor: %s') % picking.name,
            )
```

### Debug Subcontracting

```python
# In Odoo shell
>>> mo = env['mrp.production'].search([('is_subcontracted', '=', True)], limit=1)
>>> mo.action_send_to_subcontractor()

# Check created picking
>>> mo.message_ids
>>> env['stock.picking'].search([('origin', '=', mo.name)])
```

---

## Example 4: Performance Profiling ORM Queries

### Scenario
Tìm và optimize slow queries trong custom module.

### Setup Profiling

```python
# File: versions/17/custom/my_module/models/slow_model.py
from odoo import models, fields
import cProfile
import pstats
from io import StringIO
import logging

_logger = logging.getLogger(__name__)

class SlowModel(models.Model):
    _name = 'slow.model'
    
    def slow_method(self):
        """Method with performance issues"""
        pr = cProfile.Profile()
        pr.enable()
        
        # Slow code - N+1 query problem
        partners = self.env['res.partner'].search([])
        for partner in partners:
            # Each iteration = 1 query
            orders = self.env['sale.order'].search([
                ('partner_id', '=', partner.id)
            ])
            _logger.info("Partner: " + (partner.name or "") + ", Orders: " + str(len(orders)))
        
        pr.disable()
        s = StringIO()
        ps = pstats.Stats(pr, stream=s).sort_stats('cumulative')
        ps.print_stats(20)
        _logger.info("\n" + s.getvalue())
```

### Optimized Version

```python
def fast_method(self):
    """Optimized version"""
    pr = cProfile.Profile()
    pr.enable()
    
    # Single query with groupby
    orders = self.env['sale.order'].read_group(
        [('partner_id', '!=', False)],
        ['partner_id'],
        ['partner_id']
    )
    
    partner_ids = [o['partner_id'][0] for o in orders]
    partners = self.env['res.partner'].browse(partner_ids)
    
    for partner in partners:
        order_count = next(
            (o['partner_id_count'] for o in orders if o['partner_id'][0] == partner.id),
            0
        )
        _logger.info("Partner: " + (partner.name or "") + ", Orders: " + str(order_count))
    
    pr.disable()
    s = StringIO()
    ps = pstats.Stats(pr, stream=s).sort_stats('cumulative')
    ps.print_stats(20)
    _logger.info("\n" + s.getvalue())
```

### Compare Performance

```bash
make shell VERSION=17 DB=mydb

# Test slow version
>>> env['slow.model'].slow_method()
# Check logs for execution time

# Test fast version
>>> env['slow.model'].fast_method()
# Compare execution time
```

---

## Example 5: OWL Component với Backend Integration

### Scenario
Custom OWL component gọi backend method.

### Backend

```python
# File: versions/17/custom/owl_demo/models/demo_model.py
from odoo import models, api

class DemoModel(models.Model):
    _name = 'demo.model'
    
    @api.model
    def get_dashboard_data(self):
        """Return dashboard data"""
        # SET BREAKPOINT HERE
        return {
            'total_orders': self.env['sale.order'].search_count([]),
            'total_revenue': sum(
                self.env['sale.order'].search([]).mapped('amount_total')
            ),
            'pending_orders': self.env['sale.order'].search_count([
                ('state', '=', 'draft')
            ]),
        }
```

### Frontend (OWL)

```javascript
// File: versions/17/custom/owl_demo/static/src/components/dashboard.js
/** @odoo-module **/

import { Component, useState, onWillStart } from "@odoo/owl";
import { useService } from "@web/core/utils/hooks";

export class Dashboard extends Component {
    static template = "owl_demo.Dashboard";
    
    setup() {
        this.orm = useService("orm");
        this.state = useState({
            data: {},
            loading: true,
        });
        
        onWillStart(async () => {
            await this.loadData();
        });
    }
    
    async loadData() {
        // SET BREAKPOINT in Chrome DevTools
        this.state.loading = true;
        try {
            const data = await this.orm.call(
                'demo.model',
                'get_dashboard_data',
                []
            );
            this.state.data = data;
        } finally {
            this.state.loading = false;
        }
    }
}
```

```xml
<!-- File: versions/17/custom/owl_demo/static/src/components/dashboard.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<templates xml:space="preserve">
    <t t-name="owl_demo.Dashboard">
        <div class="dashboard">
            <t t-if="state.loading">
                <div>Loading...</div>
            </t>
            <t t-else="">
                <div class="card">
                    <h3>Total Orders</h3>
                    <p><t t-esc="state.data.total_orders"/></p>
                </div>
                <div class="card">
                    <h3>Total Revenue</h3>
                    <p><t t-esc="state.data.total_revenue"/></p>
                </div>
            </t>
        </div>
    </t>
</templates>
```

### Debug Both Sides

1. **Backend**: Set breakpoint in `get_dashboard_data()`
2. **Frontend**: Open Chrome DevTools → Set breakpoint in `loadData()`
3. **Refresh page** → Both breakpoints hit!

---

## Example 6: Migration Testing Between Versions

### Scenario
Test migration từ Odoo 15 → 17.

### Prepare Migration Script

```python
# File: versions/17/custom/my_module/migrations/17.0.1.0.0/pre-migrate.py

import logging

_logger = logging.getLogger(__name__)

def migrate(cr, version):
    """Pre-migration script"""
    _logger.info("Starting pre-migration from %s", version)
    
    # Add new column
    cr.execute("""
        ALTER TABLE my_table 
        ADD COLUMN IF NOT EXISTS new_field VARCHAR(255)
    """)
    
    # Migrate data
    cr.execute("""
        UPDATE my_table 
        SET new_field = old_field 
        WHERE new_field IS NULL
    """)
    
    _logger.info("Pre-migration completed")
```

### Test Migration

```bash
# 1. Backup Odoo 15 database
make db-backup VERSION=15 DB=prod_db

# 2. Restore to Odoo 17 PostgreSQL
gunzip backups/prod_db_v15_*.sql.gz
docker-compose exec -T postgres17 psql -U odoo -c "CREATE DATABASE migration_test;"
docker-compose exec -T postgres17 psql -U odoo migration_test < backups/prod_db_v15_*.sql

# 3. Run migration with debug
docker-compose exec odoo17 python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d migration_test \
    -u my_module \
    --stop-after-init \
    --log-level=debug

# 4. Check migration logs
docker-compose logs odoo17 | grep migration
```

---

## Example 7: Custom Server Action với Logging

### Scenario
Server action theo đúng coding rules (không dùng print, f-string).

### Implementation

```python
# Server Action Code (Python Code field)

logs = []

for picking in records:
    logs.append("Processing picking: " + (picking.name or ""))
    
    if picking.state == 'draft':
        logs.append("State: draft")
        
        # Validate picking
        try:
            picking.action_confirm()
            logs.append("Confirmed successfully")
        except Exception as e:
            logs.append("Error: " + str(e))
    
    # Check moves
    for move in picking.move_ids:
        logs.append("Move: " + (move.product_id.name or "") + " - Qty: " + str(move.product_uom_qty))

# Display logs
action = {
    'type': 'ir.actions.client',
    'tag': 'display_notification',
    'params': {
        'title': 'Server Action Logs',
        'message': "\n".join(logs),
        'sticky': True,
    }
}
```

### Debug Server Action

1. **Create server action** trong Odoo UI
2. **Set breakpoint** trong VSCode debugger
3. **Run server action** từ UI
4. **Debugger pauses** → inspect `records`, `logs`

---

## Example 8: Queue Job Processing

### Scenario
Async job processing với queue_job module.

### Implementation

```python
# File: versions/17/custom/async_demo/models/heavy_task.py
from odoo import models, fields
from odoo.addons.queue_job.job import job

class HeavyTask(models.Model):
    _name = 'heavy.task'
    
    name = fields.Char()
    state = fields.Selection([
        ('pending', 'Pending'),
        ('processing', 'Processing'),
        ('done', 'Done'),
    ], default='pending')
    
    @job
    def process_heavy_task(self):
        """Heavy task - runs in background"""
        # SET BREAKPOINT HERE
        self.state = 'processing'
        
        # Simulate heavy processing
        import time
        time.sleep(5)
        
        # Your logic here
        self.state = 'done'
    
    def action_process(self):
        """Trigger async job"""
        self.with_delay().process_heavy_task()
```

### Debug Queue Job

```bash
# 1. Enable queue job runner
docker-compose exec odoo17 bash

# 2. In container, start job runner
python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d mydb \
    --load=web,queue_job

# 3. In another terminal, trigger job
make shell VERSION=17 DB=mydb
>>> task = env['heavy.task'].create({'name': 'Test'})
>>> task.action_process()

# 4. Check job queue
>>> env['queue.job'].search([])
```

---

## Summary

Các examples này cover:

✅ **Cron jobs** - Scheduled tasks debugging  
✅ **Approval workflows** - Mail tracking & activities  
✅ **Subcontracting** - Complex stock operations  
✅ **Performance** - Profiling & optimization  
✅ **OWL** - Frontend/backend integration  
✅ **Migration** - Version upgrade testing  
✅ **Server actions** - Coding rules compliance  
✅ **Queue jobs** - Async processing  

Tất cả đều:
- Có breakpoints để debug
- Follow coding standards
- Có logging đúng cách
- Test được trong môi trường này

---

**Practice these examples to master Odoo development! 🚀**
