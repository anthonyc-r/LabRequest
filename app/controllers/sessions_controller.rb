class SessionsController < ApplicationController
  skip_before_action :require_authentication, :require_organization
  def new
    redirect_to root_path if current_user
  end

  def create
    auth = request.env["omniauth.auth"]
    return redirect_to(sign_in_path, alert: "Microsoft sign-in could not be verified.") unless auth && auth.provider == "microsoft" && auth.uid.present?
    user = User.find_or_initialize_by(microsoft_uid: auth.uid)
    user.update!(name: auth.info.name, email: auth.info.email)
    sign_in(user)
  rescue ActiveRecord::RecordInvalid
    redirect_to sign_in_path, alert: "Your Microsoft account must provide a name and email address."
  end

  def failure
    redirect_to sign_in_path, alert: "Microsoft sign-in was not completed. Please try again."
  end

  def destroy
    invitation = session[:invitation_token]
    reset_session
    redirect_to(invitation.present? ? join_path(invitation) : sign_in_path, notice: "You have been signed out.")
  end

  def demo
    return head(:not_found) unless Rails.env.development? && %w[teacher technician].include?(params[:role])
    user = User.find_by(microsoft_uid: "demo-#{params[:role]}")
    return redirect_to(sign_in_path, alert: "Run bin/rails db:seed to set up the demo.") unless user
    sign_in(user)
  end

  private

  def sign_in(user)
    invitation = session[:invitation_token]
    reset_session
    session[:user_id] = user.id
    redirect_to invitation.present? ? join_path(invitation) : root_path
  end
end
