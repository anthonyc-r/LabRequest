require "test_helper"

class MicrosoftSignInTest < ActionDispatch::IntegrationTest
  test "personal Microsoft accounts can register and accept a school invitation" do
    build_school
    invitation = @school.invitations.create!(role: "teacher")
    get join_path(invitation.plain_token)

    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:microsoft] = OmniAuth::AuthHash.new(
      provider: "microsoft", uid: "personal-account-123",
      info: { name: "Personal Account", email: "colleague@outlook.com" }
    )
    assert_difference("User.count", 1) { get "/auth/microsoft/callback" }
    assert_redirected_to join_path(invitation.plain_token)
    user = User.find_by!(microsoft_uid: "personal-account-123")
    assert_equal "colleague@outlook.com", user.email
    assert_empty user.memberships

    post join_path(invitation.plain_token)
    assert_redirected_to root_path
    assert @school.memberships.find_by!(user: user).teacher?
  end

  test "accounts from another organization can create a separate school" do
    build_school
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:microsoft] = OmniAuth::AuthHash.new(
      provider: "microsoft", uid: "other-organization-account",
      info: { name: "New Technician", email: "tech@another-school.example" }
    )
    get "/auth/microsoft/callback"
    user = User.find_by!(microsoft_uid: "other-organization-account")
    get root_path
    assert_redirected_to new_organization_path
    assert_empty user.memberships
    post organizations_path, params: { organization: { name: "Another School", time_zone: "London" } }
    assert_redirected_to root_path
    assert user.memberships.first.technician?
    assert_not_equal @school.id, user.organizations.first.id
  end
end
