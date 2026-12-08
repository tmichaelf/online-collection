module PriceGuideHelpers
  def with_scrappa_key
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:scrappa, :key).and_return("scrappa-key")
  end

  def stub_scrappa(path, data, query: hash_including({}))
    stub_request(:get, "#{PriceGuide::Scrappa::BASE_URL}#{path}").with(query:, headers: { "X-API-KEY" => "scrappa-key" })
      .to_return_json(body: { success: true, data: })
  end

  def with_ebay_keys
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:ebay, :client_id).and_return("ebay-id")
    allow(Rails.application.credentials).to receive(:dig).with(:ebay, :client_secret).and_return("ebay-secret")
  end

  def stub_ebay_token
    stub_request(:post, PriceGuide::Ebay::TOKEN_URL)
      .with(body: { grant_type: "client_credentials", scope: PriceGuide::Ebay::SCOPE }, basic_auth: %w[ ebay-id ebay-secret ])
      .to_return_json(body: { access_token: "ebay-token", expires_in: 7200, token_type: "Application Access Token" })
  end

  def stub_ebay_search(listings, query: hash_including({}))
    stub_request(:get, PriceGuide::Ebay::SEARCH_URL).with(query:, headers: { "Authorization" => "Bearer ebay-token", "X-EBAY-C-MARKETPLACE-ID" => "EBAY_US" })
      .to_return_json(body: { total: listings.size, itemSummaries: listings })
  end

  def ebay_listing(title, price, condition_id: "3000")
    { "title" => title, "price" => { "value" => price.to_s, "currency" => "USD" }, "conditionId" => condition_id }
  end

  def mercari_sale(title, price, condition: "Good")
    { "title" => title, "price" => price, "currency" => "USD", "status" => "sold_out", "condition" => { "name" => condition } }
  end
end

RSpec.configure { |config| config.include PriceGuideHelpers }
