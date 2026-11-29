require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  setup do
    build_school
    @new_user = User.create!(name: "New Teacher", email: "new@school.example", microsoft_uid: SecureRandom.uuid)
  end

  test "single use bearer invitation admits a signed in colleague with selected role" do
    invitation = @school.invitations.create!(role: "technician")
    assert_equal invitation, Invitation.find_by_token(invitation.plain_token)
    assert_not_equal invitation.plain_token, invitation.token_digest
    invitation.accept!(@new_user)
    assert @school.memberships.find_by!(user: @new_user).technician?
    assert_raises(ArgumentError) { invitation.accept!(@teacher) }
  end

  test "email restrictions normalize addresses and reject other Microsoft identities" do
    invitation = @school.invitations.create!(email: " NEW@School.Example ", role: "teacher")
    assert_raises(ArgumentError) { invitation.accept!(@teacher) }
    assert invitation.reload.active?
    invitation.accept!(@new_user)
    assert @school.memberships.find_by!(user: @new_user).teacher?
  end

  test "expired revoked and invalid links cannot admit a member" do
    invitation = @school.invitations.create!(role: "teacher", expires_at: 1.minute.ago)
    assert_raises(ArgumentError) { invitation.accept!(@new_user) }
    token = invitation.plain_token
    invitation.destroy!
    assert_nil Invitation.find_by_token(token)
    assert_nil Invitation.find_by_token("guess")
    assert_nil @school.memberships.find_by(user: @new_user)
  end

  test "invitations never escalate existing membership" do
    invitation = @school.invitations.create!(role: "technician")
    invitation.accept!(@teacher)
    assert @school.memberships.find_by!(user: @teacher).teacher?
  end
end
