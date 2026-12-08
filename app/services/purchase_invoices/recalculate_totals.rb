
module PurchaseInvoices
  class RecalculateTotals
    def initialize(invoice)
      @invoice = invoice
    end

    def call
      items = @invoice.purchase_invoice_items.reject(&:marked_for_destruction?)

      items.each do |item|
        calculate_item(item)
      end

      @invoice.subtotal =
        items.sum(&:gross_amount_for_calculation)

      @invoice.discount_amount =
        items.sum { |item| item.discount_amount.to_d }

      @invoice.taxable_amount =
        items.sum { |item| item.taxable_amount.to_d }

      @invoice.cgst_amount =
        items.sum { |item| item.cgst_amount.to_d }

      @invoice.sgst_amount =
        items.sum { |item| item.sgst_amount.to_d }

      @invoice.igst_amount =
        items.sum { |item| item.igst_amount.to_d }

      @invoice.total_tax =
        items.sum { |item| item.tax_amount.to_d }

      @invoice.grand_total =
        items.sum { |item| item.total_amount.to_d }

      @invoice
    end

    private

    def calculate_item(item)
      quantity = item.quantity.to_d
      unit_price = item.unit_price.to_d
      discount = item.discount_amount.to_d
      gst_rate = item.gst_rate.to_d

      gross_amount = (quantity * unit_price).round(2)
      net_amount = gross_amount - discount

      taxable_amount =
        (net_amount / (1 + gst_rate / 100)).round(2)

      tax_amount = net_amount - taxable_amount

      item.taxable_amount = taxable_amount
      item.tax_amount = tax_amount
      item.total_amount = net_amount

      calculate_tax_split(item, tax_amount)
    end

    def calculate_tax_split(item, tax_amount)
      unless state_codes_available?
        item.cgst_amount = 0
        item.sgst_amount = 0
        item.igst_amount = 0
        return
      end

      if interstate?
        item.cgst_amount = 0
        item.sgst_amount = 0
        item.igst_amount = tax_amount
      else
        item.cgst_amount = (tax_amount / 2).round(2)
        item.sgst_amount = tax_amount - item.cgst_amount
        item.igst_amount = 0
      end
    end

    def state_codes_available?
      @invoice.vendor&.state_code.present? &&
        @invoice.place_of_supply_state_code.present?
    end

    def interstate?
      @invoice.vendor.state_code !=
        @invoice.place_of_supply_state_code
    end
  end
end
