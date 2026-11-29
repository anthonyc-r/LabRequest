class AllowUnrestrictedInvitations < ActiveRecord::Migration[8.1]
  def change
    change_column_null :invitations, :email, true
  end
end
