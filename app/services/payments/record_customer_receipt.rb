module Payments
  class RecordCustomerReceipt
    class Error < StandardError; end

    def initialize(attributes)
      @attributes = attributes.to_h.deep_stringify_keys
    end

    def call
      payment = Payment.new(@attributes)
      payment.payment_type = "customer_receipt"

      validate_customer!(payment)
      validate_allocations!(payment)

      SalesInvoice.transaction do
        invoice_ids = payment.payment_allocations
                             .reject(&:marked_for_destruction?)
                             .map(&:sales_invoice_id)
                             .uniq
                             .sort

        invoices = SalesInvoice
          .where(id: invoice_ids)
          .order(:id)
          .lock
          .index_by(&:id)

        validate_invoice_allocations!(payment, invoices)

        payment.save!

        update_invoice_payment_statuses!(invoices)
      end

      payment
    end

    private

    def validate_customer!(payment)
      customer = payment.customer

      raise Error, "Please select a customer" unless customer
      raise Error, "Selected customer is inactive" unless customer.status?
    end

    def validate_allocations!(payment)
      allocations = payment.payment_allocations.reject(&:marked_for_destruction?)

      raise Error, "Please allocate the receipt to at least one invoice" if allocations.empty?

      invoice_ids = allocations.map(&:sales_invoice_id)

      if invoice_ids.any?(&:blank?)
        raise Error, "Please select a sales invoice for every allocation"
      end

      if invoice_ids.uniq.length != invoice_ids.length
        raise Error, "An invoice can only be selected once per receipt"
      end
    end

    def validate_invoice_allocations!(payment, invoices)
      payment.payment_allocations.reject(&:marked_for_destruction?).each do |allocation|
        invoice = invoices[allocation.sales_invoice_id]

        raise Error, "Selected sales invoice was not found" unless invoice

        unless invoice.customer_id == payment.customer_id
          raise Error, "Sales invoice does not belong to the selected customer"
        end

        unless invoice.finalized?
          raise Error, "Only finalized sales invoices can receive payments"
        end

        already_paid = invoice.payment_allocations.sum(:amount).to_d
        outstanding = invoice.grand_total.to_d - already_paid
        allocation_amount = allocation.amount.to_d

        if allocation_amount > outstanding
          raise Error,
                "Receipt allocation exceeds outstanding amount for invoice #{invoice.invoice_number}. Outstanding: #{outstanding}"
        end
      end
    end

    def update_invoice_payment_statuses!(invoices)
      invoices.each_value do |invoice|
        paid_amount = invoice.payment_allocations.sum(:amount).to_d

        invoice.update!(
          payment_status: paid_amount >= invoice.grand_total.to_d ? "paid" : "pending"
        )
      end
    end
  end
end