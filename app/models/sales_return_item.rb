class SalesReturnItem < ApplicationRecord
  belongs_to :sales_return
  belongs_to :product

  attribute :unit_cost, :decimal, default: 0
  attribute :unit_price, :decimal, default: 0

  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_cost, numericality: { greater_than_or_equal_to: 0 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0 }
  validates :total_amount, numericality: { greater_than_or_equal_to: 0 }
end