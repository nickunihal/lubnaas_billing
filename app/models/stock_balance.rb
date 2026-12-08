class StockBalance < ApplicationRecord
  belongs_to :product

  validates :quantity,
            numericality: { greater_than_or_equal_to: 0 }

  validates :average_cost,
            numericality: { greater_than_or_equal_to: 0 }

  validates :stock_value,
            numericality: { greater_than_or_equal_to: 0 }

  scope :with_stock, -> { where("quantity > 0") }
  scope :out_of_stock, -> { where(quantity: 0) }

  def inventory_value
    stock_value.to_d
  end
end