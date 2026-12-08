
class PaymentAllocation < ApplicationRecord
  belongs_to :payment
  belongs_to :purchase_invoice, optional: true
  belongs_to :sales_invoice, optional: true

  validates :amount,
            numericality: { greater_than: 0 }

  validate :exactly_one_invoice
  validate :invoice_matches_payment
  validate :invoice_belongs_to_counterparty

  private

  def exactly_one_invoice
    if purchase_invoice_id.present? == sales_invoice_id.present?
      errors.add(:base, "Select exactly one invoice.")
    end
  end

  def invoice_matches_payment
    if payment&.payment_type == "vendor_payment" &&
       purchase_invoice_id.blank?
      errors.add(:purchase_invoice, "must be selected.")
    elsif payment&.payment_type == "customer_receipt" &&
          sales_invoice_id.blank?
      errors.add(:sales_invoice, "must be selected.")
    end
  end

  def invoice_belongs_to_counterparty
    if purchase_invoice && payment&.vendor_id != purchase_invoice.vendor_id
      errors.add(:purchase_invoice, "must belong to the selected vendor.")
    end

    if sales_invoice && payment&.customer_id != sales_invoice.customer_id
      errors.add(:sales_invoice, "must belong to the selected customer.")
    end
  end
end
