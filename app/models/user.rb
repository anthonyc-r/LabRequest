class User < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :organizations, through: :memberships
  has_many :equipment_requests, dependent: :restrict_with_error
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :name, :email, :microsoft_uid, presence: true
  validates :microsoft_uid, uniqueness: true
end
