class Expense < ApplicationRecord
  
  attr_readonly :expense_number

  GST_TYPES = %w[none intra_state inter_state].freeze

  PAYMENT_MODES = %w[
    cash
    upi
    bank_transfer
    cheque
    other
  ].freeze

  belongs_to :expense_category

  before_validation :calculate_gst_breakdown

  validates :expense_number, presence: true, uniqueness: true
  validates :expense_date, presence: true
  validates :amount, numericality: { greater_than: 0 }

  validates :gst_rate,
            numericality: {
              greater_than_or_equal_to: 0,
              less_than_or_equal_to: 100
            }

  validates :gst_type, inclusion: { in: GST_TYPES }
  validates :payment_mode, inclusion: { in: PAYMENT_MODES }

  validates :taxable_amount,
            :cgst_amount,
            :sgst_amount,
            :igst_amount,
            numericality: { greater_than_or_equal_to: 0 }

  before_validation :assign_expense_number, on: :create

  private

  def assign_expense_number
    self.expense_number = Expenses::GenerateNumber.new.call
  end
  
  def calculate_gst_breakdown
    return unless amount.present? && gst_rate.present? && GST_TYPES.include?(gst_type)

    result = Expenses::CalculateGst.new(
      amount: amount,
      gst_rate: gst_rate,
      gst_type: gst_type
    ).call

    self.taxable_amount = result[:taxable_amount]
    self.cgst_amount = result[:cgst_amount]
    self.sgst_amount = result[:sgst_amount]
    self.igst_amount = result[:igst_amount]
  end

end