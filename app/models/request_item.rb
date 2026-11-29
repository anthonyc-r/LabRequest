class RequestItem < ApplicationRecord
  belongs_to :equipment_request, inverse_of: :request_items
  belongs_to :equipment
  before_validation :snapshot_preparation
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :preparation_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :reserved_from, presence: true
  validate :same_school

  def availability
    Availability.new(equipment, reserved_from, equipment_request.ends_at, excluding: equipment_request.id)
  end

  def available?
    !equipment.archived? && availability.remaining >= quantity
  end

  private

  def snapshot_preparation
    self.preparation_minutes = equipment.preparation_minutes if new_record? && equipment
    self.reserved_from = equipment_request.starts_at - preparation_minutes.to_i.minutes if equipment_request.starts_at
  end

  def same_school
    if equipment && equipment.organization_id != equipment_request.organization_id
      errors.add(:equipment, "must belong to your school")
    end
    errors.add(:equipment, "is archived") if new_record? && equipment&.archived?
  end
end
