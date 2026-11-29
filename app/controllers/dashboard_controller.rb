class DashboardController < ApplicationController
  def index
    @requests = visible_requests.includes(:user, request_items: :equipment)
    @pending_count = @requests.pending.count
    @approved_count = @requests.approved.where(starts_at: Time.current.beginning_of_week...Time.current.beginning_of_week + 1.week).count
    @today = @requests.where(starts_at: Time.current.all_day).where(status: %w[pending approved]).order(:starts_at)
    @upcoming = @requests.upcoming.where(status: %w[pending approved]).order(:starts_at).limit(5)
    @pending = @requests.pending.upcoming.order(:starts_at).limit(4)
    @equipment_count = current_organization.equipment.active.count
    @week_count = @requests.where(starts_at: Time.current.beginning_of_week...Time.current.beginning_of_week + 1.week).where(status: %w[pending approved]).count
  end
end
