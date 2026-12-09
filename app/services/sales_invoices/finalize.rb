# app/services/sales_invoices/finalize.rb

module SalesInvoices
  class Finalize
    class Error < StandardError; end

    def initialize(invoice)
      @invoice = invoice
    end

    def call
      @invoice.with_lock do
      paid_amount = @invoice.payment_allocations.sum(:amount).to_d

      if paid_amount < @invoice.grand_total.to_d
        raise Error, "Invoice must be fully paid before it can be finalized."
      end

        SalesInvoices::RecalculateTotals.new(@invoice).call

        @invoice.customer_name_snapshot = @invoice.customer.name
        @invoice.customer_gstin_snapshot = @invoice.customer.gstin
        @invoice.customer_address_snapshot = customer_address
        @invoice.customer_state_code_snapshot = @invoice.customer.state_code

        @invoice.status = "finalized"
        @invoice.payment_status = "paid"

        unless @invoice.save
          raise ActiveRecord::RecordInvalid, @invoice
        end

        process_stock_movements!
      end

      @invoice
    end

    private

    def process_stock_movements!
      items = @invoice.sales_invoice_items.includes(:product).order(:product_id)

      # Lock stock balances in a consistent order.
      product_ids = items.map(&:product_id).uniq.sort

      balances = StockBalance
        .where(product_id: product_ids)
        .order(:product_id)
        .lock
        .index_by(&:product_id)

      items.each do |item|
        balance = balances[item.product_id]

        raise Error, "Stock balance not found for #{item.product.design_number}" unless balance

        quantity = item.quantity.to_d

        if balance.quantity < quantity
          raise Error,
                "Insufficient stock for #{item.product.design_number}. Available: #{balance.quantity}, Required: #{quantity}"
        end

        unit_cost = balance.average_cost.to_d
        stock_value_reduction = (quantity * unit_cost).round(2)

        item.update!(unit_cost: unit_cost)

        balance.quantity -= quantity
        balance.stock_value -= stock_value_reduction
        balance.stock_value = 0 if balance.stock_value.abs < 0.01

        balance.save!

        StockMovement.create!(
          product_id: item.product_id,
          movement_type: "sale",
          direction: "out",
          quantity: quantity,
          unit_cost: unit_cost,
          reference_type: "SalesInvoice",
          reference_id: @invoice.id,
          occurred_at: Time.current,
          notes: "Sales invoice #{@invoice.invoice_number}"
        )
      end
    end

    def customer_address
      [
        @invoice.customer.address,
        @invoice.customer.city,
        @invoice.customer.state,
        @invoice.customer.pincode
      ].compact_blank.join(", ")
    end
  end
end