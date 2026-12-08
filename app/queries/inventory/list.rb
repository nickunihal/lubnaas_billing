module Inventory
  class List
    def initialize(params = {})
      @params = params
    end

    def call
      products = Product
        .left_joins(:stock_balance)
        .includes(:stock_balance)
        .order(:design_number)

      products = search(products)
      products = filter_by_stock_status(products)

      products
    end

    private

    def search(scope)
      query = @params[:query].to_s.strip
      return scope if query.blank?

      scope.where(
        "products.design_number ILIKE :query OR products.name ILIKE :query",
        query: "%#{Product.sanitize_sql_like(query)}%"
      )
    end

    def filter_by_stock_status(scope)
      case @params[:stock_status]
      when "in_stock"
        scope.where("COALESCE(stock_balances.quantity, 0) > 0")
      when "out_of_stock"
        scope.where("COALESCE(stock_balances.quantity, 0) = 0")
      when "low_stock"
        scope.where(
          "COALESCE(stock_balances.quantity, 0) > 0 AND stock_balances.quantity <= 5"
        )
      else
        scope
      end
    end
  end
end