module SalesReturns
  class Finalize
    class Error < StandardError; end

    def initialize(sales_return)
      @sales_return = sales_return
    end

    def call
      @sales_return.with_lock do
        validate_return!

        items = @sales_return.sales_return_items.to_a

        balances = items.map(&:product_id).uniq.sort.index_with do |product_id|
          StockBalance.find_by!(product_id: product_id)
        end

        balances.each_value(&:lock!)

        items.each do |item|
          original_quantity, original_revenue, original_cost =
            original_sale_values(item.product_id)

          previously_returned = previously_returned_quantity(item.product_id)

          remaining_quantity = original_quantity - previously_returned

          if item.quantity.to_d > remaining_quantity
            raise Error,
                  "Return quantity exceeds remaining sold quantity for design #{item.product.design_number}"
          end

          # Customer credit is based on original GST-inclusive selling price.
          credit_unit_price = (original_revenue / original_quantity).round(4)

          # Inventory is restored at the cost captured during the original sale.
          cost_unit = (original_cost / original_quantity).round(4)

          item.update!(
            unit_price: credit_unit_price,
            unit_cost: cost_unit,
            total_amount: (credit_unit_price * item.quantity.to_d).round(2)
          )

          balance = balances.fetch(item.product_id)

          new_quantity = balance.quantity.to_d + item.quantity.to_d
          new_stock_value = balance.stock_value.to_d +
                            (cost_unit * item.quantity.to_d)

          balance.update!(
            quantity: new_quantity,
            stock_value: new_stock_value,
            average_cost: new_quantity.positive? ?
              (new_stock_value / new_quantity).round(4) : 0
          )

          StockMovement.create!(
            product_id: item.product_id,
            movement_type: "sales_return",
            direction: "in",
            quantity: item.quantity,
            unit_cost: cost_unit,
            reference_type: "SalesReturn",
            reference_id: @sales_return.id,
            occurred_at: Time.current,
            notes: "Sales return #{@sales_return.return_number}"
          )
        end

        @sales_return.update!(
          total_amount: items.sum(&:total_amount),
          status: "finalized"
        )
      end

      @sales_return
    end

    private

    def validate_return!
      raise Error, "Return is already finalized" unless @sales_return.draft?

      invoice = @sales_return.sales_invoice

      raise Error, "Original sales invoice must be finalized" unless invoice.finalized?

      unless @sales_return.customer_id == invoice.customer_id
        raise Error, "Customer does not match original sales invoice"
      end

      if @sales_return.sales_return_items.reject(&:marked_for_destruction?).empty?
        raise Error, "Add at least one item to the return"
      end
    end

    def original_sale_values(product_id)
      items = @sales_return.sales_invoice.sales_invoice_items
                            .where(product_id: product_id)

      quantity = items.sum(:quantity).to_d
      revenue = items.sum(:total_amount).to_d
      cost = items.sum("quantity * unit_cost").to_d

      raise Error, "Original sale item not found" unless quantity.positive?

      [quantity, revenue, cost]
    end

    def previously_returned_quantity(product_id)
      SalesReturnItem
        .joins(:sales_return)
        .where(
          product_id: product_id,
          sales_returns: {
            sales_invoice_id: @sales_return.sales_invoice_id,
            status: "finalized"
          }
        )
        .where.not(sales_returns: { id: @sales_return.id })
        .sum(:quantity)
        .to_d
    end
  end
end