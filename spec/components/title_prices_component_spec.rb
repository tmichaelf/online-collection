require "rails_helper"

RSpec.describe TitlePricesComponent, type: :component do
  let(:title) { create(:title) }

  it "lists each source's values by condition, with the spread for a complete copy" do
    create(:title_price, title: title, source: "manual", amount_cents: 6000, url: "https://www.ebay.com/itm/1")
    create(:title_price, title: title, source: "mercari", amount_cents: 4550, sample_size: 7)
    create(:title_price, title: title, source: "mercari", condition: "sealed", amount_cents: 20_000)

    render_inline(described_class.new(title: title))

    expect(page).to have_css(".title-prices__summary", text: "Complete in box $45.50 – $60 across 2 sources")
    expect(page).to have_css("thead th", text: "Sealed")
    expect(page).not_to have_css("thead th", text: "Loose")
    expect(page).to have_css("tbody tr:first-child th a[href='https://www.ebay.com/itm/1']", text: "Archive estimate")
    expect(page).to have_css("tbody tr:last-child th", text: "Mercari sales")
    expect(page).to have_css("tbody tr:last-child td", text: "$200")
    expect(page).to have_css("tbody tr:first-child td", text: "—")
  end

  it "renders nothing when the title has no prices" do
    render_inline(described_class.new(title: title))
    expect(page).not_to have_css("table")
  end
end
