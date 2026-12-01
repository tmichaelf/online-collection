require "rails_helper"

RSpec.describe "Accounts", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, email: "fan@example.com", password: "password123") }

  def sign_in_with(email, password)
    post user_session_path, params: { user: { email: email, password: password } }
  end

  it "signs in and out" do
    sign_in_with user.email, "password123"
    expect(response).to redirect_to(root_path)

    delete destroy_user_session_path
    post title_collection_item_path(create(:title)), params: { collection_item: { condition: "complete" } }
    expect(response).to redirect_to(new_user_session_path)
  end

  it "keeps working for passwords saved before the move to Devise" do
    # has_secure_password stored a plain bcrypt hash in password_digest, now encrypted_password.
    user.update_column(:encrypted_password, BCrypt::Password.create("old-password", cost: BCrypt::Engine::MIN_COST))

    sign_in_with "FAN@example.com", "old-password"
    expect(response).to redirect_to(root_path)
  end

  it "rejects a wrong password" do
    sign_in_with user.email, "wrong-password"
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "locks an account for an hour after ten wrong passwords" do
    10.times { sign_in_with user.email, "wrong-password" }
    expect(user.reload).to be_access_locked

    sign_in_with user.email, "password123"
    expect(response).to have_http_status(:unprocessable_content)

    travel 61.minutes do
      sign_in_with user.email, "password123"
      expect(response).to redirect_to(root_path)
    end
  end

  it "returns to the page that asked for sign in" do
    get admin_root_path
    sign_in_with create(:user, :superadmin).email, "password123"
    expect(response).to redirect_to(admin_root_path)
  end

  it "emails a password reset link without saying whether the account exists" do
    expect {
      post user_password_path, params: { user: { email: user.email } }
    }.to change(ActionMailer::Base.deliveries, :size).by(1)
    expect(response).to redirect_to(new_user_session_path)
    expect(ActionMailer::Base.deliveries.last.to).to eq([ user.email ])

    expect {
      post user_password_path, params: { user: { email: "nobody@example.com" } }
    }.not_to change(ActionMailer::Base.deliveries, :size)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "resets the password from the emailed link" do
    token = user.send_reset_password_instructions

    put user_password_path, params: { user: { reset_password_token: token, password: "new-password1", password_confirmation: "new-password1" } }

    expect(user.reload.valid_password?("new-password1")).to be(true)
  end

  it "shows the account settings page to the signed-in collector" do
    sign_in user
    get edit_user_registration_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("fan@example.com")
  end

  it "needs the current password to change account settings" do
    sign_in user
    patch user_registration_path, params: { user: { email: "new@example.com", current_password: "wrong" } }
    expect(user.reload.email).to eq("fan@example.com")
  end
end
