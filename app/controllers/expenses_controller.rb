class ExpensesController < ApplicationController
  before_action :set_expense, only: %i[show edit update destroy]

  def index
    @expenses = Expense.includes(:expense_category)
                       .order(expense_date: :desc, created_at: :desc)
  end

  def show
  end

  def new
    @expense = Expense.new(
      expense_date: Date.current,
      gst_type: "none",
      gst_rate: 0,
      payment_mode: "cash"
    )
    load_categories
  end

  def create
    @expense = Expense.new(expense_params)

    if @expense.save
      redirect_to @expense, notice: "Expense recorded successfully."
    else
      load_categories
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    load_categories
  end

  def update
    if @expense.update(expense_params)
      redirect_to @expense, notice: "Expense updated successfully."
    else
      load_categories
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @expense.destroy
      redirect_to expenses_path, notice: "Expense deleted successfully."
    else
      redirect_to expense_path(@expense),
                  alert: @expense.errors.full_messages.to_sentence
    end
  end

  private

  def set_expense
    @expense = Expense.find(params[:id])
  end

  def load_categories
    @expense_categories = ExpenseCategory.where(active: true).order(:name)
  end

  def expense_params
    params.require(:expense).permit(
      :expense_category_id,
      :expense_date,
      :description,
      :vendor_name,
      :amount,
      :gst_rate,
      :gst_type,
      :input_tax_credit_eligible,
      :payment_mode,
      :reference_number,
      :notes
    )
  end
end