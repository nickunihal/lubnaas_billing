module Reports
  class ExpensesController < ApplicationController
    def index
      @start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
      @end_date = parse_date(params[:end_date]) || Date.current
      @category_id = params[:category_id]

      if @start_date > @end_date
        @start_date, @end_date = @end_date, @start_date
      end

      @categories = ExpenseCategory.order(:name)

      @report = Reports::ExpenseReport.new(
        start_date: @start_date,
        end_date: @end_date,
        category_id: @category_id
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