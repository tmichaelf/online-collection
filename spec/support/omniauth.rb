# Sign in with Steam never reaches Steam in specs: OmniAuth's test mode sends the request phase
# straight to the callback with the mock below. Specs can swap the mock with `mock_steam_auth`.
OmniAuth.config.test_mode = true
OmniAuth.config.logger = Logger.new(nil)

module SteamAuthHelpers
  def mock_steam_auth(uid: "76561197960287930", nickname: "Big Box Fan")
    OmniAuth.config.mock_auth[:steam] = OmniAuth::AuthHash.new(provider: "steam", uid: uid, info: { nickname: nickname })
  end
end

RSpec.configure do |config|
  config.include SteamAuthHelpers

  config.before do
    # The real check looks for a Steam Web API key in credentials, which specs don't have.
    allow(SteamSignInComponent).to receive(:available?).and_return(true)
  end

  config.after do
    OmniAuth.config.mock_auth[:steam] = nil
  end
end
