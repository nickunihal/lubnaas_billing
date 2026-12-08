
class Vendor < ApplicationRecord
  has_many :purchase_invoices, dependent: :restrict_with_error
  has_many :purchase_returns, dependent: :restrict_with_error

  has_many :purchase_returns, dependent: :restrict_with_error

  validates :name, presence: true
  validates :gstin, uniqueness: true, allow_blank: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP },
                    allow_blank: true

  scope :active, -> { where(status: true) }

  scope :search, ->(query) {
    where(
      "name ILIKE :query OR gstin ILIKE :query OR phone ILIKE :query",
      query: "%#{sanitize_sql_like(query)}%"
    )
  }
end
