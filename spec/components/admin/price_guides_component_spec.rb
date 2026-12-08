require "rails_helper"

RSpec.describe Admin::PriceGuidesComponent, type: :component do
  let(:title) { create(:title) }

  it "lists what each price guide last said, with a Refresh prices button for the separate form" do
    with_scrappa_key
    create(:title_price, title: title, source: "pricecharting", amount_cents: 8999)
    create(:title_price, title: title, source: "pricecharting", condition: "loose", amount_cents: 2450)
    create(:title_price, title: title, source: "manual", amount_cents: 7500)

    render_inline(described_class.new(title: title))

    expect(page).to have_css("button[type=submit][form='#{described_class::FORM_ID}']", text: "Refresh prices now")
    expect(page).to have_css("tr", text: /PriceCharting\s+Complete in box \$89.99 · Loose \$24.50/)
    expect(page).not_to have_text("Archive estimate")
    expect(page).to have_link("Find on PriceCharting")
  end

  it "says how to add the key when no source is set up" do
    render_inline(described_class.new(title: title))
    expect(page).not_to have_button("Refresh prices now")
    expect(page).to have_text("No prices fetched for this title yet.")
    expect(page).to have_text("scrappa: key")
  end
end
