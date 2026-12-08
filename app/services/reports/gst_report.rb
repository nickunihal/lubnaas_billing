
module Reports
  class GstReport
    TAX_FIELDS = %i[
      taxable_amount
      cgst_amount
      sgst_amount
      igst_amount
      tax_amount
    ].freeze

    def initialize(start_date:, end_date:)
      @date_range = start_date..end_date
    end

    def call
      sales_invoices = SalesInvoice.finalized
        .where(invoice_date: @date_range)
        .includes(:sales_invoice_items)

      purchase_invoices = PurchaseInvoice.finalized
        .where(invoice_date: @date_range)
        .includes(:purchase_invoice_items)

      sales_returns = SalesReturn.finalized
        .where(return_date: @date_range)
        .includes(:sales_return_items, sales_invoice: :sales_invoice_items)

      purchase_returns = PurchaseReturn.finalized
        .where(return_date: @date_range)
        .includes(:purchase_return_items, purchase_invoice: :purchase_invoice_items)

      sales_tax = totals_for(sales_invoices.flat_map(&:sales_invoice_items))
      purchase_tax = totals_for(purchase_invoices.flat_map(&:purchase_invoice_items))

      sales_return_tax = return_tax_totals(
        sales_returns,
        :sales_invoice,
        :sales_invoice_items,
        :sales_return_items
      )

      purchase_return_tax = return_tax_totals(
        purchase_returns,
        :purchase_invoice,
        :purchase_invoice_items,
        :purchase_return_items
      )

      {
        summary: {
          sales: sales_tax,
          sales_returns: sales_return_tax,
          net_sales: subtract_totals(sales_tax, sales_return_tax),

          purchases: purchase_tax,
          purchase_returns: purchase_return_tax,
          net_purchases: subtract_totals(purchase_tax, purchase_return_tax)
        },
        sales_invoices: sales_invoices,
        purchase_invoices: purchase_invoices,
        sales_returns: sales_returns,
        purchase_returns: purchase_returns,
        sales_return_details: sales_returns.map do |return_record|
          {
            return: return_record,
            tax: return_tax_totals(
              [return_record],
              :sales_invoice,
              :sales_invoice_items,
              :sales_return_items
            )
          }
        end,

        purchase_return_details: purchase_returns.map do |return_record|
          {
            return: return_record,
            tax: return_tax_totals(
              [return_record],
              :purchase_invoice,
              :purchase_invoice_items,
              :purchase_return_items
            )
          }
        end
      }
    end

    private

    def totals_for(items)
      TAX_FIELDS.index_with do |field|
        items.sum { |item| item.public_send(field).to_d }
      end
    end

    def subtract_totals(first, second)
      TAX_FIELDS.index_with do |field|
        first[field] - second[field]
      end
    end

    def return_tax_totals(returns, invoice_association, invoice_items_association, return_items_association)
      totals = TAX_FIELDS.index_with { 0.to_d }

      returns.each do |return_record|
        invoice = return_record.public_send(invoice_association)

        original_items = invoice.public_send(invoice_items_association)
          .group_by(&:product_id)

        return_record.public_send(return_items_association).each do |return_item|
          source_items = original_items[return_item.product_id]
          next if source_items.blank?

          original_quantity = source_items.sum { |item| item.quantity.to_d }
          next if original_quantity.zero?

          TAX_FIELDS.each do |field|
            original_amount = source_items.sum do |item|
              item.public_send(field).to_d
            end

            totals[field] += original_amount *
              return_item.quantity.to_d / original_quantity
          end
        end
      end

      totals
    end
  end
end
