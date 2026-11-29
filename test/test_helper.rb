ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  def build_school
    @school = Organization.create!(name: "Test Academy", time_zone: "London")
    @teacher = User.create!(name: "Sarah Teacher", email: "teacher@school.example", microsoft_uid: SecureRandom.uuid)
    @technician = User.create!(name: "Alex Technician", email: "tech@school.example", microsoft_uid: SecureRandom.uuid)
    @school.memberships.create!(user: @teacher, role: "teacher")
    @school.memberships.create!(user: @technician, role: "technician")
    @stock = @school.equipment.create!(name: "Microscopes", category: "Biology", quantity: 10, preparation_minutes: 15)
    @start = 2.days.from_now.change(hour: 10, min: 0, sec: 0)
  end

  def lesson(starts_at: @start, ends_at: nil, quantity: 5, equipment: @stock, user: @teacher)
    @school.equipment_requests.create!(title: "Plant cells", room: "Lab 1", user: user, starts_at: starts_at, ends_at: ends_at || starts_at + 1.hour, request_items_attributes: [ { equipment_id: equipment.id, quantity: quantity } ])
  end
end

class ActionDispatch::IntegrationTest
  def sign_in_as(user)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:microsoft] = OmniAuth::AuthHash.new(provider: "microsoft", uid: user.microsoft_uid, info: { name: user.name, email: user.email })
    get "/auth/microsoft/callback"
    assert_response :redirect
  end

  teardown do
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth[:microsoft] = nil
  end
end
