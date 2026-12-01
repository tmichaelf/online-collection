require "rails_helper"

RSpec.describe "Registrations", type: :request do
  it "creates an account, signs in and opens the new collection" do
    expect {
      post user_registration_path, params: { user: { username: "newcollector", email: "new@example.com", password: "password123", password_confirmation: "password123" } }
    }.to change(User, :count).by(1)

    expect(response).to redirect_to(collector_path("newcollector"))
    follow_redirect!
    expect(response.body).to include("Sign out")
  end

  it "re-renders the form when details are invalid" do
    post user_registration_path, params: { user: { username: "", email: "bad", password: "short", password_confirmation: "short" } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "never lets a visitor make themselves a superadmin" do
    post user_registration_path, params: { user: { username: "sneaky", email: "s@example.com", password: "password123", password_confirmation: "password123", superadmin: "1" } }
    expect(User.find_by(username: "sneaky")).not_to be_superadmin
  end
end
