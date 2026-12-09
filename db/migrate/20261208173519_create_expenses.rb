
class CreateExpenses < ActiveRecord::Migration[8.1]
  def change
    create_table :expenses do |t|
      t.string :expense_number, null: false
      t.references :expense_category, null: false, foreign_key: true

      t.date :expense_date, null: false
      t.text :description
      t.string :vendor_name

      # Total amount paid, including GST
      t.decimal :amount, precision: 12, scale: 2, null: false

      # GST breakdown
      t.decimal :gst_rate, precision: 5, scale: 2, default: 0, null: false
      t.string :gst_type, default: "none", null: false

      t.decimal :taxable_amount, precision: 12, scale: 2, default: 0, null: false
      t.decimal :cgst_amount, precision: 12, scale: 2, default: 0, null: false
      t.decimal :sgst_amount, precision: 12, scale: 2, default: 0, null: false
      t.decimal :igst_amount, precision: 12, scale: 2, default: 0, null: false

      t.boolean :input_tax_credit_eligible, default: false, null: false

      t.string :payment_mode, null: false
      t.string :reference_number
      t.text :notes

      t.timestamps
    end

    add_index :expenses, :expense_number, unique: true
    add_index :expenses, :expense_date
    add_index :expenses, [:expense_category_id, :expense_date]

    add_check_constraint :expenses,
                         "amount > 0",
                         name: "expenses_amount_positive"

    add_check_constraint :expenses,
                         "gst_rate >= 0 AND gst_rate <= 100",
                         name: "expenses_gst_rate_valid"

    add_check_constraint :expenses,
                         "gst_type IN ('none', 'intra_state', 'inter_state')",
                         name: "expenses_gst_type_valid"

    add_check_constraint :expenses,
                         "payment_mode IN ('cash', 'upi', 'bank_transfer', 'cheque', 'other')",
                         name: "expenses_payment_mode_valid"
  end
end
