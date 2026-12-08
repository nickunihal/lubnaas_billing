module PurchaseReturns
  class Finalize
    class Error < StandardError; end

    def initialize(purchase_return)
      @purchase_return = purchase_return
    end

    def call
      @purchase_return.with_lock do
        raise Error, "Only draft returns can be finalized" unless @purchase_return.status == "draft"

        invoice = @purchase_return.purchase_invoice

        unless invoice.finalized?
          raise Error, "Purchase invoice must be finalized"
        end

        unless @purchase_return.vendor_id == invoice.vendor_id
          raise Error, "Return vendor does not match purchase invoice vendor"
        end

        items = @purchase_return.purchase_return_items
        raise Error, "Please add at least one item" if items.empty?

        validate_return_quantities!(invoice, items)

        # Lock stock balances in a consistent order.
        balances = items.map(&:product_id).uniq.sort.index_with do |product_id|
          StockBalance.find_or_create_by!(product_id: product_id)
        end

        balances.each_value(&:lock!)

        items.each do |item|
          balance = balances.fetch(item.product_id)
          quantity = item.quantity.to_d

          if quantity > balance.quantity.to_d
            raise Error,
              "Insufficient stock for #{item.product.design_number}. " \
              "Available: #{balance.quantity}, requested: #{quantity}"
          end

          # Vendor credit uses the original purchase cost, inclusive of GST.
          original_quantity, original_total_amount = original_purchase_cost(invoice, item.product_id)

          credit_unit_cost = (original_total_amount / original_quantity).round(4)

          item.update!(
            unit_cost: credit_unit_cost,
            total_amount: (credit_unit_cost * quantity).round(2)
          )

          # Inventory valuation uses the current weighted-average cost.
          stock_unit_cost = balance.average_cost.to_d
          stock_reduction = (quantity * stock_unit_cost).round(2)
          new_quantity = balance.quantity.to_d - quantity
          new_value = balance.stock_value.to_d - stock_reduction

          if new_quantity.zero?
            new_value = 0
          elsif new_value.negative? && new_value.abs < 0.02
            new_value = 0
          end

          if new_value.negative?
            raise Error, "Stock value would become negative for #{item.product.design_number}"
          end

          balance.update!(
            quantity: new_quantity,
            stock_value: new_value,
            average_cost: new_quantity.zero? ? 0 : (new_value / new_quantity).round(4)
          )

          StockMovement.create!(
            product_id: item.product_id,
            movement_type: "purchase_return",
            direction: "out",
            quantity: quantity,
            unit_cost: stock_unit_cost,
            reference_type: "PurchaseReturn",
            reference_id: @purchase_return.id,
            occurred_at: Time.current,
            notes: "Purchase return #{@purchase_return.return_number}"
          )
        end

        @purchase_return.update!(
          total_amount: items.sum(&:total_amount),
          status: "finalized"
        )
      end

      @purchase_return.reload
    end

    private

    def validate_return_quantities!(invoice, items)
      items.group_by(&:product_id).each do |product_id, return_items|
        requested_quantity = return_items.sum { |item| item.quantity.to_d }

        original_items = invoice.purchase_invoice_items.where(product_id: product_id)
        original_quantity = original_items.sum(:quantity).to_d

        already_returned = PurchaseReturnItem
          .joins(:purchase_return)
          .where(product_id: product_id)
          .where(purchase_returns: {
            purchase_invoice_id: invoice.id,
            status: "finalized"
          })
          .sum(:quantity)
          .to_d

        remaining_quantity = original_quantity - already_returned

        if requested_quantity > remaining_quantity
          product = Product.find(product_id)
          raise Error,
            "Cannot return #{requested_quantity} of #{product.design_number}. " \
            "Remaining returnable quantity: #{remaining_quantity}"
        end

        unless original_items.exists?
          raise Error, "Product #{product_id} is not part of the purchase invoice"
        end
      end
    end

    def original_purchase_cost(invoice, product_id)
      items = invoice.purchase_invoice_items.where(product_id: product_id)

      quantity = items.sum(:quantity).to_d
      total_amount = items.sum(:total_amount).to_d

      raise Error, "Original purchase item not found" unless quantity.positive?

      [quantity, total_amount]
    end
  end
end