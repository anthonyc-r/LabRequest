class Membership < ApplicationRecord
  belongs_to :organization
  belongs_to :user
  enum :role, { teacher: "teacher", technician: "technician" }, validate: true
  validate :demo_boundary

  def demo_boundary
    return unless organization && user
    if organization.demo? || user.demo?
      errors.add(:base, "Demo accounts can only belong to their own demo school.") unless organization.demo? && user.demo_organization_id == organization.id
    end
  end

  validates :user_id, uniqueness: { scope: :organization_id }
end
