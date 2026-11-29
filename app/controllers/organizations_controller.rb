class OrganizationsController < ApplicationController
  skip_before_action :require_organization
  before_action :require_real_account
  def new
    @organization = Organization.new(time_zone: "London")
  end

  def create
    @organization = Organization.new(params.require(:organization).permit(:name, :time_zone))
    Organization.transaction do
      @organization.save!
      @organization.memberships.create!(user: current_user, role: "technician")
    end
    session[:organization_id] = @organization.id
    redirect_to root_path, notice: "Your school is ready. Invite your colleagues to get started."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def switch
    organization = current_user.organizations.find(params[:id])
    session[:organization_id] = organization.id
    redirect_to root_path
  end
end
