module Expenses
  class CalculateGst
    def initialize(amount:, gst_rate:, gst_type:)
      @amount = amount.to_d
      @gst_rate = gst_rate.to_d
      @gst_type = gst_type.to_s
    end

    def call
      taxable_amount = if @gst_type == "none"
                         @amount
                       else
                         (@amount / (1 + @gst_rate / 100)).round(2)
                       end

      tax_amount = @amount - taxable_amount

      cgst_amount, sgst_amount, igst_amount = calculate_tax_split(tax_amount)

      {
        amount: @amount.round(2),
        taxable_amount: taxable_amount,
        total_tax: tax_amount,
        cgst_amount: cgst_amount,
        sgst_amount: sgst_amount,
        igst_amount: igst_amount
      }
    end

    private

    def calculate_tax_split(tax_amount)
      case @gst_type
      when "none"
        [0.to_d, 0.to_d, 0.to_d]
      when "intra_state"
        cgst = (tax_amount / 2).round(2)
        sgst = tax_amount - cgst

        [cgst, sgst, 0.to_d]
      when "inter_state"
        [0.to_d, 0.to_d, tax_amount]
      else
        raise ArgumentError, "Invalid GST type: #{@gst_type}"
      end
    end
  end
end