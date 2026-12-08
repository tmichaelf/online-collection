require "rails_helper"

RSpec.describe TitlePricesComponent, type: :component do
  let(:title) { create(:title) }

  before do
    create(:title_price, title: title, source: "manual", amount_cents: 7500, url: "https://www.ebay.com/itm/1")
    create(:title_price, title: title, source: "pricecharting", amount_cents: 8999)
    create(:title_price, title: title, source: "mercari", amount_cents: 8000, sample_size: 3)
    create(:title_price, title: title, source: "pricecharting", condition: "sealed", amount_cents: 42_500)
    create(:title_price, title: title, source: "mercari", condition: "sealed", amount_cents: 30_000, sample_size: 1)
    create(:title_price, title: title, source: "pricecharting", condition: "loose", amount_cents: 2450)
  end

  it "shows a card per condition, complete in box first, each with the typical value and every source's figure" do
    render_inline(described_class.new(title: title))

    expect(page).to have_css(".price-card__condition", count: 3)
    expect(page.all(".price-card__condition").map(&:text)).to eq([ "Complete in box", "Sealed", "Loose" ])

    complete = page.find(".price-card", text: "Complete in box")
    expect(complete).to have_css(".price-card__typical", text: "$80")
    expect(complete).to have_text("Typical of 3 sources, $75 to $89.99")
    expect(complete).to have_css(".price-card__mark", count: 3)
    expect(complete).to have_css(".price-card__typical-mark")
    expect(complete).to have_link("Archive estimate", href: "https://www.ebay.com/itm/1")
    expect(complete).to have_css(".price-card__source", text: /Mercari sales\s+median of 3 recent sales\s+\$80/)
    expect(complete).to have_css(".price-card__source", text: /PriceCharting\s+price guide\s+\$89.99/)
  end

  it "shows two sources as a range, and one source as its value" do
    render_inline(described_class.new(title: title))

    sealed = page.find(".price-card", text: "Sealed")
    expect(sealed).to have_css(".price-card__typical", text: "$300–$425")
    expect(sealed).to have_text("From PriceCharting and Mercari sales")
    expect(sealed).to have_text("1 recent sale")
    expect(sealed).not_to have_css(".price-card__typical-mark")

    loose = page.find(".price-card", text: "Loose")
    expect(loose).to have_css(".price-card__typical", text: "$24.50")
    expect(loose).to have_text("From PriceCharting only")
    expect(loose).not_to have_css(".price-card__scale")
  end

  it "marks the card for the collector's own copy, valuing an incomplete copy as loose" do
    render_inline(described_class.new(title: title, copy_condition: "incomplete"))
    expect(page).to have_css(".price-card--copy", text: "Loose")
    expect(page).to have_css(".price-card__copy", text: "Your copy", count: 1)
  end

  it "says an eBay figure is an asking price" do
    create(:title_price, title: title, source: "ebay", amount_cents: 9500, sample_size: 4)
    render_inline(described_class.new(title: title))
    expect(page).to have_css(".price-card__source", text: /eBay listings\s+median of 4 asking prices\s+\$95/)
  end

  it "lists when each source was checked" do
    render_inline(described_class.new(title: title))
    expect(page).to have_css(".title-prices__checked", count: 3)
    expect(page).to have_css(".title-prices__checked", text: "Mercari sales checked")
  end

  it "renders nothing when the title has no prices" do
    render_inline(described_class.new(title: create(:title)))
    expect(page).not_to have_css(".title-prices")
  end
end
