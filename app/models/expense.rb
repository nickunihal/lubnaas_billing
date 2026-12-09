
class Expense < ApplicationRecord
  GST_TYPES = %w[none intra_state inter_state].freeze

  PAYMENT_MODES = %w[
    cash
    upi
    bank_transfer
    cheque
    other
  ].freeze

  belongs_to :expense_category

  validates :expense_number, presence: true, uniqueness: true
  validates :expense_date, presence: true
  validates :amount, numericality: { greater_than: 0 }

  validates :gst_rate,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }

  validates :gst_type, inclusion: { in: GST_TYPES }
  validates :payment_mode, inclusion: { in: PAYMENT_MODES }

  validates :taxable_amount,
            :cgst_amount,
            :sgst_amount,
            :igst_amount,
            numericality: { greater_than_or_equal_to: 0 }
end
