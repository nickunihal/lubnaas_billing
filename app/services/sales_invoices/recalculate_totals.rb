
module SalesInvoices
  class RecalculateTotals
    def initialize(invoice)
      @invoice = invoice
    end

    def call
      items = @invoice.sales_invoice_items.reject(&:marked_for_destruction?)

      items.each { |item| calculate_item(item) }

      @invoice.subtotal = items.sum(&:gross_amount_for_calculation)
      @invoice.discount_amount = items.sum { |item| item.discount_amount.to_d }
      @invoice.taxable_amount = items.sum { |item| item.taxable_amount.to_d }
      @invoice.cgst_amount = items.sum { |item| item.cgst_amount.to_d }
      @invoice.sgst_amount = items.sum { |item| item.sgst_amount.to_d }
      @invoice.igst_amount = items.sum { |item| item.igst_amount.to_d }
      @invoice.total_tax = items.sum { |item| item.tax_amount.to_d }
      @invoice.grand_total = items.sum { |item| item.total_amount.to_d }

      @invoice
    end

    private

    def calculate_item(item)
      gross_amount = item.gross_amount_for_calculation
      discount = item.discount_amount.to_d
      net_amount = gross_amount - discount

      gst_rate = item.gst_rate.to_d
      taxable_amount = (net_amount / (1 + gst_rate / 100)).round(2)
      tax_amount = net_amount - taxable_amount

      item.taxable_amount = taxable_amount
      item.tax_amount = tax_amount
      item.total_amount = net_amount

      calculate_tax_split(item, tax_amount)
    end

    def calculate_tax_split(item, tax_amount)
      if @invoice.place_of_supply_state_code.blank?
        item.cgst_amount = 0
        item.sgst_amount = 0
        item.igst_amount = 0
      elsif @invoice.place_of_supply_state_code == Business::STATE_CODE
        item.cgst_amount = (tax_amount / 2).round(2)
        item.sgst_amount = tax_amount - item.cgst_amount
        item.igst_amount = 0
      else
        item.cgst_amount = 0
        item.sgst_amount = 0
        item.igst_amount = tax_amount
      end
    end
  end
end
