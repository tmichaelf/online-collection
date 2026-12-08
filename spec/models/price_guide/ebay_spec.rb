require "rails_helper"

RSpec.describe PriceGuide::Ebay do
  let(:title) { create(:title, name: "Ultima VII: The Black Gate") }

  it "is only a source once its keys are set" do
    expect(described_class).not_to be_available
    with_ebay_keys
    expect(described_class).to be_available
    expect(PriceGuide.sources).to include(described_class)
  end

  context "with keys" do
    before do
      with_ebay_keys
      stub_ebay_token
    end

    it "takes the median asking price for each condition, from Buy It Now listings of this game only" do
      stub_ebay_search([
        ebay_listing("Ultima VII The Black Gate PC big box complete", "80.00"),
        ebay_listing("ULTIMA 7 THE BLACK GATE IBM PC boxed", "60.00"),
        ebay_listing("Ultima VII The Black Gate CIB", "100.00"),
        ebay_listing("Ultima VII The Black Gate PC Big Box", "400.00", condition_id: "1000"),
        ebay_listing("Ultima VII The Black Gate empty box", "30.00"),
        ebay_listing("Ultima VII Serpent Isle big box", "90.00"),
        ebay_listing("Ultima VII The Black Gate cloth map", "25.00")
      ], query: hash_including("q" => "Ultima VII The Black Gate PC big box", "category_ids" => "139973", "filter" => "buyingOptions:{FIXED_PRICE},priceCurrency:USD"))

      quotes = described_class.quotes_for(title).index_by(&:condition)

      expect(quotes.transform_values { |quote| [ quote.amount_cents, quote.sample_size ] })
        .to eq("complete" => [ 8000, 3 ], "sealed" => [ 40_000, 1 ], "box_only" => [ 3000, 1 ])
      expect(quotes["complete"].url).to start_with("https://www.ebay.com/sch/i.html?_nkw=Ultima+VII+The+Black+Gate+PC+big+box")
    end

    it "searches more broadly when nothing turns up, and has nothing when nothing is for sale" do
      stub_ebay_search([], query: hash_including("q" => "Ultima VII The Black Gate PC big box"))
      stub_ebay_search([ ebay_listing("Ultima 7 Black Gate complete in box", "70") ], query: hash_including("q" => "Ultima VII The Black Gate PC"))
      expect(described_class.quotes_for(title).sole).to have_attributes(condition: "complete", amount_cents: 7000)

      stub_ebay_search([])
      expect(described_class.quotes_for(create(:title, name: "Wing Commander"))).to eq([])
    end

    it "fetches one token and reuses it" do
      stub_ebay_search([])
      described_class.quotes_for(title)
      described_class.quotes_for(create(:title, name: "Doom"))
      expect(a_request(:post, PriceGuide::Ebay::TOKEN_URL)).to have_been_made.once
    end

    it "says when eBay refuses" do
      stub_request(:get, PriceGuide::Ebay::SEARCH_URL).with(query: hash_including({})).to_return(status: 401)
      expect { described_class.quotes_for(title) }.to raise_error(PriceGuide::Error, /refused/)
    end
  end
end
