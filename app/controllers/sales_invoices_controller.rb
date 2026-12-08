
class SalesInvoicesController < ApplicationController
  before_action :set_sales_invoice, only: %i[show edit update finalize]

  def index
    @sales_invoices = SalesInvoice
      .includes(:customer)
      .recent
  end

  def show
    @sales_invoice.sales_invoice_items.includes(:product)
  end

  def new
    @sales_invoice = SalesInvoice.new(
      invoice_date: Date.current,
      invoice_type: "retail",
      pricing_basis: "inclusive",
      status: "draft",
      payment_status: "pending"
    )

    build_blank_items
    load_form_data
  end

  def create
    @sales_invoice = SalesInvoice.new(sales_invoice_params)
    @sales_invoice.status = "draft"
    @sales_invoice.payment_status = "pending"
    @sales_invoice.pricing_basis = "inclusive"

    assign_product_gst_rates

    SalesInvoice.transaction do
      @sales_invoice.save!

      SalesInvoices::RecalculateTotals
        .new(@sales_invoice)
        .call

      @sales_invoice.save!
    end

    redirect_to @sales_invoice,
                notice: "Sales invoice created successfully."

  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    @sales_invoice.errors.add(:base, e.message)
    build_blank_items
    load_form_data
    render :new, status: :unprocessable_entity
  end

  def edit
    unless @sales_invoice.draft?
      redirect_to @sales_invoice,
                  alert: "Only draft invoices can be edited."
      return
    end

    build_blank_items
    load_form_data
  end

  def update
    unless @sales_invoice.draft?
      redirect_to @sales_invoice,
                  alert: "Only draft invoices can be edited."
      return
    end

    @sales_invoice.assign_attributes(sales_invoice_params)
    assign_product_gst_rates

    SalesInvoice.transaction do
      @sales_invoice.save!

      SalesInvoices::RecalculateTotals
        .new(@sales_invoice)
        .call

      @sales_invoice.save!
    end

    redirect_to @sales_invoice,
                notice: "Sales invoice updated successfully."

  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    @sales_invoice.errors.add(:base, e.message)
    build_blank_items
    load_form_data
    render :edit, status: :unprocessable_entity
  end

  def finalize
    SalesInvoices::Finalize.new(@sales_invoice).call

    redirect_to @sales_invoice,
                notice: "Sales invoice finalized and stock updated."

  rescue StandardError => e
    redirect_to @sales_invoice,
                alert: "Could not finalize invoice: #{e.message}"
  end

  private

  def set_sales_invoice
    @sales_invoice = SalesInvoice.find(params[:id])
  end

  def sales_invoice_params
    params.require(:sales_invoice).permit(
      :customer_id,
      :invoice_number,
      :invoice_type,
      :invoice_date,
      :place_of_supply_state_code,
      :notes,
      sales_invoice_items_attributes: [
        :id,
        :product_id,
        :quantity,
        :unit_price,
        :discount_amount,
        :_destroy
      ]
    )
  end

  def build_blank_items
    existing_rows = @sales_invoice.sales_invoice_items.size
    remaining_rows = 5 - existing_rows

    remaining_rows.times do
      @sales_invoice.sales_invoice_items.build
    end
  end

  def assign_product_gst_rates
    @sales_invoice.sales_invoice_items.each do |item|
      next if item.marked_for_destruction?
      next if item.product_id.blank?

      product = Product.find_by(id: item.product_id)
      item.gst_rate = product.gst_rate if product
    end
  end

  def load_form_data
    @customers = Customer.active.order(:name)
    @products = Product.active.order(:design_number)
  end
end
