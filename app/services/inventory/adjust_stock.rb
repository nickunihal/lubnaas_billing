module Inventory
  class AdjustStock
    class Error < StandardError; end

    def initialize(attributes)
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      product = Product.find(@attributes[:product_id])
      direction = @attributes[:direction].to_s
      quantity = @attributes[:quantity].to_d
      notes = @attributes[:notes].to_s.strip

      validate_inputs!(direction, quantity, notes)

      StockBalance.transaction do
        balance = StockBalance.find_or_create_by!(product_id: product.id)

        balance.with_lock do
          if direction == "in"
            increase_stock!(balance, product, quantity, notes)
          else
            decrease_stock!(balance, product, quantity, notes)
          end
        end
      end

      product.stock_balance.reload
    end

    private

    def validate_inputs!(direction, quantity, notes)
      raise Error, "Direction must be in or out" unless %w[in out].include?(direction)
      raise Error, "Quantity must be greater than zero" unless quantity.positive?
      raise Error, "Please provide an adjustment reason" if notes.blank?

      return unless direction == "in"

      unit_cost = @attributes[:unit_cost].to_d
      raise Error, "Unit cost must be zero or greater" if unit_cost.negative?

      if unit_cost.zero? && @attributes[:unit_cost].blank?
        raise Error, "Please provide unit cost for stock increase"
      end
    end

    def increase_stock!(balance, product, quantity, notes)
      unit_cost = @attributes[:unit_cost].to_d
      incoming_value = (quantity * unit_cost).round(2)

      old_quantity = balance.quantity.to_d
      old_value = balance.stock_value.to_d

      new_quantity = old_quantity + quantity
      new_value = old_value + incoming_value

      balance.update!(
        quantity: new_quantity,
        stock_value: new_value,
        average_cost: new_quantity.positive? ? (new_value / new_quantity).round(4) : 0
      )

      create_movement!(product, "in", quantity, unit_cost, notes)
    end

    def decrease_stock!(balance, product, quantity, notes)
      available_quantity = balance.quantity.to_d

      if quantity > available_quantity
        raise Error,
              "Insufficient stock. Available: #{available_quantity}, Requested: #{quantity}"
      end

      unit_cost = balance.average_cost.to_d
      value_reduction = (quantity * unit_cost).round(2)

      new_quantity = available_quantity - quantity
      new_value = balance.stock_value.to_d - value_reduction
      new_value = 0 if new_quantity.zero? || new_value.abs < 0.01

      balance.update!(
        quantity: new_quantity,
        stock_value: new_value,
        average_cost: new_quantity.zero? ? 0 : unit_cost
      )

      create_movement!(product, "out", quantity, unit_cost, notes)
    end

    def create_movement!(product, direction, quantity, unit_cost, notes)
      StockMovement.create!(
        product_id: product.id,
        movement_type: "adjustment",
        direction: direction,
        quantity: quantity,
        unit_cost: unit_cost,
        reference_type: "StockAdjustment",
        reference_id: nil,
        occurred_at: Time.current,
        notes: notes
      )
    end
  end
end