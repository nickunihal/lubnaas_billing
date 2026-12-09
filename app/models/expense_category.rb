
class ExpenseCategory < ApplicationRecord
  has_many :expenses, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
