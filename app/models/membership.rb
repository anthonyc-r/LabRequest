class Membership < ApplicationRecord
  belongs_to :organization
  belongs_to :user
  enum :role, { teacher: "teacher", technician: "technician" }, validate: true
  validates :user_id, uniqueness: { scope: :organization_id }
end
