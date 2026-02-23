# Contributing to Odoo Development Environment

## Development Workflow

### 1. Create Custom Module

```bash
# Scaffold new module
make scaffold VERSION=17 MODULE=my_awesome_module

# Or manually
./scripts/scaffold-module.sh 17 my_awesome_module
```

### 2. Module Structure

```
versions/17/custom/my_awesome_module/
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
├── static/
│   └── src/
│       ├── js/
│       ├── css/
│       └── xml/
└── tests/
    ├── __init__.py
    └── test_my_model.py
```

### 3. Install Module

```bash
make install VERSION=17 DB=mydb MODULE=my_awesome_module
```

### 4. Development Cycle

```bash
# 1. Edit code in versions/17/custom/my_awesome_module/

# 2. Update module
make update VERSION=17 DB=mydb MODULE=my_awesome_module

# 3. Test changes in browser
# http://localhost:8017

# 4. Debug with VSCode
# F5 → "Attach to Odoo 17"
```

## Coding Standards

### Python Code

Follow Odoo coding guidelines:

```python
# models/my_model.py
from odoo import api, fields, models, _
from odoo.exceptions import UserError, ValidationError


class MyModel(models.Model):
    _name = 'my.model'
    _description = 'My Model Description'
    _order = 'name'
    
    name = fields.Char(
        string='Name',
        required=True,
        index=True,
    )
    
    @api.constrains('name')
    def _check_name(self):
        for record in self:
            if not record.name:
                raise ValidationError(_('Name is required'))
```

### XML Views

```xml
<!-- views/my_views.xml -->
<?xml version="1.0" encoding="utf-8"?>
<odoo>
    <record id="view_my_model_form" model="ir.ui.view">
        <field name="name">my.model.form</field>
        <field name="model">my.model</field>
        <field name="arch" type="xml">
            <form string="My Model">
                <sheet>
                    <group>
                        <field name="name"/>
                    </group>
                </sheet>
            </form>
        </field>
    </record>
</odoo>
```

### JavaScript (OWL)

```javascript
// static/src/js/my_component.js
/** @odoo-module **/

import { Component } from "@odoo/owl";

export class MyComponent extends Component {
    static template = "my_module.MyComponent";
    
    setup() {
        super.setup();
        console.log("Component initialized");
    }
}
```

## Testing

### Unit Tests

```python
# tests/test_my_model.py
from odoo.tests import TransactionCase, tagged


@tagged('post_install', '-at_install')
class TestMyModel(TransactionCase):
    
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.Model = cls.env['my.model']
    
    def test_create(self):
        """Test model creation"""
        record = self.Model.create({'name': 'Test'})
        self.assertEqual(record.name, 'Test')
    
    def test_constraint(self):
        """Test name constraint"""
        with self.assertRaises(ValidationError):
            self.Model.create({'name': ''})
```

### Run Tests

```bash
# Run all tests for module
docker-compose exec odoo17 python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d test_db \
    --test-enable \
    --test-tags my_awesome_module \
    --stop-after-init

# Run specific test
docker-compose exec odoo17 python3 /mnt/community/odoo-bin \
    -c /etc/odoo/odoo.conf \
    -d test_db \
    --test-enable \
    --test-tags my_awesome_module.test_my_model \
    --stop-after-init
```

## Debugging Tips

### 1. Set Breakpoints

```python
# In your code
def my_method(self):
    # VSCode will pause here when attached
    result = self.compute_something()
    return result
```

### 2. Use Odoo Shell

```bash
make shell VERSION=17 DB=mydb

# In shell
>>> env['my.model'].search([])
>>> env['my.model'].create({'name': 'Test'})
```

### 3. Check Logs

```bash
# Real-time logs
make logs VERSION=17

# Filter SQL queries
docker-compose logs odoo17 | grep "SELECT\|INSERT\|UPDATE"
```

## Git Workflow

### Branch Strategy

```bash
# Create feature branch
git checkout -b feature/my-awesome-feature

# Make changes
git add .
git commit -m "feat: add awesome feature"

# Push
git push origin feature/my-awesome-feature
```

### Commit Messages

Follow conventional commits:

```
feat: add new feature
fix: fix bug in model
refactor: refactor code
docs: update documentation
test: add tests
chore: update dependencies
```

## Performance Guidelines

### 1. Avoid N+1 Queries

```python
# ❌ Bad
for order in orders:
    print(order.partner_id.name)  # N queries

# ✅ Good
orders = orders.with_context(prefetch_fields=True)
for order in orders:
    print(order.partner_id.name)  # 1 query
```

### 2. Use Batch Operations

```python
# ❌ Bad
for vals in vals_list:
    self.create(vals)

# ✅ Good
self.create(vals_list)
```

### 3. Optimize Search

```python
# ❌ Bad
all_partners = env['res.partner'].search([])
active_partners = [p for p in all_partners if p.active]

# ✅ Good
active_partners = env['res.partner'].search([('active', '=', True)])
```

## Documentation

### Module Documentation

Update `README.rst` in your module:

```rst
My Awesome Module
=================

Description
-----------
This module adds awesome functionality.

Features
--------
* Feature 1
* Feature 2

Configuration
-------------
1. Go to Settings
2. Enable feature

Usage
-----
1. Create new record
2. Fill in details

Known Issues
------------
* Issue 1

Credits
-------
* Developer Name
```

### Code Documentation

```python
def my_complex_method(self, param1, param2):
    """
    Complex method description.
    
    :param param1: Description of param1
    :param param2: Description of param2
    :return: Description of return value
    :raises ValidationError: When validation fails
    """
    pass
```

## Pull Request Checklist

Before submitting PR:

- [ ] Code follows Odoo coding standards
- [ ] Tests added/updated
- [ ] Documentation updated
- [ ] No console.log or debugger statements
- [ ] Module upgradeable (migration script if needed)
- [ ] Tested in clean database
- [ ] No security issues

## Resources

- [Odoo Documentation](https://www.odoo.com/documentation/)
- [Odoo Coding Guidelines](https://www.odoo.com/documentation/17.0/contributing/development/coding_guidelines.html)
- [OWL Documentation](https://github.com/odoo/owl)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)

## Questions?

Open an issue or contact the team.
