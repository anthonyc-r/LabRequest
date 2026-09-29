class DemoSessionsController < ApplicationController
  skip_before_action :require_authentication, :require_organization
  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new
  rate_limit to: 8, within: 10.minutes, store: RATE_LIMIT_STORE, only: :create, unless: -> { current_user&.demo? },
    with: -> { render plain: "Too many demo starts. Please try again in 10 minutes.", status: :too_many_requests }

  def create
    return head(:not_found) unless %w[teacher technician].include?(params[:role])
    return redirect_to(root_path, alert: "Sign out before starting a demo.") if current_user && !current_user.demo?
    school = current_user&.demo? ? current_organization : DemoWorkspace.create!
    user = school.memberships.find_by!(role: params[:role]).user
    reset_session
    session[:demo_organization_id] = school.id
    session[:organization_id] = school.id
    session[:user_id] = user.id
    redirect_to root_path
  rescue DemoWorkspace::Full => error
    redirect_to sign_in_path, alert: error.message
  end
end
