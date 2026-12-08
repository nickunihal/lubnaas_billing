
class Product < ApplicationRecord
  has_one_attached :image

  has_one :stock_balance, dependent: :restrict_with_error
  has_many :stock_movements, dependent: :restrict_with_error
  has_many :purchase_invoice_items, dependent: :restrict_with_error
  has_many :sales_invoice_items, dependent: :restrict_with_error

  validates :design_number, presence: true, uniqueness: true
  validates :name, presence: true
  validates :gst_rate,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }

  validates :default_wholesale_price,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true

  validates :default_retail_price,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true

  scope :active, -> { where(status: true) }
  scope :search, ->(query) {
    where(
      "design_number ILIKE :query OR name ILIKE :query",
      query: "%#{sanitize_sql_like(query)}%"
    )
  }
end
