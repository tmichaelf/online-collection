require "rails_helper"

RSpec.describe GameMetadata::Steam do
  def stub_steam_search(items, query: hash_including({}))
    stub_request(:get, described_class::SEARCH_URL).with(query:).to_return_json(body: { response: { store_items: items } })
  end

  def store_item(appid, name, type: 0, publishers: [], developers: [])
    { id: appid, appid:, name:, type:, visible: true,
      basic_info: { publishers: publishers.map { |name| { name: } }, developers: developers.map { |name| { name: } } } }
  end

  it "lists the store's games for a search, leaving out DLC" do
    stub_steam_search([
      store_item(517790, "Caesar™ 3", publishers: [ "Activision" ], developers: [ "Impressions Games" ]),
      store_item(9, "Caesar 3 Soundtrack", type: 4)
    ])

    apps = described_class.search("Caesar III")

    expect(apps.map(&:to_h)).to eq([ { app_id: 517790, name: "Caesar™ 3", publishers: [ "Activision" ], developers: [ "Impressions Games" ] } ])
    expect(apps.first.url).to eq("https://store.steampowered.com/app/517790/")
    expect(a_request(:get, /SearchSuggestions/).with { |request| JSON.parse(CGI.parse(request.uri.query)["input_json"].first)["search_term"] == "Caesar III" }).to have_been_made
  end

  it "sends the Web API key when one is set" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("STEAM_WEB_API_KEY").and_return("steam-key")
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:steam, :web, :api_key).and_return(nil)
    stub_steam_search([], query: hash_including("key" => "steam-key"))

    expect(described_class.search("Loom")).to eq([])
  end

  it "doesn't search for less than two letters" do
    expect(described_class.search("x")).to eq([])
  end

  it "raises when the store can't be reached" do
    stub_request(:get, described_class::SEARCH_URL).with(query: hash_including({})).to_return(status: 503)
    expect { described_class.search("Loom") }.to raise_error(GameMetadata::Error)
  end
end
