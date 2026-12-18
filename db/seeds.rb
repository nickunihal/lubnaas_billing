# Optional starter data. Safe to run repeatedly.
unless Product.exists?(design_number: "DEMO-001")
  Product.create!(
    design_number: "DEMO-001",
    name: "Sample Dress",
    category: "Dresses",
    hsn_code: "621142",
    gst_rate: 5.0
  )
end

Customer.find_or_create_by!(name: "Walk-in Customer") do |customer|
  customer.customer_type = "retail"
  customer.status = true
end

default_expense_categories = [
  "Rent",
  "Salary",
  "Electricity",
  "Transport",
  "Packaging",
  "Marketing",
  "Maintenance",
  "Miscellaneous"
]

default_expense_categories.each do |name|
  ExpenseCategory.find_or_create_by!(name: name)
end