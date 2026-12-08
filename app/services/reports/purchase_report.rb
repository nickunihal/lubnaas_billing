
module Reports
  class PurchaseReport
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
      PurchaseInvoice
        .finalized
        .includes(:vendor)
        .where(invoice_date: @date_range)
        .order(invoice_date: :desc, id: :desc)
    end

    def returns
      PurchaseReturn
        .finalized
        .includes(:vendor, :purchase_invoice)
        .where(return_date: @date_range)
        .order(return_date: :desc, id: :desc)
    end

    def summary
      finalized_invoices = PurchaseInvoice.finalized.where(invoice_date: @date_range)
      finalized_returns = PurchaseReturn.finalized.where(return_date: @date_range)

      gross_purchases = finalized_invoices.sum(:grand_total).to_d
      purchase_returns = finalized_returns.sum(:total_amount).to_d

      {
        invoice_count: finalized_invoices.count,
        gross_purchases: gross_purchases,
        purchase_returns: purchase_returns,
        net_purchases: gross_purchases - purchase_returns
      }
    end

    def product_wise
      purchased = PurchaseInvoiceItem
        .joins(:purchase_invoice, :product)
        .where(purchase_invoices: {
          status: "finalized",
          invoice_date: @date_range
        })
        .group(
          "products.id",
          "products.design_number",
          "products.name"
        )
        .select(
          "products.id",
          "products.design_number",
          "products.name",
          "SUM(purchase_invoice_items.quantity) AS quantity_purchased",
          "SUM(purchase_invoice_items.total_amount) AS gross_purchases"
        )

      returned = PurchaseReturnItem
        .joins(:purchase_return)
        .where(purchase_returns: {
          status: "finalized",
          return_date: @date_range
        })
        .group(:product_id)
        .sum(:quantity)

      returned_amounts = PurchaseReturnItem
        .joins(:purchase_return)
        .where(purchase_returns: {
          status: "finalized",
          return_date: @date_range
        })
        .group(:product_id)
        .sum(:total_amount)

      purchased.map do |item|
        quantity_purchased = item.quantity_purchased.to_d
        quantity_returned = returned[item.id].to_d
        gross_amount = item.gross_purchases.to_d
        return_amount = returned_amounts[item.id].to_d

        {
          design_number: item.design_number,
          product_name: item.name,
          quantity_purchased: quantity_purchased,
          quantity_returned: quantity_returned,
          net_quantity: quantity_purchased - quantity_returned,
          gross_purchases: gross_amount,
          purchase_returns: return_amount,
          net_purchases: gross_amount - return_amount
        }
      end
    end
  end
end
