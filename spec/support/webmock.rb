require "webmock/rspec"

# Specs never reach the real game databases; stub what they need.
WebMock.disable_net_connect!(allow_localhost: true)

RSpec.configure do |config|
  config.before do
    GameMetadata::Igdb.reset_access_token
    PriceGuide::Ebay.reset_access_token
  end
end
