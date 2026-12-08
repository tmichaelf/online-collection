require "rails_helper"

RSpec.describe PriceGuide::PriceCharting do
  before { with_scrappa_key }

  let(:title) { create(:title, name: "Ultima VII: The Black Gate") }

  it "finds the single PC game with the title's name, links it and reads its values by condition" do
    stub_scrappa("/pricecharting/search", { items: [
      { id: "pc-games/ultima-vii-the-black-gate", name: "Ultima VII The Black Gate", url: "https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate" },
      { id: "super-nintendo/ultima-vii-the-black-gate", name: "Ultima VII The Black Gate" },
      { id: "pc-games/ultima-vii-part-two-serpent-isle", name: "Ultima VII Part Two Serpent Isle" }
    ] }, query: hash_including("query" => "Ultima VII: The Black Gate PC"))
    stub_scrappa("/pricecharting/product", { product: { id: "pc-games/ultima-vii-the-black-gate", prices: {
      used: { amount: 24.5, currency: "USD" }, cib: { amount: 89.99, currency: "USD" }, new: nil, boxonly: { amount: 40, currency: "USD" }, graded: { amount: 999, currency: "USD" }
    } } }, query: { "id" => "pc-games/ultima-vii-the-black-gate" })

    quotes = described_class.quotes_for(title)

    expect(quotes.map { |quote| [ quote.condition, quote.amount_cents ] }).to contain_exactly([ "loose", 2450 ], [ "complete", 8999 ], [ "box_only", 4000 ])
    expect(quotes.first.url).to eq("https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate")
    expect(title.reload.pricecharting_id).to eq("pc-games/ultima-vii-the-black-gate")
  end

  it "uses the linked product without searching" do
    title.update!(pricecharting_id: "https://www.pricecharting.com/game/pc-games/ultima-vii")
    stub_scrappa("/pricecharting/product", { product: { prices: { cib: { amount: 70, currency: "USD" } } } }, query: { "id" => "pc-games/ultima-vii" })

    expect(described_class.quotes_for(title).map(&:amount_cents)).to eq([ 7000 ])
  end

  it "finds nothing when no single PC game has the title's name" do
    stub_scrappa("/pricecharting/search", { items: [ { id: "pc-games/ultima-underworld", name: "Ultima Underworld" } ] })
    expect(described_class.quotes_for(title)).to be_nil
    expect(title.reload.pricecharting_id).to be_nil
  end

  it "says when Scrappa refuses" do
    stub_request(:get, %r{scrappa\.co/api/pricecharting/search}).to_return(status: 401)
    expect { described_class.quotes_for(title) }.to raise_error(PriceGuide::Error)
  end
end
