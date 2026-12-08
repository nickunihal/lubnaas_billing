class StockAdjustment < ApplicationRecord
  has_many :stock_adjustment_items, dependent: :restrict_with_error

  enum :status, { draft: "draft", confirmed: "confirmed", cancelled: "cancelled" }
end
