class ReturnSettlement < ApplicationRecord
  SETTLEMENT_TYPES = %w[
    customer_refund
    vendor_credit
  ].freeze

  PAYMENT_MODES = %w[
    cash
    upi
    bank_transfer
    cheque
    other
  ].freeze

  belongs_to :sales_return, optional: true
  belongs_to :purchase_return, optional: true

  validates :settlement_type, inclusion: { in: SETTLEMENT_TYPES }
  validates :settlement_date, presence: true
  validates :amount, numericality: { greater_than: 0 }

  validate :exactly_one_return
  validate :settlement_matches_return
  validate :valid_payment_mode

  private

  def exactly_one_return
    if sales_return.present? == purchase_return.present?
      errors.add(:base, "Must belong to exactly one return")
    end
  end

  def settlement_matches_return
    if sales_return.present? && settlement_type != "customer_refund"
      errors.add(:settlement_type, "must be customer_refund for a sales return")
    end

    if purchase_return.present? && settlement_type != "vendor_credit"
      errors.add(:settlement_type, "must be vendor_credit for a purchase return")
    end
  end

  def valid_payment_mode
    if settlement_type == "customer_refund"
      unless PAYMENT_MODES.include?(payment_mode)
        errors.add(:payment_mode, "must be a valid payment mode")
      end
    elsif payment_mode.present?
      errors.add(:payment_mode, "must be blank for vendor credits")
    end
  end
end