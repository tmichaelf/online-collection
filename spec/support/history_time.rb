# Stubs the Karwansaray Publishers shop: its robots.txt, one page of products from
# spec/fixtures/files/history_time/products.json, and every cover image on its CDN.
module HistoryTimeShopHelpers
  SHOP = HistoryTime::Shop::BASE_URL

  def stub_history_time_shop(products: file_fixture("history_time/products.json").read)
    stub_request(:get, "#{SHOP}/robots.txt").to_return(body: "User-agent: *\nAllow: /\nDisallow: /admin\n")
    stub_request(:get, "#{SHOP}/products.json?limit=250&page=1").to_return(body: products, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "#{SHOP}/products.json?limit=250&page=2").to_return(body: { products: [] }.to_json)
    stub_request(:get, "https://cdn.shopify.com/robots.txt").to_return(status: 404)
    stub_request(:get, %r{\Ahttps://cdn\.shopify\.com/s/files/}).to_return(body: file_fixture("front.png").binread, headers: { "Content-Type" => "image/png" })
  end
end

RSpec.configure do |config|
  config.include HistoryTimeShopHelpers
end
