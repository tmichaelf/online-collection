require "rails_helper"

RSpec.describe PriceGuide::PriceCharting do
  before { with_scrappa_key }

  let(:title) { create(:title, name: "Ultima VII: The Black Gate") }

  def product(id, name) = { id: "pc-games/#{id}", name:, url: "https://www.pricecharting.com/game/pc-games/#{id}" }

  def stub_search(items, query: nil)
    stub_scrappa("/pricecharting/search", { items: }, query: query ? hash_including("query" => query) : hash_including({}))
  end

  it "picks the closest PC game, links it and reads its values by condition" do
    stub_search([
      product("ultima-vii-part-two-serpent-isle", "Ultima VII Part Two: Serpent Isle"),
      { id: "super-nintendo/ultima-vii-the-black-gate", name: "Ultima VII The Black Gate" },
      product("ultima-vii-the-black-gate", "Ultima VII The Black Gate")
    ], query: "Ultima VII: The Black Gate")
    stub_scrappa("/pricecharting/product", { product: { id: "pc-games/ultima-vii-the-black-gate", prices: {
      used: { amount: 24.5, currency: "USD" }, cib: { amount: 89.99, currency: "USD" }, new: nil, boxonly: { amount: 40, currency: "USD" }, graded: { amount: 999, currency: "USD" }
    } } }, query: { "id" => "pc-games/ultima-vii-the-black-gate" })

    quotes = described_class.quotes_for(title)

    expect(quotes.map { |quote| [ quote.condition, quote.amount_cents ] }).to contain_exactly([ "loose", 2450 ], [ "complete", 8999 ], [ "box_only", 4000 ])
    expect(quotes.first.url).to eq("https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate")
    expect(title.reload.pricecharting_id).to eq("pc-games/ultima-vii-the-black-gate")
  end

  it "matches names that drop The or keep the punctuation differently" do
    oblivion = create(:title, name: "The Elder Scrolls IV: Oblivion")
    stub_search([ product("elder-scrolls-iv-oblivion", "Elder Scrolls IV: Oblivion") ])
    expect(described_class.product_for(oblivion).id).to eq("pc-games/elder-scrolls-iv-oblivion")

    stalker = create(:title, name: "STALKER: Shadow of Chernobyl")
    stub_search([ product("stalker-shadow-of-chernobyl", "S.T.A.L.K.E.R.: Shadow of Chernobyl") ])
    expect(described_class.product_for(stalker).id).to eq("pc-games/stalker-shadow-of-chernobyl")
  end

  it "prefers the edition on the box, then a big box, then the plain listing" do
    stub_search([ product("diablo", "Diablo"), product("diablo-big-box", "Diablo [Big Box]"), product("diablo-jewel", "Diablo [Jewel Case]") ])
    expect(described_class.product_for(create(:title, name: "Diablo")).id).to eq("pc-games/diablo-big-box")
    expect(described_class.product_for(create(:title, name: "Diablo", edition: "Jewel case")).id).to eq("pc-games/diablo-jewel")

    stub_search([ product("doom", "Doom"), product("doom-jewel", "Doom [Jewel Case]") ])
    expect(described_class.product_for(create(:title, name: "Doom")).id).to eq("pc-games/doom")
  end

  it "searches the core name when the name on the box finds no PC game" do
    magic = create(:title, name: "Scholastic's The Magic School Bus Explores the Ocean CD-ROM")
    stub_search([], query: magic.name)
    stub_search([ product("magic-school-bus-explores-the-ocean", "Magic School Bus Explores The Ocean") ], query: "The Magic School Bus Explores the Ocean")

    expect(described_class.product_for(magic).id).to eq("pc-games/magic-school-bus-explores-the-ocean")
  end

  it "uses the linked product without searching" do
    title.update!(pricecharting_id: "https://www.pricecharting.com/game/pc-games/ultima-vii")
    stub_scrappa("/pricecharting/product", { product: { prices: { cib: { amount: 70, currency: "USD" } } } }, query: { "id" => "pc-games/ultima-vii" })

    expect(described_class.quotes_for(title).map(&:amount_cents)).to eq([ 7000 ])
  end

  it "finds nothing when no PC game is close enough, but still lists the candidates" do
    stub_search([ product("ultima-underworld", "Ultima Underworld: The Stygian Abyss") ])
    expect(described_class.quotes_for(title)).to be_nil
    expect(title.reload.pricecharting_id).to be_nil
    expect(described_class.candidates(title).map(&:name)).to eq([ "Ultima Underworld: The Stygian Abyss" ])
  end

  it "searches exactly what the admin typed, still closest first" do
    stub_search([ product("ultima-vii-part-two", "Ultima VII Part Two: Serpent Isle"), product("ultima-vii-the-black-gate", "Ultima VII The Black Gate") ], query: "ultima 7")

    expect(described_class.candidates(title, query: "  ultima   7 ").map(&:id)).to eq([ "pc-games/ultima-vii-the-black-gate", "pc-games/ultima-vii-part-two" ])
  end

  it "suggests the name on the box, its core name and the edition as searches" do
    magic = create(:title, name: "Scholastic's The Magic School Bus Explores the Ocean CD-ROM", edition: "Deluxe")

    expect(described_class.suggested_queries(magic)).to eq([ magic.name, "The Magic School Bus Explores the Ocean", "The Magic School Bus Explores the Ocean Deluxe" ])
    expect(described_class.suggested_queries(create(:title, name: "Doom"))).to eq([ "Doom" ])
  end

  it "reads a game's name and values together, naming it from its id when PriceCharting doesn't" do
    stub_scrappa("/pricecharting/product", { product: { prices: { cib: { amount: 70, currency: "USD" } } } }, query: { "id" => "pc-games/ultima-vii" })

    named, quotes = described_class.details(PriceGuide::PriceCharting::Product.new(id: "pc-games/ultima-vii", name: nil))

    expect(named.name).to eq("Ultima Vii")
    expect(quotes.map(&:amount_cents)).to eq([ 7000 ])
    expect(described_class.match_percent(title, named)).to be_between(0, 100)
  end

  context "when Scrappa's search can't read PriceCharting" do
    before do
      stub_request(:get, %r{scrappa\.co/api/pricecharting/search}).to_return_json(status: 503, body: { success: false, error: { code: "PARSER_DRIFT" } })
      stub_request(:get, %r{scrappa\.co/api/pricecharting/product}).to_return(status: 404)
    end

    it "looks up the game's page by its name instead, with and without The" do
      caesar = create(:title, name: "Caesar III")
      stub_scrappa("/pricecharting/product", { product: { name: "Caesar III", prices: { cib: { amount: 30 } } } }, query: { "id" => "pc-games/caesar-iii" })
      expect(described_class.quotes_for(caesar).map(&:amount_cents)).to eq([ 3000 ])
      expect(caesar.reload.pricecharting_id).to eq("pc-games/caesar-iii")

      oblivion = create(:title, name: "The Elder Scrolls IV: Oblivion")
      stub_scrappa("/pricecharting/product", { product: { prices: { used: { amount: 8 } } } }, query: { "id" => "pc-games/elder-scrolls-iv-oblivion" })
      expect(described_class.candidates(oblivion).map(&:id)).to eq([ "pc-games/elder-scrolls-iv-oblivion" ])
    end

    it "passes on the search's error when no page has the name either" do
      expect { described_class.candidates(title) }.to raise_error(PriceGuide::Error, /PARSER_DRIFT/)
    end
  end

  it "says when Scrappa refuses" do
    stub_request(:get, %r{scrappa\.co/api/pricecharting/search}).to_return(status: 401)
    expect { described_class.quotes_for(title) }.to raise_error(PriceGuide::Error)
  end
end
