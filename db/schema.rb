# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_15_120016) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "customer_type", default: "retail", null: false
    t.string "gstin"
    t.string "phone"
    t.string "email"
    t.text "address"
    t.string "city"
    t.string "state"
    t.string "state_code"
    t.string "pincode"
    t.boolean "status", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_type"], name: "index_customers_on_customer_type"
    t.index ["gstin"], name: "index_customers_on_gstin", unique: true, where: "((gstin IS NOT NULL) AND ((gstin)::text <> ''::text))"
  end

  create_table "expense_categories", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_expense_categories_on_name", unique: true
  end

  create_table "expense_number_sequences", force: :cascade do |t|
    t.integer "year", null: false
    t.integer "last_number", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["year"], name: "index_expense_number_sequences_on_year", unique: true
  end

  create_table "expenses", force: :cascade do |t|
    t.string "expense_number", null: false
    t.bigint "expense_category_id", null: false
    t.date "expense_date", null: false
    t.text "description"
    t.string "vendor_name"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.decimal "gst_rate", precision: 5, scale: 2, default: "0.0", null: false
    t.string "gst_type", default: "none", null: false
    t.decimal "taxable_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "cgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "sgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "igst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.boolean "input_tax_credit_eligible", default: false, null: false
    t.string "payment_mode", null: false
    t.string "reference_number"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expense_category_id", "expense_date"], name: "index_expenses_on_expense_category_id_and_expense_date"
    t.index ["expense_category_id"], name: "index_expenses_on_expense_category_id"
    t.index ["expense_date"], name: "index_expenses_on_expense_date"
    t.index ["expense_number"], name: "index_expenses_on_expense_number", unique: true
    t.check_constraint "amount > 0::numeric", name: "expenses_amount_positive"
    t.check_constraint "gst_rate >= 0::numeric AND gst_rate <= 100::numeric", name: "expenses_gst_rate_valid"
    t.check_constraint "gst_type::text = ANY (ARRAY['none'::character varying, 'intra_state'::character varying, 'inter_state'::character varying]::text[])", name: "expenses_gst_type_valid"
    t.check_constraint "payment_mode::text = ANY (ARRAY['cash'::character varying, 'upi'::character varying, 'bank_transfer'::character varying, 'cheque'::character varying, 'other'::character varying]::text[])", name: "expenses_payment_mode_valid"
  end

  create_table "payment_allocations", force: :cascade do |t|
    t.bigint "payment_id", null: false
    t.bigint "purchase_invoice_id"
    t.bigint "sales_invoice_id"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_id"], name: "index_payment_allocations_on_payment_id"
    t.index ["purchase_invoice_id"], name: "index_payment_allocations_on_purchase_invoice_id"
    t.index ["sales_invoice_id"], name: "index_payment_allocations_on_sales_invoice_id"
    t.check_constraint "amount > 0::numeric", name: "payment_allocations_amount_positive"
    t.check_constraint "purchase_invoice_id IS NOT NULL AND sales_invoice_id IS NULL OR purchase_invoice_id IS NULL AND sales_invoice_id IS NOT NULL", name: "payment_allocations_exactly_one_invoice"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "vendor_id"
    t.bigint "customer_id"
    t.string "payment_type", null: false
    t.date "payment_date", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "payment_mode", null: false
    t.string "reference_number"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_payments_on_customer_id"
    t.index ["vendor_id"], name: "index_payments_on_vendor_id"
    t.check_constraint "amount > 0::numeric", name: "payments_amount_positive"
    t.check_constraint "vendor_id IS NOT NULL AND customer_id IS NULL OR vendor_id IS NULL AND customer_id IS NOT NULL", name: "payments_exactly_one_counterparty"
  end

  create_table "products", force: :cascade do |t|
    t.string "design_number", null: false
    t.string "name", null: false
    t.string "category"
    t.text "description"
    t.string "hsn_code"
    t.decimal "gst_rate", precision: 5, scale: 2, default: "5.0", null: false
    t.decimal "default_wholesale_price", precision: 12, scale: 2
    t.decimal "default_retail_price", precision: 12, scale: 2
    t.boolean "status", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_products_on_category"
    t.index ["design_number"], name: "index_products_on_design_number", unique: true
  end

  create_table "purchase_invoice_items", force: :cascade do |t|
    t.bigint "purchase_invoice_id", null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "gst_rate", precision: 5, scale: 2, null: false
    t.decimal "taxable_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "cgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "sgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "igst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "tax_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_purchase_invoice_items_on_product_id"
    t.index ["purchase_invoice_id"], name: "index_purchase_invoice_items_on_purchase_invoice_id"
    t.check_constraint "quantity > 0::numeric", name: "purchase_invoice_items_quantity_positive"
  end

  create_table "purchase_invoices", force: :cascade do |t|
    t.bigint "vendor_id", null: false
    t.string "invoice_number", null: false
    t.string "supplier_invoice_number"
    t.date "invoice_date", null: false
    t.string "place_of_supply_state_code"
    t.string "pricing_basis", default: "inclusive", null: false
    t.string "status", default: "draft", null: false
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "taxable_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "cgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "sgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "igst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_tax", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "grand_total", precision: 12, scale: 2, default: "0.0", null: false
    t.text "vendor_name_snapshot"
    t.string "vendor_gstin_snapshot"
    t.text "vendor_address_snapshot"
    t.string "vendor_state_code_snapshot"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_number"], name: "index_purchase_invoices_on_invoice_number", unique: true
    t.index ["vendor_id", "invoice_date"], name: "index_purchase_invoices_on_vendor_id_and_invoice_date"
  end

  create_table "purchase_return_items", force: :cascade do |t|
    t.bigint "purchase_return_id", null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_cost", precision: 12, scale: 4, null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_purchase_return_items_on_product_id"
    t.index ["purchase_return_id"], name: "index_purchase_return_items_on_purchase_return_id"
  end

  create_table "purchase_returns", force: :cascade do |t|
    t.bigint "purchase_invoice_id", null: false
    t.bigint "vendor_id", null: false
    t.string "return_number", null: false
    t.date "return_date", null: false
    t.string "status", default: "draft", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_invoice_id"], name: "index_purchase_returns_on_purchase_invoice_id"
    t.index ["return_number"], name: "index_purchase_returns_on_return_number", unique: true
    t.index ["vendor_id"], name: "index_purchase_returns_on_vendor_id"
  end

  create_table "return_settlements", force: :cascade do |t|
    t.bigint "sales_return_id"
    t.bigint "purchase_return_id"
    t.string "settlement_type", null: false
    t.date "settlement_date", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "payment_mode"
    t.string "reference_number"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_return_id"], name: "index_return_settlements_on_purchase_return_id"
    t.index ["sales_return_id"], name: "index_return_settlements_on_sales_return_id"
    t.index ["settlement_type"], name: "index_return_settlements_on_settlement_type"
    t.check_constraint "amount > 0::numeric", name: "return_settlements_amount_positive"
    t.check_constraint "sales_return_id IS NOT NULL AND purchase_return_id IS NULL OR sales_return_id IS NULL AND purchase_return_id IS NOT NULL", name: "return_settlements_exactly_one_return"
  end

  create_table "sales_invoice_items", force: :cascade do |t|
    t.bigint "sales_invoice_id", null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "gst_rate", precision: 5, scale: 2, null: false
    t.decimal "taxable_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "cgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "sgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "igst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "tax_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "unit_cost", precision: 12, scale: 4, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_sales_invoice_items_on_product_id"
    t.index ["sales_invoice_id"], name: "index_sales_invoice_items_on_sales_invoice_id"
    t.check_constraint "quantity > 0::numeric", name: "sales_invoice_items_quantity_positive"
  end

  create_table "sales_invoices", force: :cascade do |t|
    t.bigint "customer_id", null: false
    t.string "invoice_number", null: false
    t.string "invoice_type", null: false
    t.date "invoice_date", null: false
    t.string "place_of_supply_state_code"
    t.string "pricing_basis", default: "inclusive", null: false
    t.string "status", default: "draft", null: false
    t.string "payment_status", default: "pending", null: false
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "taxable_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "cgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "sgst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "igst_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_tax", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "grand_total", precision: 12, scale: 2, default: "0.0", null: false
    t.text "customer_name_snapshot"
    t.string "customer_gstin_snapshot"
    t.text "customer_address_snapshot"
    t.string "customer_state_code_snapshot"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id", "invoice_date"], name: "index_sales_invoices_on_customer_id_and_invoice_date"
    t.index ["invoice_number"], name: "index_sales_invoices_on_invoice_number", unique: true
    t.check_constraint "invoice_type::text = ANY (ARRAY['wholesale'::character varying, 'retail'::character varying]::text[])", name: "sales_invoices_invoice_type_valid"
  end

  create_table "sales_return_items", force: :cascade do |t|
    t.bigint "sales_return_id", null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_cost", precision: 12, scale: 4, null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_sales_return_items_on_product_id"
    t.index ["sales_return_id"], name: "index_sales_return_items_on_sales_return_id"
  end

  create_table "sales_returns", force: :cascade do |t|
    t.bigint "sales_invoice_id", null: false
    t.bigint "customer_id", null: false
    t.string "return_number", null: false
    t.date "return_date", null: false
    t.string "status", default: "draft", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_sales_returns_on_customer_id"
    t.index ["return_number"], name: "index_sales_returns_on_return_number", unique: true
    t.index ["sales_invoice_id"], name: "index_sales_returns_on_sales_invoice_id"
  end

  create_table "stock_adjustment_items", force: :cascade do |t|
    t.bigint "stock_adjustment_id", null: false
    t.bigint "product_id", null: false
    t.string "direction", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_cost", precision: 12, scale: 4, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_stock_adjustment_items_on_product_id"
    t.index ["stock_adjustment_id"], name: "index_stock_adjustment_items_on_stock_adjustment_id"
  end

  create_table "stock_adjustments", force: :cascade do |t|
    t.string "adjustment_number", null: false
    t.date "adjustment_date", null: false
    t.string "reason", null: false
    t.string "status", default: "draft", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["adjustment_number"], name: "index_stock_adjustments_on_adjustment_number", unique: true
  end

  create_table "stock_balances", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, default: "0.0", null: false
    t.decimal "average_cost", precision: 12, scale: 4, default: "0.0", null: false
    t.decimal "stock_value", precision: 14, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_stock_balances_on_product_id", unique: true
    t.check_constraint "average_cost >= 0::numeric AND stock_value >= 0::numeric", name: "stock_balances_cost_nonnegative"
    t.check_constraint "quantity >= 0::numeric", name: "stock_balances_quantity_nonnegative"
  end

  create_table "stock_movements", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.string "movement_type", null: false
    t.string "direction", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.decimal "unit_cost", precision: 12, scale: 4, default: "0.0", null: false
    t.string "reference_type"
    t.bigint "reference_id"
    t.datetime "occurred_at", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id", "occurred_at"], name: "index_stock_movements_on_product_id_and_occurred_at"
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.index ["reference_type", "reference_id"], name: "index_stock_movements_on_reference_type_and_reference_id"
    t.check_constraint "direction::text = ANY (ARRAY['in'::character varying, 'out'::character varying]::text[])", name: "stock_movements_direction_valid"
    t.check_constraint "quantity > 0::numeric", name: "stock_movements_quantity_positive"
  end

  create_table "vendors", force: :cascade do |t|
    t.string "name", null: false
    t.string "gstin"
    t.string "pan_number"
    t.string "phone"
    t.string "email"
    t.text "address"
    t.string "city"
    t.string "state"
    t.string "state_code"
    t.string "pincode"
    t.boolean "status", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gstin"], name: "index_vendors_on_gstin", unique: true, where: "((gstin IS NOT NULL) AND ((gstin)::text <> ''::text))"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "expenses", "expense_categories"
  add_foreign_key "payment_allocations", "payments"
  add_foreign_key "payment_allocations", "purchase_invoices"
  add_foreign_key "payment_allocations", "sales_invoices"
  add_foreign_key "payments", "customers"
  add_foreign_key "payments", "vendors"
  add_foreign_key "purchase_invoice_items", "products"
  add_foreign_key "purchase_invoice_items", "purchase_invoices"
  add_foreign_key "purchase_invoices", "vendors"
  add_foreign_key "purchase_return_items", "products"
  add_foreign_key "purchase_return_items", "purchase_returns"
  add_foreign_key "purchase_returns", "purchase_invoices"
  add_foreign_key "purchase_returns", "vendors"
  add_foreign_key "return_settlements", "purchase_returns"
  add_foreign_key "return_settlements", "sales_returns"
  add_foreign_key "sales_invoice_items", "products"
  add_foreign_key "sales_invoice_items", "sales_invoices"
  add_foreign_key "sales_invoices", "customers"
  add_foreign_key "sales_return_items", "products"
  add_foreign_key "sales_return_items", "sales_returns"
  add_foreign_key "sales_returns", "customers"
  add_foreign_key "sales_returns", "sales_invoices"
  add_foreign_key "stock_adjustment_items", "products"
  add_foreign_key "stock_adjustment_items", "stock_adjustments"
  add_foreign_key "stock_balances", "products"
  add_foreign_key "stock_movements", "products"
end
