module PriceGuideHelpers
  def with_scrappa_key
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:scrappa, :key).and_return("scrappa-key")
  end

  def stub_scrappa(path, data, query: hash_including({}))
    stub_request(:get, "#{PriceGuide::Scrappa::BASE_URL}#{path}").with(query:, headers: { "X-API-KEY" => "scrappa-key" })
      .to_return_json(body: { success: true, data: })
  end

  def mercari_sale(title, price, condition: "Good")
    { "title" => title, "price" => price, "currency" => "USD", "status" => "sold_out", "condition" => { "name" => condition } }
  end
end

RSpec.configure { |config| config.include PriceGuideHelpers }
