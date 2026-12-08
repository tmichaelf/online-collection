require "rails_helper"

RSpec.describe Title::Prices do
  let(:title) { create(:title) }

  it "spans the values for a condition across sources" do
    create(:title_price, title: title, source: "manual", amount_cents: 6000)
    create(:title_price, title: title, source: "mercari", amount_cents: 4500)
    create(:title_price, title: title, source: "mercari", condition: "sealed", amount_cents: 20_000)

    expect(title.price_range(:complete)).to eq(4500..6000)
    expect(title.price_range(:loose)).to be_nil
  end

  it "adds, changes and removes hand-typed values, skipping blank rows" do
    title.update!(prices_attributes: [
      { condition: "complete", amount: "45", url: "https://www.ebay.com/itm/1" },
      { condition: "sealed", amount: "" }
    ])
    price = title.prices.sole
    expect(price).to have_attributes(source: "manual", condition: "complete", amount_cents: 4500)

    title.update!(prices_attributes: [ { id: price.id, condition: "complete", amount: "50" } ])
    expect(price.reload.amount_cents).to eq(5000)

    title.update!(prices_attributes: [ { id: price.id, condition: "complete", amount: "" } ])
    expect(TitlePrice.exists?(price.id)).to be(false)
  end

  it "never lets the form claim a value came from a price guide" do
    title.update!(prices_attributes: [ { source: "pricecharting", condition: "complete", amount: "45" } ])
    expect(title.prices.sole.source).to eq("manual")
  end

  it "takes the PriceCharting product as a pasted link" do
    title.update!(pricecharting_id: " https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate?q=1 ")
    expect(title.pricecharting_id).to eq("pc-games/ultima-vii-the-black-gate")
    expect(title.pricecharting_url).to eq("https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate")
    expect(build(:title, pricecharting_id: "not a link")).not_to be_valid
  end

  it "offers a row for every condition on the admin form" do
    create(:title_price, title: title, condition: "sealed", amount_cents: 9900)
    rows = title.manual_prices_for_form
    expect(rows.map(&:condition)).to eq(%w[ sealed complete loose box_only ])
    expect(rows.first).to be_persisted
  end
end
