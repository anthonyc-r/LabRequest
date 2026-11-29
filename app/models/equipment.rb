class Equipment < ApplicationRecord
  belongs_to :organization
  has_many :request_items, dependent: :restrict_with_error
  scope :active, -> { where(archived: false) }
  validates :name, :category, presence: true
  validates :quantity, :preparation_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :name, length: { maximum: 120 }
  validate :preserve_reservations, on: :update

  private

  def preserve_reservations
    return unless quantity && (quantity_changed? || archived_changed?)
    future = request_items.joins(:equipment_request).where(equipment_requests: { status: "approved" }).where("equipment_requests.ends_at > ?", Time.current)
    if archived? && future.exists?
      errors.add(:base, "Equipment with upcoming approved requests cannot be archived.")
    end
    last_end = future.maximum("equipment_requests.ends_at")
    if last_end && Availability.new(self, Time.current, last_end).peak_reserved > quantity
      errors.add(:quantity, "cannot be lower than the quantity already reserved for upcoming lessons")
    end
  end
end
