require "rails_helper"

RSpec.describe PriceGuide::Mercari do
  before { with_scrappa_key }

  let(:title) { create(:title, name: "Ultima VII: The Black Gate") }

  it "takes the median recent sale for each condition, from listings of this game only" do
    stub_scrappa("/mercari/search", { items: [
      mercari_sale("Ultima VII The Black Gate PC big box complete", 80),
      mercari_sale("ULTIMA 7 THE BLACK GATE pc game boxed", 60),
      mercari_sale("Ultima VII The Black Gate CIB IBM", 100),
      mercari_sale("Ultima VII The Black Gate factory sealed", 300, condition: "New"),
      mercari_sale("Ultima VII The Black Gate box only", 30),
      mercari_sale("Ultima VII The Black Gate disks only", 15),
      mercari_sale("Ultima VII Serpent Isle big box", 90),
      mercari_sale("Ultima VII The Black Gate cloth map", 25)
    ] }, query: hash_including("query" => "Ultima VII The Black Gate PC big box", "status" => "sold", "market" => "us"))

    quotes = described_class.quotes_for(title).index_by(&:condition)

    expect(quotes.transform_values { |quote| [ quote.amount_cents, quote.sample_size ] })
      .to eq("complete" => [ 8000, 3 ], "sealed" => [ 30_000, 1 ], "box_only" => [ 3000, 1 ], "loose" => [ 1500, 1 ])
    expect(quotes["complete"].url).to start_with("https://www.mercari.com/search/?keyword=")
  end

  it "searches more broadly when no big box sale turns up" do
    stub_scrappa("/mercari/search", { items: [ mercari_sale("Ultima VII Serpent Isle big box", 90) ] }, query: hash_including("query" => "Ultima VII The Black Gate PC big box"))
    stub_scrappa("/mercari/search", { items: [ mercari_sale("Ultima 7 Black Gate IBM PC complete in box", 70) ] }, query: hash_including("query" => "Ultima VII The Black Gate PC"))

    quote = described_class.quotes_for(title).sole
    expect(quote).to have_attributes(condition: "complete", amount_cents: 7000, sample_size: 1)
    expect(quote.url).to include("keyword=Ultima+VII+The+Black+Gate+PC&")
  end

  it "has nothing when no sale matches" do
    stub_scrappa("/mercari/search", { items: [] })
    expect(described_class.quotes_for(title)).to eq([])
  end
end
