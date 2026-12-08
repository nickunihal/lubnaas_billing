
class SalesInvoice < ApplicationRecord
  STATUSES = %w[draft finalized cancelled].freeze
  INVOICE_TYPES = %w[wholesale retail].freeze
  PAYMENT_STATUSES = %w[pending paid].freeze

  belongs_to :customer

  has_many :sales_invoice_items,
           inverse_of: :sales_invoice,
           dependent: :destroy

  has_many :payment_allocations, dependent: :restrict_with_error
  has_many :payments, through: :payment_allocations

  has_many :sales_returns, dependent: :restrict_with_error

  accepts_nested_attributes_for :sales_invoice_items,
                                allow_destroy: true,
                                reject_if: lambda { |attributes|
                                  attributes["product_id"].blank? &&
                                    attributes["quantity"].blank? &&
                                    attributes["unit_price"].blank?
                                }

  validates :invoice_number, presence: true, uniqueness: true
  validates :invoice_date, presence: true
  validates :invoice_type, inclusion: { in: INVOICE_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :payment_status, inclusion: { in: PAYMENT_STATUSES }
  validates :pricing_basis, inclusion: { in: %w[inclusive] }

  validates :place_of_supply_state_code,
            presence: true,
            if: :finalized?

  validate :must_have_items, if: :finalized?

  scope :recent, -> { order(invoice_date: :desc, id: :desc) }
  scope :finalized, -> { where(status: "finalized") }

  def draft?
    status == "draft"
  end

  def finalized?
    status == "finalized"
  end

  def cancelled?
    status == "cancelled"
  end

  def paid_amount
    payment_allocations.sum(:amount)
  end

  def outstanding_amount
    grand_total.to_d - paid_amount.to_d
  end

  private

  def must_have_items
    if sales_invoice_items.reject(&:marked_for_destruction?).empty?
      errors.add(:sales_invoice_items, "must include at least one item")
    end
  end
end
