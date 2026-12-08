class StockMovement < ApplicationRecord
  belongs_to :product

  enum :direction, { :"in" => "in", out: "out" }
  enum :movement_type, {
    purchase: "purchase",
    sale: "sale",
    purchase_return: "purchase_return",
    sales_return: "sales_return",
    adjustment: "adjustment"
  }

  DIRECTIONS = %w[in out].freeze

  validates :movement_type, presence: true
  validates :direction, inclusion: { in: DIRECTIONS }
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_cost, numericality: { greater_than_or_equal_to: 0 }
  validates :occurred_at, presence: true

  scope :recent, -> { order(occurred_at: :desc, id: :desc) }
  scope :incoming, -> { where(direction: "in") }
  scope :outgoing, -> { where(direction: "out") }

  def total_value
    (quantity.to_d * unit_cost.to_d).round(2)
  end

end
