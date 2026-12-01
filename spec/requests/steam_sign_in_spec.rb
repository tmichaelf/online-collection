require "rails_helper"

RSpec.describe "Sign in with Steam", type: :request do
  def sign_in_with_steam
    post user_steam_omniauth_authorize_path
    follow_redirect!
  end

  before { mock_steam_auth(uid: "76561197960287930", nickname: "Big Box Fan") }

  it "offers Steam on the sign in and sign up pages" do
    get new_user_session_path
    expect(response.body).to include("Sign in with Steam")

    get new_user_registration_path
    expect(response.body).to include("Sign up with Steam")
  end

  it "hides the Steam buttons without a Steam Web API key" do
    allow(SteamSignInComponent).to receive(:available?).and_return(false)
    get new_user_session_path
    expect(response.body).not_to include("Sign in with Steam")
  end

  it "only starts a Steam sign-in from a POST" do
    get user_steam_omniauth_authorize_path
    expect(response).to have_http_status(:not_found)
  end

  it "makes an account on the first Steam sign-in and opens account settings" do
    expect { sign_in_with_steam }.to change(User, :count).by(1)

    user = User.find_by!(steam_uid: "76561197960287930")
    expect(user).to have_attributes(username: "big-box-fan", email: nil)
    expect(user).not_to be_password
    expect(response).to redirect_to(edit_user_registration_path)

    follow_redirect!
    expect(response.body).to include("Welcome! Your account is big-box-fan")
    expect(response.body).to include("Sign out")
  end

  it "signs in to the same account the next time" do
    user = create(:user, steam_uid: "76561197960287930")

    expect { sign_in_with_steam }.not_to change(User, :count)
    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(response.body).to include("Sign out")
    expect(controller.current_user).to eq(user)
  end

  it "won't sign in to a locked account" do
    create(:user, steam_uid: "76561197960287930", locked_at: Time.current)
    sign_in_with_steam
    expect(response).to redirect_to(new_user_session_path)
  end

  it "sends the visitor back to sign in when Steam fails" do
    OmniAuth.config.mock_auth[:steam] = :invalid_credentials
    expect { sign_in_with_steam; follow_redirect! while response.redirect? }.not_to change(User, :count)
    expect(request.path).to eq(new_user_session_path)
    expect(response.body).to include("Could not authenticate you from Steam")
  end

  context "when signed in" do
    let(:user) { create(:user) }

    before { sign_in user }

    it "connects Steam to the account" do
      sign_in_with_steam
      expect(response).to redirect_to(edit_user_registration_path)
      expect(user.reload.steam_uid).to eq("76561197960287930")
    end

    it "won't take a Steam account another account already has" do
      create(:user, steam_uid: "76561197960287930")
      sign_in_with_steam
      expect(user.reload.steam_uid).to be_nil
      follow_redirect!
      expect(response.body).to include("already tied to another account")
    end
  end

  describe "account settings for an account made through Steam" do
    let(:user) { User.from_steam(mock_steam_auth) }

    before { sign_in user }

    it "saves changes without a current password" do
      patch user_registration_path, params: { user: { username: "boxfan", email: "", password: "", password_confirmation: "" } }
      expect(response).to redirect_to(edit_user_registration_path)
      expect(user.reload).to have_attributes(username: "boxfan", email: nil)
    end

    it "sets a first password and email, which then sign in without Steam" do
      patch user_registration_path, params: { user: { username: user.username, email: "fan@example.com", password: "password123", password_confirmation: "password123" } }
      expect(user.reload).to be_password
      expect(user.valid_password?("password123")).to be(true)

      patch user_registration_path, params: { user: { username: "other", email: "fan@example.com" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.username).not_to eq("other")
    end

    it "rejects a password that's too short" do
      patch user_registration_path, params: { user: { username: user.username, password: "short", password_confirmation: "short" } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
