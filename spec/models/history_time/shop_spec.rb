require "rails_helper"

RSpec.describe HistoryTime::Shop do
  it "refuses to fetch what robots.txt disallows" do
    stub_request(:get, "#{described_class::BASE_URL}/robots.txt").to_return(body: "User-agent: *\nDisallow: /products.json\n")

    expect { described_class.new(delay: 0).each_product.to_a }.to raise_error(HistoryTime::Shop::Disallowed)
    expect(a_request(:get, /products\.json/)).not_to have_been_made
  end

  it "identifies itself and waits between requests" do
    stub_history_time_shop
    shop = described_class.new(delay: 0.5)
    allow(shop).to receive(:sleep)

    expect(shop.each_product.count).to eq(6)
    expect(shop).to have_received(:sleep).at_least(:twice)
    expect(a_request(:get, /products\.json/).with(headers: { "User-Agent" => /BigBoxArchive/ })).to have_been_made.twice
  end

  it "reports a shop that answers with an error" do
    stub_request(:get, "#{described_class::BASE_URL}/robots.txt").to_return(status: 404)
    stub_request(:get, /products\.json/).to_return(status: 429)

    expect { described_class.new(delay: 0).each_product.to_a }.to raise_error(HistoryTime::Shop::Error, /answered 429/)
  end
end
