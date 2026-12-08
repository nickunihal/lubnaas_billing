
class CustomersController < ApplicationController
  before_action :set_customer, only: %i[show edit update destroy]

  def index
    @customers = Customer.order(created_at: :desc)

    @customers = @customers.search(params[:q]) if params[:q].present?

    if Customer::CUSTOMER_TYPES.include?(params[:customer_type])
      @customers = @customers.where(customer_type: params[:customer_type])
    end

    if params[:status] == "active"
      @customers = @customers.active
    elsif params[:status] == "inactive"
      @customers = @customers.where(status: false)
    end
  end

  def show
  end

  def new
    @customer = Customer.new(customer_type: "retail", status: true)
  end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      redirect_to @customer, notice: "Customer created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @customer.update(customer_params)
      redirect_to @customer, notice: "Customer updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @customer.destroy
      redirect_to customers_path, notice: "Customer deleted successfully."
    else
      redirect_to @customer,
                  alert: @customer.errors.full_messages.to_sentence
    end
  end

  private

  def set_customer
    @customer = Customer.find(params[:id])
  end

  def customer_params
    params.require(:customer).permit(
      :name,
      :customer_type,
      :gstin,
      :phone,
      :email,
      :address,
      :city,
      :state,
      :state_code,
      :pincode,
      :status
    )
  end
end
