
class PaymentsController < ApplicationController
  before_action :set_payment, only: %i[show]

  def index
    @payments = Payment
      .vendor_payments
      .includes(:vendor, :payment_allocations)
      .order(payment_date: :desc, id: :desc)
  end

  def show
  end

  def new
    @payment = Payment.new(
      payment_type: "vendor_payment",
      payment_date: Date.current,
      payment_mode: "upi"
    )

    build_allocation_rows
  end

  def create
    @payment = Payment.new(payment_params)
    @payment.payment_type = "vendor_payment"

    @payment = Payments::RecordVendorPayment
      .new(payment_params)
      .call

    redirect_to @payment,
                notice: "Vendor payment recorded successfully."
  rescue ActiveRecord::RecordInvalid => e
    @payment ||= e.record
    @payment.errors.add(:base, e.message) unless @payment.errors.any?
    build_allocation_rows
    render :new, status: :unprocessable_entity
  rescue ArgumentError => e
    @payment ||= Payment.new(payment_params)
    @payment.errors.add(:base, e.message)
    build_allocation_rows
    render :new, status: :unprocessable_entity
  end

  private

  def set_payment
    @payment = Payment.find(params[:id])
  end

  def payment_params
    params.require(:payment).permit(
      :vendor_id,
      :payment_date,
      :amount,
      :payment_mode,
      :reference_number,
      :notes,
      payment_allocations_attributes: [
        :id,
        :purchase_invoice_id,
        :amount,
        :_destroy
      ]
    ).merge(payment_type: "vendor_payment")
  end

  def build_allocation_rows
    remaining = 3 - @payment.payment_allocations.size
    remaining.times { @payment.payment_allocations.build }
  end
end
