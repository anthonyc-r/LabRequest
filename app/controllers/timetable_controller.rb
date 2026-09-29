class TimetableController < ApplicationController
  def index
    @week = (Date.iso8601(params[:week].presence || Date.current.iso8601)).beginning_of_week
    @days = (0..6).map { |offset| @week + offset }
    @requests = visible_requests.joins(:request_items).includes(:user, request_items: :equipment)
      .where(status: %w[pending approved])
      .where("request_items.reserved_from < ? AND equipment_requests.ends_at > ?", (@week + 7).in_time_zone, @week.in_time_zone).distinct.order(:starts_at)
  rescue Date::Error
    redirect_to timetable_path, alert: "Choose a valid week."
  end
end
