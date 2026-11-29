require "test_helper"

class EquipmentRequestTest < ActiveSupport::TestCase
  setup { build_school }

  test "preparation overlaps block approval even when lesson times do not overlap" do
    first = lesson(quantity: 8)
    first.decide!("approved", @technician)
    second = lesson(starts_at: @start + 1.hour, quantity: 8)
    assert_equal @start + 45.minutes, second.request_items.first.reserved_from
    assert_not second.available?
    assert_raises(ArgumentError) { second.decide!("approved", @technician) }
    assert second.reload.pending?
  end

  test "reservations that touch at the boundary do not conflict" do
    lesson(quantity: 10).decide!("approved", @technician)
    following = lesson(starts_at: @start + 75.minutes, quantity: 10)
    assert following.available?
    following.decide!("approved", @technician)
    assert following.approved?
  end

  test "availability uses peak simultaneous stock not the sum of sequential lessons" do
    @stock.update!(preparation_minutes: 0)
    lesson(quantity: 6).decide!("approved", @technician)
    lesson(starts_at: @start + 1.hour, quantity: 6).decide!("approved", @technician)
    request = lesson(starts_at: @start, ends_at: @start + 2.hours, quantity: 4)
    assert_equal 4, request.request_items.first.availability.remaining
    request.decide!("approved", @technician)
    assert request.approved?
  end

  test "concurrent demand sums across overlapping reservations and ignores pending requests" do
    lesson(quantity: 6).decide!("approved", @technician)
    lesson(quantity: 3).decide!("approved", @technician)
    request = lesson(quantity: 2)
    lesson(quantity: 100)
    assert_equal 1, request.request_items.first.availability.remaining
    assert_not request.available?
  end

  test "cancellation frees inventory and is limited to the requester" do
    first = lesson(quantity: 10)
    first.decide!("approved", @technician)
    second = lesson(quantity: 10)
    assert_not second.available?
    assert_raises(ArgumentError) { first.cancel!(@technician) }
    first.cancel!(@teacher)
    assert first.reload.cancelled?
    assert second.available?
    assert_raises(ArgumentError) { first.decide!("approved", @technician) }
    assert_raises(ArgumentError) { first.cancel!(@teacher) }
  end

  test "teachers cannot approve or deny requests and review is final" do
    request = lesson
    assert_raises(ArgumentError) { request.decide!("approved", @teacher) }
    assert_raises(ArgumentError) { request.decide!("denied", @teacher) }
    request.decide!("denied", @technician, "Please choose another time.")
    assert_equal "Please choose another time.", request.decision_note
    assert_equal @technician, request.reviewer
    assert_raises(ArgumentError) { request.decide!("approved", @technician) }
  end

  test "invalid lesson intervals, no equipment, and duplicate equipment are rejected" do
    assert_raises(ActiveRecord::RecordInvalid) { lesson(ends_at: @start) }
    assert_raises(ActiveRecord::RecordInvalid) { lesson(quantity: -2) }
    assert_raises(ActiveRecord::RecordInvalid) { lesson(starts_at: 1.day.ago) }
    request = @school.equipment_requests.new(user: @teacher, title: "Test", room: "Lab", starts_at: @start, ends_at: @start + 1.hour)
    assert_not request.valid?
    2.times { request.request_items.build(equipment: @stock, quantity: 1) }
    assert_not request.valid?
  end

  test "foreign school equipment and nonmembers cannot create requests" do
    foreign = Organization.create!(name: "Other School")
    equipment = foreign.equipment.create!(name: "Foreign stock", quantity: 100)
    assert_raises(ActiveRecord::RecordInvalid) { lesson(equipment: equipment) }
    outsider = User.create!(name: "Outsider", email: "other@example.org", microsoft_uid: SecureRandom.uuid)
    assert_raises(ActiveRecord::RecordInvalid) { lesson(user: outsider) }
  end

  test "stock cannot be reduced below reserved quantity or archived while reserved" do
    lesson(quantity: 8).decide!("approved", @technician)
    assert_not @stock.update(quantity: 7)
    @stock.reload
    assert_not @stock.update(archived: true)
    @stock.reload
    assert @stock.update(quantity: 8)
  end

  test "preparation changes leave existing requests unchanged and archived stock is unavailable" do
    request = lesson
    @stock.update!(preparation_minutes: 60)
    assert_equal 15, request.reload.request_items.first.preparation_minutes
    @stock.update!(archived: true)
    assert_not request.reload.available?
    assert_raises(ArgumentError) { request.decide!("approved", @technician) }
    assert_raises(ActiveRecord::RecordInvalid) { lesson }
  end

  test "late approvals are rejected" do
    request = lesson
    travel_to @start + 1.minute do
      assert_raises(ArgumentError) { request.decide!("approved", @technician) }
    end
  end
end
