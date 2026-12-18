module Reports
  class ExpenseReport
    def initialize(start_date:, end_date:, category_id: nil)
      @date_range = start_date..end_date
      @category_id = category_id
    end

    def call
      {
        summary: summary,
        category_wise: category_wise,
        expenses: expenses
      }
    end

    private

    def base_scope
      scope = Expense.includes(:expense_category)
                     .where(expense_date: @date_range)

      scope = scope.where(expense_category_id: @category_id) if @category_id.present?

      scope
    end

    def summary
      {
        expense_count: base_scope.count,
        total_expenses: base_scope.sum(:amount).to_d
      }
    end

    def category_wise
      base_scope
        .joins(:expense_category)
        .group("expense_categories.id", "expense_categories.name")
        .order("expense_categories.name")
        .sum(:amount)
        .map do |(category_id, category_name), amount|
          {
            category_id: category_id,
            category_name: category_name,
            total_amount: amount.to_d
          }
        end
    end

    def expenses
      base_scope.order(expense_date: :desc, id: :desc)
    end
  end
end