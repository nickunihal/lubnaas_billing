
module Dashboard
  class Summary
    def initialize(start_date:, end_date:)
      @date_range = start_date..end_date
    end

    def call
      profitability = profitability_summary
      expenses = expense_summary

      profitability[:operating_profit] =
        profitability[:gross_profit] - expenses[:total_expenses]

      {
        sales: sales_summary,
        purchases: purchase_summary,
        payments: payment_summary,
        inventory: inventory_summary,
        profitability: profitability,
        expenses: expenses
      }
    end

    private

    def sales_summary
      invoices = SalesInvoice.finalized.where(invoice_date: @date_range)
      returns = SalesReturn.finalized.where(return_date: @date_range)

      gross_sales = invoices.sum(:grand_total).to_d
      sales_returns = returns.sum(:total_amount).to_d

      {
        invoice_count: invoices.count,
        gross_sales: gross_sales,
        sales_returns: sales_returns,
        net_sales: gross_sales - sales_returns
      }
    end

    def purchase_summary
      invoices = PurchaseInvoice.finalized.where(invoice_date: @date_range)
      returns = PurchaseReturn.finalized.where(return_date: @date_range)

      gross_purchases = invoices.sum(:grand_total).to_d
      purchase_returns = returns.sum(:total_amount).to_d

      {
        invoice_count: invoices.count,
        gross_purchases: gross_purchases,
        purchase_returns: purchase_returns,
        net_purchases: gross_purchases - purchase_returns
      }
    end

    def payment_summary
      payments = Payment.where(payment_date: @date_range)
      settlements = ReturnSettlement.where(settlement_date: @date_range)

      {
        customer_collections: payments
          .where(payment_type: "customer_receipt")
          .sum(:amount).to_d,

        vendor_payments: payments
          .where(payment_type: "vendor_payment")
          .sum(:amount).to_d,

        customer_refunds: settlements
          .where(settlement_type: "customer_refund")
          .sum(:amount).to_d,

        vendor_credits: settlements
          .where(settlement_type: "vendor_credit")
          .sum(:amount).to_d
      }
    end

    def inventory_summary
      {
        design_count: Product.active.count,
        stock_quantity: StockBalance.sum(:quantity).to_d,
        stock_value: StockBalance.sum(:stock_value).to_d,
        low_stock_count: StockBalance.where("quantity > 0 AND quantity <= 5").count,
        out_of_stock_count: Product.active
          .left_joins(:stock_balance)
          .where("stock_balances.id IS NULL OR stock_balances.quantity = 0")
          .count
      }
    end

    def profitability_summary
      invoice_items = SalesInvoiceItem
        .joins(:sales_invoice)
        .where(
          sales_invoices: {
            status: "finalized",
            invoice_date: @date_range
          }
        )

      sales_revenue = invoice_items.sum(:taxable_amount).to_d
      cost_of_goods_sold = invoice_items.sum("quantity * unit_cost").to_d

      return_items = SalesReturnItem
        .joins(:sales_return)
        .includes(sales_return: :sales_invoice)
        .where(
          sales_returns: {
            status: "finalized",
            return_date: @date_range
          }
        )

      returned_revenue = 0.to_d
      returned_cost = 0.to_d

      return_items.each do |item|
        original_items = item.sales_return.sales_invoice
          .sales_invoice_items
          .where(product_id: item.product_id)

        original_total = original_items.sum(:total_amount).to_d
        original_taxable = original_items.sum(:taxable_amount).to_d

        if original_total.positive?
          returned_revenue +=
            item.total_amount.to_d * original_taxable / original_total
        end

        returned_cost += item.quantity.to_d * item.unit_cost.to_d
      end

      net_sales = sales_revenue - returned_revenue
      net_cost = cost_of_goods_sold - returned_cost
      gross_profit = net_sales - net_cost

      {
        net_sales: net_sales,
        cost_of_goods_sold: net_cost,
        gross_profit: gross_profit,
        gross_profit_margin: net_sales.positive? ?
          (gross_profit / net_sales * 100).round(2) : 0.to_d
      }
    end

    def expense_summary
      expenses = Expense
        .includes(:expense_category)
        .where(expense_date: @date_range)

      category_totals = expenses
        .joins(:expense_category)
        .group("expense_categories.name")
        .sum(:amount)

      top_category = category_totals.max_by { |_name, amount| amount }

      {
        total_expenses: expenses.sum(:amount).to_d,
        expense_count: expenses.count,
        top_category: top_category&.first,
        top_category_amount: top_category&.last.to_d
      }
    end
  end
end
