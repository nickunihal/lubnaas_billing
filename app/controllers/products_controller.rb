
class ProductsController < ApplicationController
  before_action :set_product, only: %i[show edit update destroy]

  def index
    @products = Product.order(created_at: :desc)

    if params[:q].present?
      @products = @products.search(params[:q])
    end

    if params[:status] == "active"
      @products = @products.active
    elsif params[:status] == "inactive"
      @products = @products.where(status: false)
    end
    @product_counts = Product.group(:status).count
  end

  def show
  end

  def new
    @product = Product.new(gst_rate: 5.0, status: true)
  end

  def create
    @product = Product.new(product_params)

    if @product.save
      redirect_to @product, notice: "Product created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @product.update(product_params)
      redirect_to @product, notice: "Product updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @product.destroy
      redirect_to products_path, notice: "Product deleted successfully."
    else
      redirect_to @product,
                  alert: @product.errors.full_messages.to_sentence
    end
  end

  private

  def set_product
    @product = Product.find(params[:id])
  end

  def product_params
    params.require(:product).permit(
      :design_number,
      :name,
      :category,
      :description,
      :hsn_code,
      :gst_rate,
      :default_wholesale_price,
      :default_retail_price,
      :status,
      :image
    )
  end
end
