module ReturnSettlements
  class Record
    class Error < StandardError; end

    def initialize(return_record, attributes)
      @return_record = return_record
      @attributes = attributes
    end

    def call
      @return_record.with_lock do
        validate_return!

        settlement = @return_record.return_settlements.build(
          @attributes.merge(settlement_type: settlement_type)
        )

        unless settlement.valid?
          raise Error, settlement.errors.full_messages.to_sentence
        end

        already_recorded = @return_record.return_settlements.sum(:amount).to_d
        new_amount = settlement.amount.to_d

        if already_recorded + new_amount > @return_record.total_amount.to_d
          raise Error, "Settlement amount exceeds the remaining return amount"
        end

        settlement.save!
      end

      @return_record.return_settlements.order(:id).last
    end

    private

    def settlement_type
      @return_record.is_a?(SalesReturn) ? "customer_refund" : "vendor_credit"
    end

    def validate_return!
      unless @return_record.finalized?
        raise Error, "Only finalized returns can be settled"
      end

      if @return_record.total_amount.to_d <= 0
        raise Error, "Return amount must be greater than zero"
      end
    end
  end
end