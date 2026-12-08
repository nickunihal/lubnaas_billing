
module PurchaseInvoices
  class Finalize
    def initialize(invoice)
      @invoice = invoice
    end

    def call
      @invoice.with_lock do
        raise "Invoice is not a draft" unless @invoice.draft?

        unless @invoice.vendor.state_code.present? &&
               @invoice.place_of_supply_state_code.present?
          raise ArgumentError,
                "Vendor state code and place of supply state code are required."
        end

        RecalculateTotals.new(@invoice).call

        @invoice.vendor_name_snapshot = @invoice.vendor.name
        @invoice.vendor_gstin_snapshot = @invoice.vendor.gstin
        @invoice.vendor_address_snapshot = @invoice.vendor.address
        @invoice.vendor_state_code_snapshot = @invoice.vendor.state_code

        @invoice.status = "finalized"
        @invoice.save!

        @invoice.purchase_invoice_items
                .sort_by(&:product_id)
                .each do |item|
          update_stock(item)
        end
      end

      @invoice
    end

    private

    def update_stock(item)
      balance = StockBalance.create_or_find_by!(
        product_id: item.product_id
      )

      balance.with_lock do
        old_quantity = balance.quantity.to_d
        old_stock_value = balance.stock_value.to_d

        incoming_quantity = item.quantity.to_d

        # Purchase cost includes GST and is reduced by discounts.
        incoming_value = item.total_amount.to_d

        new_quantity = old_quantity + incoming_quantity
        new_stock_value = (old_stock_value + incoming_value).round(2)

        new_average_cost =
          (new_stock_value / new_quantity).round(4)

        balance.update!(
          quantity: new_quantity,
          stock_value: new_stock_value,
          average_cost: new_average_cost
        )

        StockMovement.create!(
          product_id: item.product_id,
          movement_type: "purchase",
          direction: "in",
          quantity: incoming_quantity,
          unit_cost: (incoming_value / incoming_quantity).round(4),
          reference_type: "PurchaseInvoice",
          reference_id: @invoice.id,
          occurred_at: Time.current,
          notes: "Purchase invoice #{@invoice.invoice_number}"
        )
      end
    end
  end
end
