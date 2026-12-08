class SalesReturn < ApplicationRecord
  STATUSES = %w[draft finalized cancelled].freeze

  belongs_to :sales_invoice
  belongs_to :customer

  has_many :sales_return_items,
           inverse_of: :sales_return,
           dependent: :destroy

  has_many :return_settlements, dependent: :restrict_with_error

  enum :status, {
    draft: "draft",
    finalized: "finalized",
    cancelled: "cancelled"
  }

  accepts_nested_attributes_for :sales_return_items,
                                allow_destroy: true,
                                reject_if: ->(attributes) {
                                  attributes["product_id"].blank? &&
                                    attributes["quantity"].blank?
                                }

  validates :return_number, presence: true, uniqueness: true
  validates :return_date, presence: true
  validates :status, inclusion: { in: STATUSES }

  validate :must_have_items, if: :finalized?

  scope :finalized, -> { where(status: "finalized") }

  def draft?
    status == "draft"
  end

  def finalized?
    status == "finalized"
  end

  def cancelled?
    status == "cancelled"
  end

  private

  def must_have_items
    if sales_return_items.reject(&:marked_for_destruction?).empty?
      errors.add(:sales_return_items, "must include at least one item")
    end
  end
end