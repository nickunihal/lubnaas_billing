
module Reports
  class SalesReport
    def initialize(start_date:, end_date:)
      @date_range = start_date..end_date
    end

    def call
      {
        summary: summary,
        invoices: invoices,
        returns: returns,
        product_wise: product_wise
      }
    end

    private

    def invoices
      SalesInvoice
        .finalized
        .includes(:customer)
        .where(invoice_date: @date_range)
        .order(invoice_date: :desc, id: :desc)
    end

    def summary
      finalized_invoices = SalesInvoice.finalized
        .where(invoice_date: @date_range)

      finalized_returns = SalesReturn.finalized
        .where(return_date: @date_range)

      gross_sales = finalized_invoices.sum(:grand_total).to_d
      sales_returns = finalized_returns.sum(:total_amount).to_d

      {
        invoice_count: finalized_invoices.count,
        gross_sales: gross_sales,
        sales_returns: sales_returns,
        net_sales: gross_sales - sales_returns
      }
    end

    def product_wise
      sold = SalesInvoiceItem
        .joins(:sales_invoice)
        .joins(:product)
        .where(sales_invoices: {
          status: "finalized",
          invoice_date: @date_range
        })
        .group("products.id", "products.design_number", "products.name")
        .select(
          "products.id",
          "products.design_number",
          "products.name",
          "SUM(sales_invoice_items.quantity) AS quantity_sold",
          "SUM(sales_invoice_items.total_amount) AS gross_sales"
        )

      returned = SalesReturnItem
        .joins(:sales_return)
        .where(sales_returns: {
          status: "finalized",
          return_date: @date_range
        })
        .group(:product_id)
        .sum(:quantity)

      returned_amounts = SalesReturnItem
        .joins(:sales_return)
        .where(sales_returns: {
          status: "finalized",
          return_date: @date_range
        })
        .group(:product_id)
        .sum(:total_amount)

      sold.map do |item|
        quantity_returned = returned[item.id].to_d
        return_amount = returned_amounts[item.id].to_d
        gross_amount = item.gross_sales.to_d

        {
          design_number: item.design_number,
          product_name: item.name,
          quantity_sold: item.quantity_sold.to_d,
          quantity_returned: quantity_returned,
          net_quantity: item.quantity_sold.to_d - quantity_returned,
          gross_sales: gross_amount,
          sales_returns: return_amount,
          net_sales: gross_amount - return_amount
        }
      end
    end

    def returns
      SalesReturn
        .finalized
        .includes(:customer, :sales_invoice)
        .where(return_date: @date_range)
        .order(return_date: :desc, id: :desc)
    end

  end
end
