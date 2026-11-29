require "test_helper"

class DemoWorkspaceTest < ActiveSupport::TestCase
  setup { build_school }

  test "expired demo cleanup preserves real and active demo data" do
    real_request = lesson
    real_invitation = @school.invitations.create!(role: "teacher")
    expired = DemoWorkspace.create!
    active = DemoWorkspace.create!
    demo_user_ids = expired.users.pluck(:id)
    expired.update!(demo_expires_at: 1.minute.ago)
    DemoWorkspace.purge_expired!
    assert_not Organization.exists?(expired.id)
    assert_empty User.where(id: demo_user_ids)
    assert_empty EquipmentRequest.where(organization_id: expired.id)
    assert Organization.exists?(active.id)
    assert EquipmentRequest.exists?(real_request.id)
    assert Invitation.exists?(real_invitation.id)
    assert User.exists?(@teacher.id)
    assert Equipment.exists?(@stock.id)
    assert_equal 2, @school.memberships.count
  end

  test "membership validations prevent crossing demo boundaries in either direction" do
    demo = DemoWorkspace.create!
    other_demo = DemoWorkspace.create!
    user = demo.users.first
    assert_not @school.memberships.new(user: user, role: "technician").valid?
    assert_not demo.memberships.new(user: @teacher, role: "technician").valid?
    assert_not other_demo.memberships.new(user: user, role: "technician").valid?
    assert_not demo.invitations.new(role: "teacher").valid?
    invitation = @school.invitations.create!(role: "technician")
    assert_raises(ArgumentError) { invitation.accept!(user) }
  end
end
