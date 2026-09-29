# Uses peak simultaneous demand, so sequential lessons do not falsely conflict.
# Reservations are half-open intervals: [preparation start, lesson end).
class Availability
  def initialize(equipment, starts_at, ends_at, excluding: nil)
    @equipment, @starts_at, @ends_at, @excluding = equipment, starts_at, ends_at, excluding
  end

  def remaining
    [ @equipment.quantity - peak_reserved, 0 ].max
  end

  def peak_reserved
    lines = @equipment.request_items.joins(:equipment_request)
      .where(equipment_requests: { status: "approved" })
      .where("request_items.reserved_from < ? AND equipment_requests.ends_at > ?", @ends_at, @starts_at)
    lines = lines.where.not(equipment_request_id: @excluding) if @excluding
    events = lines.includes(:equipment_request).flat_map do |line|
      [ [ [ line.reserved_from, @starts_at ].max, line.quantity ],
       [ [ line.equipment_request.ends_at, @ends_at ].min, -line.quantity ] ]
    end
    current = peak = 0
    events.sort_by { |time, delta| [ time, delta ] }.each do |_time, delta|
      current += delta
      peak = [ peak, current ].max
    end
    peak
  end
end
