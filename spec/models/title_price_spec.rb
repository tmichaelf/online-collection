require "rails_helper"

RSpec.describe TitlePrice do
  it "takes the amount typed in as dollars" do
    expect(described_class.new(amount: "$1,200").amount_cents).to eq(120_000)
    expect(described_class.new(amount: "24.99").amount_cents).to eq(2499)
    expect(described_class.new(amount: "about forty").amount_cents).to be_nil
  end

  it "keeps one value per title, source and condition" do
    price = create(:title_price)
    duplicate = build(:title_price, title: price.title)
    expect(duplicate).not_to be_valid

    expect(build(:title_price, title: price.title, condition: "sealed")).to be_valid
    expect(build(:title_price, title: price.title, source: "mercari")).to be_valid
  end

  it "only takes known sources and conditions" do
    expect(build(:title_price, source: "pawnshop")).not_to be_valid
    expect(build(:title_price, condition: "mint")).not_to be_valid
    expect(build(:title_price, amount_cents: 0)).not_to be_valid
  end

  it "notes when it was checked" do
    expect(create(:title_price).checked_at).to be_within(1.minute).of(Time.current)
  end
end
