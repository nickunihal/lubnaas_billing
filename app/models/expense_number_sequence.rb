class ExpenseNumberSequence < ApplicationRecord
  validates :year, presence: true, uniqueness: true
  validates :last_number, numericality: { greater_than_or_equal_to: 0 }
end