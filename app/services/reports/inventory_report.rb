
module Reports
  class InventoryReport
    LOW_STOCK_THRESHOLD = 5

    def call
      {
        summary: summary,
        items: items,
        low_stock_items: low_stock_items
      }
    end

    private

    def stock_balances
      @stock_balances ||= StockBalance
        .includes(:product)
        .to_a
        .sort_by { |balance| balance.product.design_number }
    end

    def items
      stock_balances.map do |balance|
        {
          product_id: balance.product_id,
          design_number: balance.product.design_number,
          product_name: balance.product.name,
          category: balance.product.category,
          quantity: balance.quantity.to_d,
          average_cost: balance.average_cost.to_d,
          stock_value: balance.stock_value.to_d
        }
      end
    end

    def low_stock_items
      items.select do |item|
        item[:quantity] <= LOW_STOCK_THRESHOLD
      end
    end

    def summary
      {
        product_count: stock_balances.size,
        total_quantity: stock_balances.sum { |balance| balance.quantity.to_d },
        total_stock_value: stock_balances.sum { |balance| balance.stock_value.to_d },
        low_stock_count: low_stock_items.size
      }
    end
  end
end
