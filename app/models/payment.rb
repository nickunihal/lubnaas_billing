
class Payment < ApplicationRecord
  PAYMENT_TYPES = %w[vendor_payment customer_receipt].freeze

  PAYMENT_MODES = %w[
    cash
    upi
    bank_transfer
    cheque
    other
  ].freeze

  belongs_to :vendor, optional: true
  belongs_to :customer, optional: true

  has_many :payment_allocations, dependent: :destroy

  has_many :purchase_invoices,
           through: :payment_allocations

  has_many :sales_invoices, through: :payment_allocations

  accepts_nested_attributes_for :payment_allocations,
                                allow_destroy: true,
                                reject_if: :all_blank

  validates :payment_type, inclusion: { in: PAYMENT_TYPES }
  validates :payment_date, presence: true
  validates :amount,
            numericality: { greater_than: 0 }

  validates :payment_mode, inclusion: { in: PAYMENT_MODES }

  validate :exactly_one_counterparty
  validate :counterparty_matches_payment_type
  validate :allocations_do_not_exceed_payment

  scope :vendor_payments, -> {
    where(payment_type: "vendor_payment")
  }

  def allocated_amount
    payment_allocations.reject(&:marked_for_destruction?)
                       .sum { |allocation| allocation.amount.to_d }
  end

  def unallocated_amount
    amount.to_d - allocated_amount
  end

  private

  def exactly_one_counterparty
    if vendor_id.present? == customer_id.present?
      errors.add(:base, "Select exactly one vendor or customer.")
    end
  end

  def counterparty_matches_payment_type
    if payment_type == "vendor_payment" && vendor_id.blank?
      errors.add(:vendor, "must be selected for a vendor payment.")
    elsif payment_type == "customer_receipt" && customer_id.blank?
      errors.add(:customer, "must be selected for a customer receipt.")
    end
  end

  def allocations_do_not_exceed_payment
    return if amount.blank?

    if allocated_amount > amount.to_d
      errors.add(:amount, "cannot be less than the allocated amount.")
    end
  end
end
