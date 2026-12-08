require "rails_helper"

RSpec.describe HistoryTime::ShopProduct do
  let(:products) { JSON.parse(file_fixture("history_time/products.json").read).fetch("products").index_by { |product| product["title"] } }
  let(:ancient_warfare) { build(:history_time_publication, name: "Ancient Warfare") }
  let(:ancient_history) { build(:history_time_publication, name: "Ancient History") }

  it "reads an issue numbered by volume" do
    attributes = described_class.new(products["Ancient Warfare XVII.6"], publication: ancient_warfare).attributes

    expect(attributes).to include(
      name: "Ancient Warfare XVII.6", number: "XVII.6", volume: 17, issue_number: 6, slug: "xvii-6",
      theme: "Single combat in antiquity", upcoming: false, shop_product_id: 9456303964489,
      shop_url: "https://www.karwansaraypublishers.com/products/ancient-warfare-xvii-6",
      cover_url: a_string_including("ancient-warfare-xvii6.jpg")
    )
    expect(attributes[:summary]).to eq("Large armies were a necessity, yet single combat still won unmatched prestige.")
    expect(attributes[:theme_articles]).to eq([
      "Ross Cowan, 'An introduction to single combat - Honorable scars'.",
      "Lindsay Powell, 'The end of single combat - A final blow'."
    ])
    expect(attributes[:feature_articles]).to eq([ "Pavel Vaverka, 'Asserting their independence - The Lamian War'." ])
  end

  it "reads a plainly numbered pre-order, dropping the word Magazine and the pre-order note from its name" do
    attributes = described_class.new(products["Ancient History Magazine 62 (pre-order)"], publication: ancient_history).attributes

    expect(attributes).to include(name: "Ancient History 62", number: "62", volume: nil, issue_number: 62, slug: "62",
                                  theme: "Greek mythology", upcoming: true)
  end

  it "reads older descriptions without paragraphs" do
    attributes = described_class.new(products["Ancient History Magazine 1"], publication: ancient_history).attributes

    expect(attributes).to include(summary: "Explorers and exploration in antiquity.", theme: "Explorers and exploration in antiquity", cover_url: nil)
    expect(attributes[:theme_articles].size).to eq(2)
    expect(attributes[:feature_articles]).to eq([ "Mark McCaffery, “The vigiles”" ])
  end

  it "reads the free sample the shop says is issue 0 as issue 0" do
    attributes = described_class.new(products["Ancient History Magazine sample issue (PDF)"], publication: ancient_history, issue_zero: true).attributes

    expect(attributes).to include(name: "Ancient History 0", number: "0", volume: nil, issue_number: 0, slug: "0",
                                  upcoming: false, summary: "Ancient History Magazine issue 0 - free sample!")
    expect(attributes[:feature_articles]).to eq([
      "Josho Brouwers, 'Museum Pieces: A Greek in Egypt'.",
      "Jona Lendering, 'The Find: Alexander, Philip, Ptolemy, or Nearchus'."
    ])
  end

  it "leaves out products that aren't numbered issues" do
    expect(described_class.new(products["Ancient Warfare sample issue (PDF)"], publication: ancient_warfare)).not_to be_issue
  end
end
