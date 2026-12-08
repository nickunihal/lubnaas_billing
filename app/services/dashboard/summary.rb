module Dashboard
  class Summary
    def initialize(start_date:, end_date:)
      @date_range = start_date..end_date
    end

    def call
      {
        sales: sales_summary,
        purchases: purchase_summary,
        payments: payment_summary,
        inventory: inventory_summary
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
  end
end