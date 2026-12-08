class InventoryController < ApplicationController
  def index
    @products = Inventory::List.new(
      query: params[:query],
      stock_status: params[:stock_status]
    ).call

    @total_designs = Product.count
    @total_stock_quantity = StockBalance.sum(:quantity)
    @total_stock_value = StockBalance.sum(:stock_value)

    @low_stock_count = StockBalance
      .where("quantity > 0 AND quantity <= 5")
      .count

    @out_of_stock_count = Product
      .left_joins(:stock_balance)
      .where("COALESCE(stock_balances.quantity, 0) = 0")
      .count
  end

  def movements
    @product = Product.find(params[:id])

    @movements = @product.stock_movements.recent.limit(100)
  end

  def new_adjustment
    @products = Product.active.order(:design_number)
    @product = Product.find_by(id: params[:product_id])
  end

  def create_adjustment
    Inventory::AdjustStock.new(adjustment_params).call

    redirect_to inventory_index_path,
                notice: "Stock adjusted successfully."
  rescue Inventory::AdjustStock::Error, ActiveRecord::RecordInvalid,
         ActiveRecord::RecordNotFound => e
    @products = Product.active.order(:design_number)
    @product = Product.find_by(id: adjustment_params[:product_id])
    flash.now[:alert] = e.message
    render :new_adjustment, status: :unprocessable_entity
  end

  private

  def adjustment_params
    params.require(:adjustment).permit(
      :product_id,
      :direction,
      :quantity,
      :unit_cost,
      :notes
    )
  end
end