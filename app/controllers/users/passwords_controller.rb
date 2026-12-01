# Devise's password reset, rate limited so it can't be used to flood someone's inbox.
class Users::PasswordsController < Devise::PasswordsController
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_user_password_path, alert: "Try again later." }
end
