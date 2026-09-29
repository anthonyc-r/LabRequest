class Organization < ApplicationRecord
  has_many :memberships, dependent: :restrict_with_error
  has_many :users, through: :memberships
  has_many :invitations, dependent: :destroy
  has_many :equipment, dependent: :restrict_with_error
  has_many :equipment_requests, dependent: :restrict_with_error
  validates :name, presence: true, length: { maximum: 100 }
  validates :time_zone, inclusion: { in: ActiveSupport::TimeZone.all.map(&:name) }
end
