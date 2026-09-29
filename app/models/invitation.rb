class Invitation < ApplicationRecord
  belongs_to :organization
  enum :role, { teacher: "teacher", technician: "technician" }, validate: true
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :token_digest, :expires_at, presence: true
  attr_reader :plain_token
  before_validation :generate_token, on: :create
  validate { errors.add(:base, "Invitations are unavailable in the demo.") if organization&.demo? }

  def self.find_by_token(token)
    find_by(token_digest: Digest::SHA256.hexdigest(token.to_s))
  end

  def active?
    accepted_at.nil? && expires_at > Time.current
  end

  def accept!(user)
    raise ArgumentError, "Demo accounts cannot accept invitations." if user.demo? || organization.demo?
    with_lock do
      raise ArgumentError, "This invitation has expired or has already been used." unless active?
      raise ArgumentError, "Sign in with the email address specified on this invitation." if email.present? && email != user.email
      # An invitation never changes an existing member's role.
      organization.memberships.find_or_create_by!(user: user) { |member| member.role = role }
      update!(accepted_at: Time.current)
    end
  end

  private

  def generate_token
    @plain_token = SecureRandom.urlsafe_base64(32)
    self.token_digest = Digest::SHA256.hexdigest(@plain_token)
    self.expires_at ||= 7.days.from_now
  end
end
