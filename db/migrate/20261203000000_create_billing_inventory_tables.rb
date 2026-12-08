class CreateBillingInventoryTables < ActiveRecord::Migration[8.0]
  def change
    create_table :vendors do |t|
      t.string :name, null: false
      t.string :gstin
      t.string :pan_number
      t.string :phone
      t.string :email
      t.text :address
      t.string :city
      t.string :state
      t.string :state_code
      t.string :pincode
      t.boolean :status, null: false, default: true
      t.timestamps
    end
    add_index :vendors, :gstin, unique: true, where: "gstin IS NOT NULL AND gstin <> ''"

    create_table :customers do |t|
      t.string :name, null: false
      t.string :customer_type, null: false, default: "retail"
      t.string :gstin
      t.string :phone
      t.string :email
      t.text :address
      t.string :city
      t.string :state
      t.string :state_code
      t.string :pincode
      t.boolean :status, null: false, default: true
      t.timestamps
    end
    add_index :customers, :customer_type
    add_index :customers, :gstin, unique: true, where: "gstin IS NOT NULL AND gstin <> ''"

    create_table :products do |t|
      t.string :design_number, null: false
      t.string :name, null: false
      t.string :category
      t.text :description
      t.string :hsn_code
      t.decimal :gst_rate, precision: 5, scale: 2, null: false, default: 5.0
      t.decimal :default_wholesale_price, precision: 12, scale: 2
      t.decimal :default_retail_price, precision: 12, scale: 2
      t.boolean :status, null: false, default: true
      t.timestamps
    end
    add_index :products, :design_number, unique: true
    add_index :products, :category

    create_table :stock_balances do |t|
      t.references :product, null: false, foreign_key: true, index: { unique: true }
      t.decimal :quantity, precision: 12, scale: 3, null: false, default: 0
      t.decimal :average_cost, precision: 12, scale: 4, null: false, default: 0
      t.decimal :stock_value, precision: 14, scale: 2, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :stock_balances, "quantity >= 0", name: "stock_balances_quantity_nonnegative"
    add_check_constraint :stock_balances, "average_cost >= 0 AND stock_value >= 0", name: "stock_balances_cost_nonnegative"

    create_table :purchase_invoices do |t|
      t.references :vendor, null: false, foreign_key: true
      t.string :invoice_number, null: false
      t.string :supplier_invoice_number
      t.date :invoice_date, null: false
      t.string :place_of_supply_state_code
      t.string :pricing_basis, null: false, default: "inclusive"
      t.string :status, null: false, default: "draft"
      t.decimal :subtotal, precision: 12, scale: 2, null: false, default: 0
      t.decimal :discount_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :taxable_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :cgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :sgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :igst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_tax, precision: 12, scale: 2, null: false, default: 0
      t.decimal :grand_total, precision: 12, scale: 2, null: false, default: 0
      t.text :vendor_name_snapshot
      t.string :vendor_gstin_snapshot
      t.text :vendor_address_snapshot
      t.string :vendor_state_code_snapshot
      t.text :notes
      t.timestamps
    end
    add_index :purchase_invoices, :invoice_number, unique: true
    add_index :purchase_invoices, [:vendor_id, :invoice_date]

    create_table :purchase_invoice_items do |t|
      t.references :purchase_invoice, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :discount_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :gst_rate, precision: 5, scale: 2, null: false
      t.decimal :taxable_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :cgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :sgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :igst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :tax_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :purchase_invoice_items, "quantity > 0", name: "purchase_invoice_items_quantity_positive"

    create_table :sales_invoices do |t|
      t.references :customer, null: false, foreign_key: true
      t.string :invoice_number, null: false
      t.string :invoice_type, null: false
      t.date :invoice_date, null: false
      t.string :place_of_supply_state_code
      t.string :pricing_basis, null: false, default: "inclusive"
      t.string :status, null: false, default: "draft"
      t.string :payment_status, null: false, default: "pending"
      t.decimal :subtotal, precision: 12, scale: 2, null: false, default: 0
      t.decimal :discount_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :taxable_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :cgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :sgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :igst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_tax, precision: 12, scale: 2, null: false, default: 0
      t.decimal :grand_total, precision: 12, scale: 2, null: false, default: 0
      t.text :customer_name_snapshot
      t.string :customer_gstin_snapshot
      t.text :customer_address_snapshot
      t.string :customer_state_code_snapshot
      t.text :notes
      t.timestamps
    end
    add_index :sales_invoices, :invoice_number, unique: true
    add_index :sales_invoices, [:customer_id, :invoice_date]
    add_check_constraint :sales_invoices, "invoice_type IN ('wholesale', 'retail')", name: "sales_invoices_invoice_type_valid"

    create_table :sales_invoice_items do |t|
      t.references :sales_invoice, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :discount_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :gst_rate, precision: 5, scale: 2, null: false
      t.decimal :taxable_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :cgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :sgst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :igst_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :tax_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :unit_cost, precision: 12, scale: 4, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :sales_invoice_items, "quantity > 0", name: "sales_invoice_items_quantity_positive"

    create_table :stock_movements do |t|
      t.references :product, null: false, foreign_key: true
      t.string :movement_type, null: false
      t.string :direction, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_cost, precision: 12, scale: 4, null: false, default: 0
      t.string :reference_type
      t.bigint :reference_id
      t.datetime :occurred_at, null: false
      t.text :notes
      t.timestamps
    end
    add_index :stock_movements, [:reference_type, :reference_id]
    add_index :stock_movements, [:product_id, :occurred_at]
    add_check_constraint :stock_movements, "quantity > 0", name: "stock_movements_quantity_positive"
    add_check_constraint :stock_movements, "direction IN ('in', 'out')", name: "stock_movements_direction_valid"

    create_table :payments do |t|
      t.references :vendor, foreign_key: true
      t.references :customer, foreign_key: true
      t.string :payment_type, null: false
      t.date :payment_date, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :payment_mode, null: false
      t.string :reference_number
      t.text :notes
      t.timestamps
    end
    add_check_constraint :payments, "(vendor_id IS NOT NULL AND customer_id IS NULL) OR (vendor_id IS NULL AND customer_id IS NOT NULL)", name: "payments_exactly_one_counterparty"
    add_check_constraint :payments, "amount > 0", name: "payments_amount_positive"

    create_table :payment_allocations do |t|
      t.references :payment, null: false, foreign_key: true
      t.references :purchase_invoice, foreign_key: true
      t.references :sales_invoice, foreign_key: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.timestamps
    end
    add_check_constraint :payment_allocations, "(purchase_invoice_id IS NOT NULL AND sales_invoice_id IS NULL) OR (purchase_invoice_id IS NULL AND sales_invoice_id IS NOT NULL)", name: "payment_allocations_exactly_one_invoice"
    add_check_constraint :payment_allocations, "amount > 0", name: "payment_allocations_amount_positive"

    create_table :purchase_returns do |t|
      t.references :purchase_invoice, null: false, foreign_key: true
      t.references :vendor, null: false, foreign_key: true
      t.string :return_number, null: false
      t.date :return_date, null: false
      t.string :status, null: false, default: "draft"
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.text :notes
      t.timestamps
    end
    add_index :purchase_returns, :return_number, unique: true

    create_table :purchase_return_items do |t|
      t.references :purchase_return, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_cost, precision: 12, scale: 4, null: false
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.timestamps
    end

    create_table :sales_returns do |t|
      t.references :sales_invoice, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.string :return_number, null: false
      t.date :return_date, null: false
      t.string :status, null: false, default: "draft"
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.text :notes
      t.timestamps
    end
    add_index :sales_returns, :return_number, unique: true

    create_table :sales_return_items do |t|
      t.references :sales_return, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_cost, precision: 12, scale: 4, null: false
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.timestamps
    end

    create_table :stock_adjustments do |t|
      t.string :adjustment_number, null: false
      t.date :adjustment_date, null: false
      t.string :reason, null: false
      t.string :status, null: false, default: "draft"
      t.text :notes
      t.timestamps
    end
    add_index :stock_adjustments, :adjustment_number, unique: true

    create_table :stock_adjustment_items do |t|
      t.references :stock_adjustment, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.string :direction, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.decimal :unit_cost, precision: 12, scale: 4, null: false, default: 0
      t.timestamps
    end
  end
end
