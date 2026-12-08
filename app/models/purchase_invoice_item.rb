
class PurchaseInvoiceItem < ApplicationRecord
  belongs_to :purchase_invoice, inverse_of: :purchase_invoice_items
  belongs_to :product

  validates :quantity,
            numericality: { greater_than: 0 }

  validates :unit_price,
            numericality: { greater_than_or_equal_to: 0 }

  validates :discount_amount,
            numericality: { greater_than_or_equal_to: 0 }

  validates :gst_rate,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }

  validate :discount_cannot_exceed_line_value

  def gross_amount_for_calculation
    (quantity.to_d * unit_price.to_d).round(2)
  end

  private

  def discount_cannot_exceed_line_value
    return if quantity.blank? || unit_price.blank? || discount_amount.blank?
    return unless quantity.to_d.positive?

    gross_amount = quantity.to_d * unit_price.to_d

    if discount_amount.to_d > gross_amount
      errors.add(:discount_amount, "cannot exceed the line value")
    end
  end

end
