
class PurchaseInvoice < ApplicationRecord
  STATUSES = %w[draft finalized cancelled].freeze

  belongs_to :vendor

  has_many :purchase_invoice_items,
           inverse_of: :purchase_invoice,
           dependent: :destroy

  has_many :payment_allocations, dependent: :restrict_with_error
  has_many :payments, through: :payment_allocations
  
  has_many :purchase_returns, dependent: :restrict_with_error

  accepts_nested_attributes_for :purchase_invoice_items,
                                allow_destroy: true,
                                reject_if: lambda { |attributes|
                                  attributes["product_id"].blank? &&
                                    attributes["quantity"].blank? &&
                                    attributes["unit_price"].blank?
                                }

  validates :invoice_number, presence: true, uniqueness: true
  validates :invoice_date, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :pricing_basis, inclusion: { in: %w[inclusive] }

  validates :place_of_supply_state_code, presence: true,
            if: :finalized?

  validate :must_have_items, if: :finalized?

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

  def payment_status
    return "unpaid" if paid_amount.zero?
    return "paid" if outstanding_amount <= 0

    "partially_paid"
  end

  private

  def must_have_items
    errors.add(:purchase_invoice_items, "must include at least one item") if purchase_invoice_items.reject(&:marked_for_destruction?).empty?
  end
end
