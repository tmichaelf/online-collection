# Devise's sign up and account settings (change email, username or password, or delete the account).
class Users::RegistrationsController < Devise::RegistrationsController
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_user_registration_path, alert: "Try again later." }

  protected
    # A new collector lands on their own, empty collection.
    def after_sign_up_path_for(user)
      collector_path(user)
    end

    def after_update_path_for(user)
      edit_user_registration_path
    end

    # Changes need the current password, except on an account made through Steam that has no
    # password yet: signing in with Steam is its proof, and it can set a first password here.
    def update_resource(resource, params)
      if resource.password?
        super
      else
        params = params.except(:current_password)
        params = params.except(:password, :password_confirmation) if params[:password].blank?
        resource.update(params)
      end
    end
end
