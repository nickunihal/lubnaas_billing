class PurchaseReturnsController < ApplicationController
  before_action :set_purchase_return, only: %i[show finalize]

  def index
    @purchase_returns = PurchaseReturn
      .includes(:vendor, :purchase_invoice)
      .order(return_date: :desc, id: :desc)

    @purchase_invoices = PurchaseInvoice
      .finalized
      .includes(:vendor)
      .order(invoice_date: :desc)
  end

  def new
    @purchase_invoice = PurchaseInvoice
      .finalized
      .includes(purchase_invoice_items: :product)
      .find(params[:purchase_invoice_id])

    @purchase_return = PurchaseReturn.new(
      purchase_invoice: @purchase_invoice,
      vendor: @purchase_invoice.vendor,
      return_date: Date.current
    )

    @purchase_invoice.purchase_invoice_items.each do |invoice_item|
      @purchase_return.purchase_return_items.build(
        product: invoice_item.product
      )
    end
  end

  def create
    @purchase_invoice = PurchaseInvoice
      .finalized
      .includes(purchase_invoice_items: :product)
      .find(purchase_return_params[:purchase_invoice_id])

    @purchase_return = PurchaseReturn.new(
      purchase_return_params.except(:purchase_invoice_id).merge(
        purchase_invoice: @purchase_invoice,
        vendor: @purchase_invoice.vendor,
        status: "draft"
      )
    )

    if @purchase_return.save
      redirect_to @purchase_return, notice: "Purchase return saved as draft."
    else
      render_new
    end
  end

  def show
  end

  def finalize
    PurchaseReturns::Finalize.new(@purchase_return).call

    redirect_to @purchase_return, notice: "Purchase return finalized successfully."
  rescue StandardError => e
    redirect_to @purchase_return, alert: "Could not finalize return: #{e.message}"
  end

  private

  def set_purchase_return
    @purchase_return = PurchaseReturn.find(params[:id])
  end

  def purchase_return_params
    params.require(:purchase_return).permit(
      :purchase_invoice_id,
      :return_number,
      :return_date,
      :notes,
      purchase_return_items_attributes: %i[
        id product_id quantity _destroy
      ]
    )
  end

  def render_new
    @purchase_invoice ||= @purchase_return.purchase_invoice
    @purchase_invoice ||= PurchaseInvoice
      .finalized
      .includes(purchase_invoice_items: :product)
      .find(@purchase_return.purchase_invoice_id)

    render :new, status: :unprocessable_entity
  end
end