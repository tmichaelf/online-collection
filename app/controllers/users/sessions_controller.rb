# Devise's sign in, with a rate limit on top of Lockable's lockout after repeated wrong passwords.
class Users::SessionsController < Devise::SessionsController
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_user_session_path, alert: "Try again later." }
end
