
module Payments
  class RecordVendorPayment
    def initialize(attributes)
      @payment = Payment.new(attributes)
      @payment.payment_type = "vendor_payment"
    end

    def call
      Payment.transaction do
        validate_vendor!
        lock_and_validate_invoices!

        @payment.save!
      end

      @payment
    end

    private

    def validate_vendor!
      raise ArgumentError, "Select a vendor." if @payment.vendor_id.blank?

      unless Vendor.exists?(id: @payment.vendor_id, status: true)
        raise ArgumentError, "Selected vendor is not active."
      end
    end

    def lock_and_validate_invoices!
      allocations = @payment.payment_allocations.reject(&:marked_for_destruction?)

      raise ArgumentError, "Add at least one invoice allocation." if allocations.empty?

      invoice_ids = allocations.map(&:purchase_invoice_id)

      if invoice_ids.any?(&:blank?)
        raise ArgumentError, "Select an invoice for every allocation."
      end

      if invoice_ids.uniq.size != invoice_ids.size
        raise ArgumentError, "Each invoice can appear only once in a payment."
      end

      invoices = PurchaseInvoice
        .where(id: invoice_ids)
        .order(:id)
        .lock
        .index_by(&:id)

      allocations.each do |allocation|
        invoice = invoices[allocation.purchase_invoice_id]

        raise ArgumentError, "Purchase invoice not found." unless invoice
        raise ArgumentError, "Invoice belongs to another vendor." unless invoice.vendor_id == @payment.vendor_id
        raise ArgumentError, "Only finalized invoices can receive payments." unless invoice.finalized?

        already_paid = invoice.payment_allocations.sum(:amount).to_d
        outstanding = invoice.grand_total.to_d - already_paid
        allocation_amount = allocation.amount.to_d

        if allocation_amount > outstanding
          raise ArgumentError,
                "Allocation for invoice #{invoice.invoice_number} exceeds its outstanding balance of #{outstanding}."
        end
      end
    end
  end
end
