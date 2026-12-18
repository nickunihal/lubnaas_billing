module Expenses
  class GenerateNumber
    def call
      year = Date.current.year

      ExpenseNumberSequence.transaction do
        ExpenseNumberSequence.insert_all(
          [{
            year: year,
            last_number: 0,
            created_at: Time.current,
            updated_at: Time.current
          }],
          unique_by: :index_expense_number_sequences_on_year
        )

        sequence = ExpenseNumberSequence.lock.find_by!(year: year)

        sequence.increment!(:last_number)

        format(
          "EXP-%<year>d-%<number>04d",
          year: year,
          number: sequence.last_number
        )
      end
    end
  end
end