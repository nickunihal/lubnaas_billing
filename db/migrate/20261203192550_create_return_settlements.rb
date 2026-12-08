class CreateReturnSettlements < ActiveRecord::Migration[8.1]
  def change
    create_table :return_settlements do |t|
      t.references :sales_return, foreign_key: true
      t.references :purchase_return, foreign_key: true

      t.string :settlement_type, null: false
      t.date :settlement_date, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false

      t.string :payment_mode
      t.string :reference_number
      t.text :notes

      t.timestamps
    end

    add_check_constraint :return_settlements,
      "(sales_return_id IS NOT NULL AND purchase_return_id IS NULL) OR " \
      "(sales_return_id IS NULL AND purchase_return_id IS NOT NULL)",
      name: "return_settlements_exactly_one_return"

    add_check_constraint :return_settlements,
      "amount > 0",
      name: "return_settlements_amount_positive"

    add_index :return_settlements, :settlement_type
  end
end