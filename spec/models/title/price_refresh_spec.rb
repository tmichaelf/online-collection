require "rails_helper"

RSpec.describe Title::PriceRefresh do
  let(:title) { create(:title, name: "Ultima VII") }

  def source(name, &quotes)
    Struct.new(:name, :block) { def quotes_for(title) = block.call(title) }.new(name, quotes)
  end

  def quote(condition, cents, **options)
    PriceGuide::Quote.new(condition:, amount_cents: cents, **options)
  end

  it "replaces a source's earlier prices and leaves hand-typed values alone" do
    manual = create(:title_price, title: title, source: "manual", amount_cents: 5000)
    stale = create(:title_price, title: title, source: "pricecharting", condition: "sealed", amount_cents: 1)
    guide = source("pricecharting") { [ quote("complete", 6500, url: "https://www.pricecharting.com/game/pc-games/ultima-vii") ] }

    refresh = described_class.new(title, sources: [ guide ])

    expect(refresh.save).to be(true)
    expect(refresh.result).to eq(:updated)
    expect(TitlePrice.exists?(stale.id)).to be(false)
    expect(manual.reload.amount_cents).to eq(5000)
    expect(title.prices.find_by(source: "pricecharting")).to have_attributes(condition: "complete", amount_cents: 6500)
  end

  it "keeps a source's earlier prices when it fails, and reports each source" do
    kept = create(:title_price, title: title, source: "mercari", amount_cents: 4000)
    failing = source("mercari") { raise PriceGuide::Error, "down" }
    unmatched = source("pricecharting") { nil }

    refresh = described_class.new(title, sources: [ failing, unmatched ])
    refresh.save

    expect(refresh.results).to eq("mercari" => :failed, "pricecharting" => :unmatched)
    expect(refresh.result).to eq(:unmatched)
    expect(kept.reload.amount_cents).to eq(4000)
  end
end
