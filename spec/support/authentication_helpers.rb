module AuthenticationHelpers
  module System
    def sign_in_as(user, password: "password123")
      visit new_user_session_path
      fill_in "Email address", with: user.email
      fill_in "Password", with: password
      click_button "Sign in"
    end
  end
end

RSpec.configure do |config|
  # Request specs sign in with Devise's `sign_in user`, which skips the form.
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include AuthenticationHelpers::System, type: :system
end
