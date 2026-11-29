class InvitationsController < ApplicationController
  skip_before_action :require_authentication, :require_organization, only: [ :show ]
  skip_before_action :require_organization, only: [ :accept ]
  before_action :require_technician, only: [ :index, :create, :destroy ]

  before_action :require_real_account, only: [ :create, :destroy, :show, :accept ]

  def index
    load_team
    @invitation = current_organization.invitations.new(role: "teacher")
  end

  def create
    @invitation = current_organization.invitations.new(params.require(:invitation).permit(:email))
    @invitation.role = params.dig(:invitation, :role)
    if @invitation.save
      @invite_url = join_url(@invitation.plain_token)
      load_team
      render :index, status: :created
    else
      load_team
      render :index, status: :unprocessable_entity
    end
  end

  def destroy
    current_organization.invitations.find(params[:id]).destroy!
    redirect_to invitations_path, notice: "Invitation revoked."
  end

  def show
    @invitation = Invitation.find_by_token(params[:token])
    return render(:unavailable, status: :gone) unless @invitation&.active?
    session[:invitation_token] = params[:token]
  end

  def accept
    @invitation = Invitation.find_by_token(params[:token])
    return render(:unavailable, status: :gone) unless @invitation
    @invitation.accept!(current_user)
    session[:organization_id] = @invitation.organization_id
    session.delete(:invitation_token)
    redirect_to root_path, notice: "Welcome to #{@invitation.organization.name}."
  rescue ArgumentError => error
    redirect_to join_path(params[:token]), alert: error.message
  end

  private

  def load_team
    @memberships = current_organization.memberships.includes(:user).order(:role, :created_at)
    @invitations = current_organization.invitations.where(accepted_at: nil).where("expires_at > ?", Time.current).order(created_at: :desc)
  end
end
