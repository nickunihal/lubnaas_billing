
class PaymentsController < ApplicationController
  before_action :set_payment, only: %i[show]

  def index
    @payments = Payment
      .includes(:vendor, :customer, :payment_allocations)
      .order(payment_date: :desc, id: :desc)
  end

  def show
  end

  def new
    @payment = Payment.new(
      payment_type: params[:type] == "customer_receipt" ? "customer_receipt" : "vendor_payment",
      payment_date: Date.current,
      payment_mode: "upi"
    )

    build_allocation_rows
    load_form_data
  end

  def create
    @payment = Payment.new(payment_params)

    if @payment.payment_type == "customer_receipt"
      @payment = Payments::RecordCustomerReceipt.new(payment_params).call

      redirect_to @payment, notice: "Customer receipt recorded successfully."
    else
      @payment = Payments::RecordVendorPayment.new(payment_params).call

      redirect_to @payment, notice: "Vendor payment recorded successfully."
    end
  rescue ActiveRecord::RecordInvalid => e
    @payment ||= e.record
    @payment.errors.add(:base, e.message) unless @payment.errors.any?
    build_allocation_rows
    load_form_data
    render :new, status: :unprocessable_entity
  rescue ArgumentError, Payments::RecordCustomerReceipt::Error => e
    @payment ||= Payment.new(payment_params)
    @payment.errors.add(:base, e.message)
    build_allocation_rows
    load_form_data
    render :new, status: :unprocessable_entity
  end

  private

  def set_payment
    @payment = Payment.find(params[:id])
  end

  def payment_params
    params.require(:payment).permit(
      :payment_type,
      :vendor_id,
      :customer_id,
      :payment_date,
      :amount,
      :payment_mode,
      :reference_number,
      :notes,
      payment_allocations_attributes: [
        :id,
        :purchase_invoice_id,
        :sales_invoice_id,
        :amount,
        :_destroy
      ]
    )
  end

  def build_allocation_rows
    remaining = 3 - @payment.payment_allocations.size
    remaining.times { @payment.payment_allocations.build }
  end

  def load_form_data
    @vendors = Vendor.active.order(:name)
    @customers = Customer.active.order(:name)

    @purchase_invoices = PurchaseInvoice
      .where(status: "finalized")
      .order(invoice_date: :desc)

    @sales_invoices = SalesInvoice
      .where(status: %w[draft finalized])
      .order(invoice_date: :desc)
  end
end
