require "test_helper"

class WorkflowsTest < ActionDispatch::IntegrationTest
  setup { build_school }

  test "protected pages require authentication and no demo route exists in test" do
    [ root_path, equipment_index_path, timetable_path, invitations_path, new_equipment_request_path ].each do |path|
      get path
      assert_redirected_to sign_in_path
    end
    post "/demo/technician"
    assert_response :not_found
  end

  test "teacher can request equipment and cancel their request but cannot manage inventory or invite" do
    sign_in_as(@teacher)
    get root_path
    assert_response :success
    get new_equipment_request_path
    assert_response :success
    assert_select "input[type=number]", 1
    post equipment_requests_path, params: { equipment_request: { title: "Testing cells", room: "Lab 2", starts_at: @start.iso8601, ends_at: (@start + 1.hour).iso8601, status: "approved", user_id: @technician.id, request_items_attributes: { "0" => { equipment_id: @stock.id, quantity: "3" } } } }
    assert_response :redirect
    request = EquipmentRequest.last
    assert request.pending?
    assert_equal @teacher.id, request.user_id
    follow_redirect!
    assert_response :success
    assert_select "h1", "Testing cells"
    patch review_equipment_request_path(request), params: { decision: "approved" }
    assert_response :forbidden
    post equipment_index_path, params: { equipment: { name: "Forbidden", quantity: 4 } }
    assert_response :forbidden
    post invitations_path, params: { invitation: { role: "technician" } }
    assert_response :forbidden
    patch cancel_equipment_request_path(request)
    assert request.reload.cancelled?
  end

  test "technician sees all screens and can review a request" do
    request = lesson
    sign_in_as(@technician)
    [ root_path, equipment_requests_path, equipment_request_path(request), equipment_index_path, edit_equipment_path(@stock), new_equipment_path, new_equipment_request_path, timetable_path, invitations_path ].each do |path|
      get path
      assert_response :success, path
    end
    patch review_equipment_request_path(request), params: { decision: "approved", decision_note: "Ready." }
    assert_redirected_to equipment_request_path(request)
    assert request.reload.approved?
  end

  test "teachers cannot read other teachers requests and school selection is membership scoped" do
    other = lesson(user: @technician)
    foreign_school = Organization.create!(name: "Private Academy")
    equipment = foreign_school.equipment.create!(name: "Secret equipment", quantity: 5)
    sign_in_as(@teacher)
    get equipment_request_path(other)
    assert_response :not_found
    post switch_organization_path(foreign_school)
    assert_response :not_found
    get equipment_index_path
    assert_no_match "Secret equipment", response.body
    get edit_equipment_path(equipment)
    assert_response :forbidden
  end

  test "cross school inventory and requests cannot be viewed or mutated by technicians" do
    foreign_school = Organization.create!(name: "Private Academy")
    foreign_stock = foreign_school.equipment.create!(name: "Secret equipment", quantity: 5)
    foreign_school.memberships.create!(user: @teacher, role: "teacher")
    foreign_request = foreign_school.equipment_requests.create!(user: @teacher, title: "Secret lesson", room: "Private", starts_at: @start, ends_at: @start + 1.hour, request_items_attributes: [ { equipment_id: foreign_stock.id, quantity: 1 } ])
    invitation = foreign_school.invitations.create!(role: "teacher")
    sign_in_as(@technician)
    get equipment_request_path(foreign_request)
    assert_response :not_found
    patch review_equipment_request_path(foreign_request), params: { decision: "approved" }
    assert_response :not_found
    patch equipment_path(foreign_stock), params: { equipment: { quantity: 100 } }
    assert_response :not_found
    delete invitation_path(invitation)
    assert_response :not_found
    assert_equal 5, foreign_stock.reload.quantity
    assert foreign_request.reload.pending?
    assert Invitation.exists?(invitation.id)
  end

  test "new user cannot enter a school without an invitation and can create their own" do
    outsider = User.create!(name: "New Technician", email: "new@example.org", microsoft_uid: SecureRandom.uuid)
    sign_in_as(outsider)
    get root_path
    assert_redirected_to new_organization_path
    get new_organization_path
    assert_response :success
    post organizations_path, params: { organization: { name: "New Academy", time_zone: "London" } }
    assert_redirected_to root_path
    assert outsider.memberships.last.technician?
    assert_equal "New Academy", outsider.organizations.last.name
    assert_nil @school.memberships.find_by(user: outsider)
  end

  test "technician creates copyable invite URL and recipient joins after Microsoft sign in" do
    sign_in_as(@technician)
    assert_difference("Invitation.count", 1) do
      post invitations_path, params: { invitation: { role: "teacher", email: "" } }
    end
    assert_response :created
    assert_select "#invite-link"
    url = Nokogiri::HTML(response.body).at_css("#invite-link")["value"]
    token = url.split("/").last
    delete sign_out_path
    get join_path(token)
    assert_response :success
    newcomer = User.create!(name: "New Teacher", email: "new@example.org", microsoft_uid: SecureRandom.uuid)
    sign_in_as(newcomer)
    assert_redirected_to join_path(token)
    follow_redirect!
    assert_select "button", "Join school workspace"
    post join_path(token)
    assert_redirected_to root_path
    assert @school.memberships.find_by!(user: newcomer).teacher?
    get join_path(token)
    assert_response :gone
  end

  test "invalid request rerenders form with errors and preserves quantities" do
    sign_in_as(@teacher)
    post equipment_requests_path, params: { equipment_request: { title: "", room: "", starts_at: @start, ends_at: @start, request_items_attributes: { "0" => { equipment_id: @stock.id, quantity: "2" } } } }
    assert_response :unprocessable_entity
    assert_select ".form-errors"
    assert_select 'input[type=number][value="2"]'
  end

  test "foreign equipment in submitted request is rejected without leaking names" do
    foreign_school = Organization.create!(name: "Private Academy")
    foreign_stock = foreign_school.equipment.create!(name: "Top secret microscopes", quantity: 3)
    sign_in_as(@teacher)
    assert_no_difference("EquipmentRequest.count") do
      post equipment_requests_path, params: { equipment_request: { title: "Bad request", room: "Lab", starts_at: @start, ends_at: @start + 1.hour, request_items_attributes: { "0" => { equipment_id: foreign_stock.id, quantity: "1" } } } }
    end
    assert_response :unprocessable_entity
    assert_no_match "Top secret microscopes", response.body
  end

  test "week selection validates date and includes lessons that cross midnight" do
    monday = @start.to_date.next_week
    request = lesson(starts_at: monday.in_time_zone - 1.hour, ends_at: monday.in_time_zone + 1.hour)
    sign_in_as(@technician)
    get timetable_path(week: monday.iso8601)
    assert_response :success
    assert_match request.title, response.body
    get timetable_path(week: "bad-date")
    assert_redirected_to timetable_path
  end
end

class AdditionalWorkflowTest < ActionDispatch::IntegrationTest
  setup { build_school }

  test "preparation crossing a week boundary appears in the preceding week" do
    monday = @start.to_date.next_week
    @stock.update!(preparation_minutes: 120)
    lesson(starts_at: monday.in_time_zone + 1.hour)
    sign_in_as(@technician)
    get timetable_path(week: (monday - 7).iso8601)
    assert_response :success
    assert_match "Preparation for", response.body
    assert_match "Plant cells", response.body
  end

  test "signing out of wrong account keeps the invitation available" do
    invite = @school.invitations.create!(role: "teacher", email: "invited@example.org")
    sign_in_as(@teacher)
    get join_path(invite.plain_token)
    assert_response :success
    delete sign_out_path
    assert_redirected_to join_path(invite.plain_token)
    follow_redirect!
    assert_select "a", "Sign in to accept your invitation"
  end

  test "Microsoft callback without state cannot establish a session" do
    OmniAuth.config.test_mode = false
    get "/auth/microsoft/callback", params: { code: "invalid" }
    assert_redirected_to "/auth/failure?message=csrf_detected&strategy=microsoft"
    get root_path
    assert_redirected_to sign_in_path
  end
end
