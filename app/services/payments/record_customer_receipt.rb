
module Payments
  class RecordCustomerReceipt
    class Error < StandardError; end

    def initialize(attributes)
      @attributes = attributes.to_h.deep_stringify_keys
      @payment = Payment.new(@attributes)
      @payment.payment_type = "customer_receipt"
    end

    def call
      Payment.transaction do
        validate_customer!
        validate_allocations!
        lock_and_validate_invoices!

        unless @payment.allocated_amount == @payment.amount.to_d
          raise Error, "The full receipt amount must be allocated to invoices."
        end

        @payment.save!
        update_invoice_payment_statuses!
      end

      @payment
    end

    private

    def validate_customer!
      raise Error, "Please select a customer." if @payment.customer_id.blank?

      unless Customer.exists?(id: @payment.customer_id, status: true)
        raise Error, "Selected customer is inactive."
      end
    end

    def validate_allocations!
      allocations = @payment.payment_allocations.reject(&:marked_for_destruction?)

      raise Error, "Please allocate the receipt to at least one invoice." if allocations.empty?

      invoice_ids = allocations.map(&:sales_invoice_id)

      if invoice_ids.any?(&:blank?)
        raise Error, "Please select a sales invoice for every allocation."
      end

      if invoice_ids.uniq.size != invoice_ids.size
        raise Error, "An invoice can only be selected once per receipt."
      end
    end

    def lock_and_validate_invoices!
      allocations = @payment.payment_allocations.reject(&:marked_for_destruction?)
      invoice_ids = allocations.map(&:sales_invoice_id).uniq.sort

      invoices = SalesInvoice
        .where(id: invoice_ids)
        .order(:id)
        .lock
        .index_by(&:id)

      allocations.each do |allocation|
        invoice = invoices[allocation.sales_invoice_id]

        raise Error, "Selected sales invoice was not found." unless invoice

        unless invoice.customer_id == @payment.customer_id
          raise Error, "Sales invoice does not belong to the selected customer."
        end

        if invoice.cancelled?
          raise Error, "Cancelled invoices cannot receive payments."
        end

        already_paid = invoice.payment_allocations.sum(:amount).to_d
        outstanding = invoice.grand_total.to_d - already_paid
        allocation_amount = allocation.amount.to_d

        if allocation_amount > outstanding
          raise Error,
                "Receipt allocation exceeds outstanding amount for invoice #{invoice.invoice_number}. Outstanding: #{outstanding}."
        end
      end
    end

    def update_invoice_payment_statuses!
      @payment.payment_allocations.each do |allocation|
        invoice = SalesInvoice.find(allocation.sales_invoice_id)
        paid_amount = invoice.payment_allocations.sum(:amount).to_d

        invoice.update!(
          payment_status: paid_amount >= invoice.grand_total.to_d ? "paid" : "pending"
        )
      end
    end
  end
end
