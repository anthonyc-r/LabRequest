class ApplicationController < ActionController::Base
  before_action :require_authentication
  before_action :require_organization
  around_action :use_school_time_zone
  helper_method :current_user, :current_organization, :current_membership, :technician?

  private

  def current_user
    return @current_user if defined?(@current_user)
    @current_user = User.find_by(id: session[:user_id])
    if @current_user&.demo? && (session[:demo_organization_id] != @current_user.demo_organization_id || !@current_user.demo_organization&.demo_active?)
      reset_session
      @current_user = nil
      flash[:notice] = "Your demo has expired. Start a new demo to keep exploring."
    end
    @current_user
  end

  def current_membership
    return unless current_user
    scope = current_user.memberships.includes(:organization)
    scope = if current_user.demo?
      scope.where(organization_id: current_user.demo_organization_id)
    else
      scope.joins(:organization).where(organizations: { demo_expires_at: nil })
    end
    @current_membership ||= scope.find_by(organization_id: session[:organization_id]) || scope.first
  end

  def current_organization
    current_membership&.organization
  end

  def technician?
    current_membership&.technician?
  end

  def require_authentication
    redirect_to sign_in_path unless current_user
  end

  def require_organization
    redirect_to new_organization_path unless current_organization
  end

  def require_real_account
    head :forbidden if current_user&.demo?
  end

  def require_technician
    head :forbidden unless technician?
  end

  def use_school_time_zone(&block)
    Time.use_zone(current_organization&.time_zone || "London", &block)
  end

  def visible_requests
    scope = current_organization.equipment_requests
    technician? ? scope : scope.where(user: current_user)
  end
end
