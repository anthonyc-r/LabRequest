class EquipmentRequest < ApplicationRecord
  belongs_to :organization
  belongs_to :user
  belongs_to :reviewer, class_name: "User", optional: true
  has_many :request_items, inverse_of: :equipment_request, dependent: :destroy
  accepts_nested_attributes_for :request_items, reject_if: ->(attributes) { attributes["quantity"].blank? || attributes["quantity"] == "0" }
  enum :status, { pending: "pending", approved: "approved", denied: "denied", cancelled: "cancelled" }, validate: true
  validates :title, :room, :starts_at, :ends_at, presence: true
  validates :title, :room, :class_name, length: { maximum: 150 }
  validate :valid_lesson
  validate :has_equipment
  validate :requester_is_member
  scope :upcoming, -> { where("ends_at > ?", Time.current) }

  def available?
    request_items.all?(&:available?)
  end

  def preparation_minutes
    request_items.map(&:preparation_minutes).max.to_i
  end

  def decide!(decision, actor, note = nil)
    organization.with_lock do
      # Acquire the SQLite write lock before reading reservations. This also
      # serializes stock edits and approvals for the same school on PostgreSQL.
      organization.touch
      reload
      raise ArgumentError, "Only a technician can review requests." unless organization.memberships.exists?(user: actor, role: "technician")
      raise ArgumentError, "This request has already been reviewed." unless pending?
      raise ArgumentError, "Only upcoming lessons can be approved." if decision == "approved" && starts_at <= Time.current
      raise ArgumentError, "Some equipment is unavailable. Resolve the conflict before approving." if decision == "approved" && !available?
      raise ArgumentError, "Invalid decision." unless %w[approved denied].include?(decision)
      update!(status: decision, reviewer: actor, reviewed_at: Time.current, decision_note: note)
    end
  end

  def cancel!(actor)
    organization.with_lock do
      organization.touch
      reload
      raise ArgumentError, "Only the requesting teacher can cancel this request." unless user_id == actor.id
      raise ArgumentError, "This request can no longer be cancelled." unless pending? || approved?
      update!(status: "cancelled")
    end
  end

  private

  def valid_lesson
    errors.add(:ends_at, "must be after the start time") if starts_at && ends_at && ends_at <= starts_at
    errors.add(:starts_at, "must be in the future") if new_record? && starts_at && starts_at <= Time.current
  end

  def has_equipment
    errors.add(:base, "Select at least one item of equipment.") if request_items.empty?
    ids = request_items.map(&:equipment_id)
    errors.add(:base, "Each equipment type may only be selected once.") if ids.uniq.length != ids.length
  end

  def requester_is_member
    errors.add(:user, "must belong to this school") unless organization && organization.memberships.exists?(user_id: user_id)
  end
end
