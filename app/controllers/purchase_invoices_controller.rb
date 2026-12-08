
class PurchaseInvoicesController < ApplicationController
  before_action :set_purchase_invoice, only: %i[
    show edit update finalize
  ]

  def index
    @purchase_invoices = PurchaseInvoice
      .includes(:vendor)
      .order(invoice_date: :desc, id: :desc)
  end

  def show
  end

  def new
    @purchase_invoice = PurchaseInvoice.new(
      invoice_date: Date.current,
      pricing_basis: "inclusive",
      status: "draft"
    )

    build_blank_items
  end

  def create
    @purchase_invoice = PurchaseInvoice.new(purchase_invoice_params)
    @purchase_invoice.status = "draft"
    @purchase_invoice.pricing_basis = "inclusive"

    assign_product_gst_rates

    PurchaseInvoice.transaction do
      @purchase_invoice.save!

      PurchaseInvoices::RecalculateTotals
        .new(@purchase_invoice)
        .call

      @purchase_invoice.save!
    end

    redirect_to @purchase_invoice,
                notice: "Purchase invoice created successfully."

  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    @purchase_invoice.errors.add(:base, e.message)
    build_blank_items
    render :new, status: :unprocessable_entity
  end

  def edit
    unless @purchase_invoice.draft?
      redirect_to @purchase_invoice,
                  alert: "Only draft invoices can be edited."
      return
    end

    build_blank_items
  end

  def update
    unless @purchase_invoice.draft?
      redirect_to @purchase_invoice,
                  alert: "Only draft invoices can be edited."
      return
    end

    @purchase_invoice.assign_attributes(purchase_invoice_params)
    assign_product_gst_rates

    if @purchase_invoice.save
      recalculate_and_save

      redirect_to @purchase_invoice,
                  notice: "Purchase invoice updated successfully."
    else
      build_blank_items
      render :edit, status: :unprocessable_entity
    end
  rescue ArgumentError => e
    @purchase_invoice.errors.add(:base, e.message)
    build_blank_items
    render :edit, status: :unprocessable_entity
  end

  def finalize
    PurchaseInvoices::Finalize.new(@purchase_invoice).call

    redirect_to @purchase_invoice,
                notice: "Purchase invoice finalized and stock updated."
  rescue StandardError => e
    redirect_to @purchase_invoice,
                alert: "Could not finalize invoice: #{e.message}"
  end

  private

  def set_purchase_invoice
    @purchase_invoice = PurchaseInvoice.find(params[:id])
  end

  def purchase_invoice_params
    params.require(:purchase_invoice).permit(
      :vendor_id,
      :invoice_number,
      :supplier_invoice_number,
      :invoice_date,
      :place_of_supply_state_code,
      :notes,
      purchase_invoice_items_attributes: [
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
    existing_rows = @purchase_invoice.purchase_invoice_items.size
    remaining_rows = 5 - existing_rows

    remaining_rows.times do
      @purchase_invoice.purchase_invoice_items.build
    end
  end

  def assign_product_gst_rates
    @purchase_invoice.purchase_invoice_items.each do |item|
      next if item.marked_for_destruction?
      next if item.product_id.blank?

      item.gst_rate = item.product.gst_rate
    end
  end

  def recalculate_and_save
    PurchaseInvoices::RecalculateTotals
      .new(@purchase_invoice)
      .call

    @purchase_invoice.save!
  end
end
