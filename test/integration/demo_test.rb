require "test_helper"

class DemoTest < ActionDispatch::IntegrationTest
  setup do
    build_school
    DemoSessionsController::RATE_LIMIT_STORE.clear
  end
  teardown { DemoSessionsController::RATE_LIMIT_STORE.clear }

  test "public demo creates a private sample school and supports both roles" do
    get sign_in_path
    assert_select "button", "Lab technician"
    assert_select "button", "Teacher"
    assert_difference("Organization.count", 1) { post demo_session_path("technician") }
    assert_redirected_to root_path
    school = Organization.where.not(demo_expires_at: nil).last
    assert school.demo_active?
    assert_equal 12, school.equipment.count
    assert_equal 7, school.equipment_requests.count
    assert_equal 5, school.users.count
    assert school.users.all? { |user| user.demo_organization_id == school.id }
    follow_redirect!
    assert_response :success
    assert_select ".demo-banner", text: /Your private demo/
    [ equipment_index_path, equipment_requests_path, new_equipment_request_path, timetable_path, invitations_path ].each do |path|
      get path
      assert_response :success
    end
    assert_no_difference("Organization.count") { post demo_session_path("teacher") }
    follow_redirect!
    assert_select ".profile", text: /Sarah Mitchell/
    assert_select ".demo-banner button", "Try technician view"
  end

  test "demo sessions cannot access real schools or another visitor's data" do
    real_request = lesson
    post demo_session_path("technician")
    first_school = Organization.where.not(demo_expires_at: nil).last
    assert_no_difference("Membership.count") { post switch_organization_path(@school) }
    assert_response :forbidden
    get equipment_request_path(real_request)
    assert_response :not_found
    patch equipment_path(@stock), params: { equipment: { quantity: 99 } }
    assert_response :not_found
    other_visitor = open_session
    other_visitor.post demo_session_path("technician")
    second_school = Organization.where.not(demo_expires_at: nil).last
    assert_not_equal first_school.id, second_school.id
    get equipment_request_path(second_school.equipment_requests.first)
    assert_response :not_found
    patch equipment_path(second_school.equipment.first), params: { equipment: { quantity: 99 } }
    assert_response :not_found
    assert_equal 10, @stock.reload.quantity
  end

  test "demos cannot invite people, accept real invitations or create permanent schools" do
    invitation = @school.invitations.create!(role: "technician")
    post demo_session_path("technician")
    get invitations_path
    assert_response :success
    assert_select "input[type=submit][value='Create invitation link']", 0
    assert_no_difference("Invitation.count") do
      post invitations_path, params: { invitation: { role: "technician" } }
    end
    assert_response :forbidden
    get join_path(invitation.plain_token)
    assert_response :forbidden
    assert_no_difference("Membership.count") { post join_path(invitation.plain_token) }
    assert_response :forbidden
    assert_no_difference("Organization.count") do
      post organizations_path, params: { organization: { name: "Permanent demo school", time_zone: "London" } }
    end
    assert_response :forbidden
  end

  test "demo users can edit sample inventory and submit cancel and review sample requests" do
    post demo_session_path("teacher")
    school = Organization.where.not(demo_expires_at: nil).last
    stock = school.equipment.find_by!(name: "Bar magnets")
    post equipment_requests_path, params: { equipment_request: { title: "My demo lesson", room: "Demo lab", starts_at: @start, ends_at: @start + 1.hour, request_items_attributes: [ { equipment_id: stock.id, quantity: 2 } ] } }
    assert_response :redirect
    request = school.equipment_requests.last
    assert request.pending?
    post demo_session_path("technician")
    patch equipment_path(stock), params: { equipment: { quantity: 35 } }
    assert_equal 35, stock.reload.quantity
    patch review_equipment_request_path(request), params: { decision: "approved" }
    assert request.reload.approved?
    post demo_session_path("teacher")
    patch cancel_equipment_request_path(request)
    assert request.reload.cancelled?
  end

  test "expired demo sessions lose access and can start again" do
    post demo_session_path("technician")
    school = Organization.where.not(demo_expires_at: nil).last
    school.update!(demo_expires_at: 1.minute.ago)
    get root_path
    assert_redirected_to sign_in_path
    post demo_session_path("teacher")
    assert_redirected_to root_path
    assert_not Organization.exists?(school.id)
    assert Organization.where.not(demo_expires_at: nil).last.demo_active?
  end

  test "existing real sessions cannot accidentally be replaced by demo sign-in" do
    sign_in_as(@teacher)
    assert_no_difference("Organization.count") { post demo_session_path("technician") }
    assert_redirected_to root_path
    get root_path
    assert_select ".demo-banner", 0
  end

  test "starting a demo clears any pending real invitation" do
    invitation = @school.invitations.create!(role: "teacher")
    get join_path(invitation.plain_token)
    post demo_session_path("teacher")
    delete sign_out_path
    assert_redirected_to sign_in_path
    assert invitation.reload.active?
  end

  test "demo entry is rate limited" do
    8.times { post demo_session_path("unknown") }
    post demo_session_path("technician")
    assert_response :too_many_requests
    assert_equal 0, Organization.where.not(demo_expires_at: nil).count
  end
end
