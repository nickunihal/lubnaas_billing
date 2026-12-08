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