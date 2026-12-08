# Billing & Inventory

A Rails 8 + PostgreSQL starter for a clothing business.

## Included

- Separate `vendors` (procurement) and `customers` (sales) masters.
- Products tracked by unique design number; no size/colour variants.
- Purchase and sales invoices with GST-inclusive line prices and tax snapshots.
- Stock movement ledger and one current stock balance per product.
- Weighted-average inventory cost fields.
- Purchase returns, sales returns and stock adjustments.
- Payments with explicit purchase/sales invoice allocations.
- Active Storage setup for product images (via `has_many_attached :images`).

This is a database and model foundation. Invoice posting, GST calculation,
stock posting, PDF generation, authentication and UI workflows are intentionally
not implemented yet.

## Requirements

- Ruby 3.3+
- Rails 8.0+
- PostgreSQL 14+
- A database role permitted to create databases

## Setup

```bash
bundle install
bin/rails db:create
bin/rails db:migrate
bin/rails db:seed
bin/rails server
```

Open http://localhost:3000.

If your PostgreSQL username/password differs, edit `config/database.yml`
or set `PGUSER` and `PGPASSWORD`.

## Important design notes

1. `vendors` are only used by purchases. `customers` are only used by sales.
2. `products.design_number` is unique and represents the stock item.
3. Invoice item prices are GST-inclusive. Each line stores the GST rate and
   calculated tax split so old invoices do not change if product GST settings
   are edited later.
4. Inventory cost should normally exclude recoverable input GST. The
   `stock_balances.average_cost` is intended to store ex-recoverable-GST
   weighted average cost.
5. `stock_movements` is the inventory history; `stock_balances` is the fast
   current balance. Keep both updated in one database transaction.
6. Sales invoice confirmation/delivery should be blocked until full payment
   is recorded. That business rule will be implemented in the sales workflow.
7. Payment allocations use explicit purchase/sales invoice foreign keys rather
   than a polymorphic document reference.
8. Do not edit confirmed invoices directly. Use cancellation/return workflows
   and preserve the audit trail.

## Next implementation steps

- Add service objects for GST calculation and invoice totals.
- Add transactional purchase posting and sales posting services.
- Lock the relevant `stock_balances` row when updating stock/cost.
- Add payment validation and full-payment-before-delivery enforcement.
- Add authentication, screens, reports and printable tax invoices.
