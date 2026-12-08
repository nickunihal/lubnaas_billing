
class SalesInvoiceItem < ApplicationRecord
  belongs_to :sales_invoice
  belongs_to :product

  validates :quantity,
            numericality: { greater_than: 0 }

  validates :unit_price,
            numericality: { greater_than_or_equal_to: 0 }

  validates :discount_amount,
            numericality: { greater_than_or_equal_to: 0 }

  validates :gst_rate,
            numericality: {
              greater_than_or_equal_to: 0,
              less_than_or_equal_to: 100
            }

  validate :discount_cannot_exceed_gross_amount

  def gross_amount_for_calculation
    (quantity.to_d * unit_price.to_d).round(2)
  end

  private

  def discount_cannot_exceed_gross_amount
    if discount_amount.to_d > gross_amount_for_calculation
      errors.add(:discount_amount, "cannot exceed the item amount")
    end
  end
end
