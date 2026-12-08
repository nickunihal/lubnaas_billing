
class Customer < ApplicationRecord
  has_many :sales_invoices, dependent: :restrict_with_error
  has_many :sales_returns, dependent: :restrict_with_error

  CUSTOMER_TYPES = %w[wholesale retail].freeze

  validates :name, presence: true
  validates :customer_type, inclusion: { in: CUSTOMER_TYPES }
  validates :gstin, uniqueness: true, allow_blank: true
  validates :email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true

  scope :active, -> { where(status: true) }

  scope :wholesale, -> { where(customer_type: "wholesale") }
  scope :retail, -> { where(customer_type: "retail") }

  scope :search, ->(query) {
    where(
      "name ILIKE :query OR gstin ILIKE :query OR phone ILIKE :query",
      query: "%#{sanitize_sql_like(query)}%"
    )
  }
end
