class CreateExpenseNumberSequences < ActiveRecord::Migration[8.1]
  def change
    create_table :expense_number_sequences do |t|
      t.integer :year, null: false
      t.integer :last_number, default: 0, null: false

      t.timestamps
    end

    add_index :expense_number_sequences, :year, unique: true
  end
end