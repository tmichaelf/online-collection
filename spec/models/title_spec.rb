require "rails_helper"

RSpec.describe Title, type: :model do
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_numericality_of(:release_year).only_integer.is_in(1970..2100).allow_nil }
  it { is_expected.to have_many(:collectors).through(:collection_items) }
  it { is_expected.to validate_numericality_of(:critic_score).only_integer.is_in(0..100).allow_nil }
  it { is_expected.to validate_numericality_of(:box_depth_mm).only_integer.is_in(10..1000).allow_nil }

  it "uses its id in URLs and has a slug of its name" do
    title = create(:title, name: "Ultima VII: The Black Gate")
    expect(title.to_param).to eq(title.id.to_s)
    expect(title.slug).to eq("ultima-vii-the-black-gate")
    expect(build(:title, name: "???").slug).to be_nil
  end

  it "takes the release year from a full release date" do
    title = create(:title, release_year: nil, released_on: Date.new(1990, 9, 26))
    expect(title.release_year).to eq(1990)
  end

  it "shows a zero-padded record number" do
    expect(build_stubbed(:title, id: 7).record_number).to eq("0007")
  end

  it "links to the game's Wikipedia, IGDB and Wikidata entries" do
    title = build(:title, wikipedia_url: "https://en.wikipedia.org/wiki/Loom_(video_game)", igdb_url: " https://www.igdb.com/games/loom ", wikidata_id: "q1062178")
    expect(title).to be_valid
    expect(title.reference_links).to eq([
      [ "Wikipedia", "https://en.wikipedia.org/wiki/Loom_(video_game)" ],
      [ "IGDB", "https://www.igdb.com/games/loom" ],
      [ "Wikidata", "https://www.wikidata.org/wiki/Q1062178" ]
    ])
  end

  it "links to the game's Steam store page when it has one" do
    expect(build(:title, steam_app_id: 517790).steam_url).to eq("https://store.steampowered.com/app/517790/")
    expect(build(:title, steam_app_id: 517790).reference_links).to eq([ [ "Steam", "https://store.steampowered.com/app/517790/" ] ])
    expect(build(:title).steam_url).to be_nil
  end

  it "takes the Steam app id from a pasted store link" do
    expect(build(:title, steam_app_id: " https://store.steampowered.com/app/517790/Caesar_3/ ").steam_app_id).to eq(517790)
    expect(build(:title, steam_app_id: "517790").steam_app_id).to eq(517790)
    expect(build(:title, steam_app_id: "").steam_app_id).to be_nil
    expect(build(:title, steam_app_id: 0)).not_to be_valid
  end

  it "only links to the sites it names" do
    title = build(:title, wikipedia_url: "javascript:alert(1)", igdb_url: "https://example.com/games/loom", wikidata_id: "loom")
    expect(title).not_to be_valid
    expect(title.errors.attribute_names).to contain_exactly(:wikipedia_url, :igdb_url, :wikidata_id)
  end

  describe "#related_titles" do
    it "lists the series first, then the developer, then the publisher, without repeats" do
      title = create(:title, name: "Wing Commander II", series: "Wing Commander", developer: "Origin Systems", publisher: "Origin Systems")
      sequel = create(:title, name: "Wing Commander III", series: "Wing Commander", release_year: 1994)
      original = create(:title, name: "Wing Commander", series: "Wing Commander", release_year: 1990)
      ultima = create(:title, name: "Ultima VII", series: "Ultima", developer: "Origin Systems", publisher: "EA")
      strike = create(:title, name: "Strike Commander", series: nil, developer: "Looking Glass", publisher: "Origin Systems")
      create(:title, name: "SimCity", series: nil, developer: "Maxis", publisher: "Maxis")

      expect(title.related_titles).to eq([
        [ original, "Same series" ], [ sequel, "Same series" ], [ ultima, "Same developer" ], [ strike, "Same publisher" ]
      ])
      expect(title.related_titles(limit: 2).map(&:first)).to eq([ original, sequel ])
    end

    it "finds nothing for a title with no credits" do
      expect(create(:title, series: nil, developer: nil, publisher: nil).related_titles).to eq([])
    end
  end

  it "can't be deleted while it is in a collection" do
    item = create(:collection_item)
    expect(item.title.destroy).to be(false)
    expect(item.title.errors[:base]).to be_present
  end
end
