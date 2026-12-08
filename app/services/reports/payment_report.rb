
module Reports
  class PaymentReport
    def initialize(start_date:, end_date:)
      @date_range = start_date..end_date
    end

    def call
      {
        summary: summary,
        vendor_payments: vendor_payments,
        customer_receipts: customer_receipts,
        customer_refunds: customer_refunds,
        vendor_credits: vendor_credits
      }
    end

    private

    def vendor_payments
      Payment
        .where(payment_type: "vendor_payment", payment_date: @date_range)
        .includes(:vendor)
        .order(payment_date: :desc, id: :desc)
    end

    def customer_receipts
      Payment
        .where(payment_type: "customer_receipt", payment_date: @date_range)
        .includes(:customer)
        .order(payment_date: :desc, id: :desc)
    end

    def customer_refunds
      ReturnSettlement
        .where(settlement_type: "customer_refund", settlement_date: @date_range)
        .includes(sales_return: :customer)
        .order(settlement_date: :desc, id: :desc)
    end

    def vendor_credits
      ReturnSettlement
        .where(settlement_type: "vendor_credit", settlement_date: @date_range)
        .includes(purchase_return: :vendor)
        .order(settlement_date: :desc, id: :desc)
    end

    def summary
      {
        vendor_payment_count: vendor_payments.count,
        vendor_payments: vendor_payments.sum(:amount).to_d,

        customer_receipt_count: customer_receipts.count,
        customer_receipts: customer_receipts.sum(:amount).to_d,

        customer_refund_count: customer_refunds.count,
        customer_refunds: customer_refunds.sum(:amount).to_d,

        vendor_credit_count: vendor_credits.count,
        vendor_credits: vendor_credits.sum(:amount).to_d
      }
    end
  end
end
