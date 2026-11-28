module GameMetadataHelpers
  def with_igdb_keys
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("IGDB_CLIENT_ID").and_return("client-id")
    allow(ENV).to receive(:[]).with("IGDB_CLIENT_SECRET").and_return("client-secret")
  end

  def stub_igdb_token
    stub_request(:post, GameMetadata::Igdb::TOKEN_URL)
      .with(body: { client_id: "client-id", client_secret: "client-secret", grant_type: "client_credentials" })
      .to_return_json(body: { access_token: "token", expires_in: 5_000_000, token_type: "bearer" })
  end

  def stub_igdb_games(body_including:, games:)
    stub_request(:post, "#{GameMetadata::Igdb::API_URL}/games")
      .with(headers: { "Client-ID" => "client-id", "Authorization" => "Bearer token" }) { |request| request.body.include?(body_including) }
      .to_return_json(body: games)
  end

  def stub_wikidata(params, response)
    stub_request(:get, GameMetadata::Wikidata::API_URL).with(query: hash_including(params.transform_keys(&:to_s))).to_return_json(body: response)
  end

  def wikidata_claim(id, rank: "normal")
    { "rank" => rank, "mainsnak" => { "datavalue" => { "value" => { "id" => id } } } }
  end

  def wikidata_date(time, precision: 11)
    { "rank" => "normal", "mainsnak" => { "datavalue" => { "value" => { "time" => time, "precision" => precision } } } }
  end

  def wikidata_string(value)
    { "rank" => "normal", "mainsnak" => { "datavalue" => { "value" => value } } }
  end

  def wikidata_label(text)
    { "labels" => { "en" => { "value" => text } } }
  end
end

RSpec.configure do |config|
  config.include GameMetadataHelpers
end
