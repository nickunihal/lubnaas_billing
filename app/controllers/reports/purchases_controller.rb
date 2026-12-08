
module Reports
  class PurchasesController < ApplicationController
    def index
      @start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
      @end_date = parse_date(params[:end_date]) || Date.current

      if @start_date > @end_date
        @start_date, @end_date = @end_date, @start_date
      end

      @report = Reports::PurchaseReport.new(
        start_date: @start_date,
        end_date: @end_date
      ).call
    end

    private

    def parse_date(value)
      Date.parse(value) if value.present?
    rescue ArgumentError, TypeError
      nil
    end
  end
end
