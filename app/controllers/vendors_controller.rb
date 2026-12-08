
class VendorsController < ApplicationController
  before_action :set_vendor, only: %i[show edit update destroy]

  def index
    @vendors = Vendor.order(created_at: :desc)

    @vendors = @vendors.search(params[:q]) if params[:q].present?

    if params[:status] == "active"
      @vendors = @vendors.active
    elsif params[:status] == "inactive"
      @vendors = @vendors.where(status: false)
    end
  end

  def show
  end

  def new
    @vendor = Vendor.new(status: true)
  end

  def create
    @vendor = Vendor.new(vendor_params)

    if @vendor.save
      redirect_to @vendor, notice: "Vendor created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @vendor.update(vendor_params)
      redirect_to @vendor, notice: "Vendor updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @vendor.destroy
      redirect_to vendors_path, notice: "Vendor deleted successfully."
    else
      redirect_to @vendor,
                  alert: @vendor.errors.full_messages.to_sentence
    end
  end

  private

  def set_vendor
    @vendor = Vendor.find(params[:id])
  end

  def vendor_params
    params.require(:vendor).permit(
      :name,
      :gstin,
      :pan_number,
      :phone,
      :email,
      :address,
      :state,
      :state_code,
      :pincode,
      :status
    )
  end
end
