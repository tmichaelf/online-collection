# Sign in with Steam. The buttons on the sign in and sign up pages POST to /users/auth/steam, which
# sends the visitor to Steam; Steam sends them back here with their Steam ID.
#
# - Signed out: signs in to the account tied to that Steam ID, making one on the first visit.
# - Signed in (the Connect Steam button on the account page): ties the Steam ID to this account.
class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  rate_limit to: 10, within: 3.minutes, only: :steam, with: -> { redirect_to new_user_session_path, alert: "Try again later." }

  def steam
    user_signed_in? ? connect_steam : sign_in_with_steam
  end

  protected
    def after_omniauth_failure_path_for(_scope)
      user_signed_in? ? edit_user_registration_path : new_user_session_path
    end

  private
    def auth
      request.env["omniauth.auth"]
    end

    def sign_in_with_steam
      user = User.from_steam(auth)

      if !user.persisted?
        redirect_to new_user_registration_path, alert: "We couldn't make an account from your Steam sign-in. Sign up with an email address instead."
      elsif user.access_locked?
        redirect_to new_user_session_path, alert: I18n.t("devise.failure.locked")
      elsif user.previously_new_record?
        sign_in user, event: :authentication
        redirect_to edit_user_registration_path, notice: "Welcome! Your account is #{user.username}. You can change your username and add an email address and password here."
      else
        sign_in_and_redirect user, event: :authentication
        set_flash_message(:notice, :success, kind: "Steam")
      end
    end

    def connect_steam
      if User.where.not(id: current_user.id).exists?(steam_uid: auth.uid.to_s)
        redirect_to edit_user_registration_path, alert: "That Steam account is already tied to another account here."
      else
        current_user.update!(steam_uid: auth.uid.to_s)
        redirect_to edit_user_registration_path, notice: "Steam is connected. You can now sign in with Steam."
      end
    end
end
