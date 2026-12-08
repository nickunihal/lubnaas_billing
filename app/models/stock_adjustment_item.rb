class StockAdjustmentItem < ApplicationRecord
  belongs_to :stock_adjustment
  belongs_to :product
  enum :direction, { :"in" => "in", out: "out" }
  validates :quantity, numericality: { greater_than: 0 }
end
