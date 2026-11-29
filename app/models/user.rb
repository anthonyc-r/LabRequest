class User < ApplicationRecord
  belongs_to :demo_organization, class_name: "Organization", optional: true

  def demo?
    demo_organization_id.present?
  end

  has_many :memberships, dependent: :destroy
  has_many :organizations, through: :memberships
  has_many :equipment_requests, dependent: :restrict_with_error
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :name, :email, :microsoft_uid, presence: true
  validates :microsoft_uid, uniqueness: true
end
