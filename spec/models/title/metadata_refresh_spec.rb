require "rails_helper"

RSpec.describe Title::MetadataRefresh do
  def game(id, name:, release_year: nil, **details)
    GameMetadata::Game.new(id:, source: id.start_with?("igdb") ? "IGDB" : "Wikidata", name:, release_year:, **details)
  end

  let(:doom) do
    game("igdb-673", name: "Doom", release_year: 1993, publisher: "GT Interactive", developer: "id Software",
      released_on: Date.new(1993, 12, 10), themes: [ "Action", "Horror" ], description: "Demons on Mars.",
      igdb_url: "https://www.igdb.com/games/doom")
  end

  describe "finding the game" do
    it "uses the IGDB link stored on the title when IGDB is set up" do
      title = build(:title, name: "Doom", igdb_url: "https://www.igdb.com/games/doom")
      allow(GameMetadata::Igdb).to receive(:available?).and_return(true)
      allow(GameMetadata::Igdb).to receive(:find_by_url).with("https://www.igdb.com/games/doom").and_return(doom)

      expect(described_class.new(title).game).to eq(doom)
    end

    it "follows a stored Wikidata id to IGDB, falling back to Wikidata's own details" do
      title = build(:title, name: "Doom", wikidata_id: "Q513867")
      wikidata = game("wikidata-Q513867", name: "Doom", igdb_url: "https://www.igdb.com/games/doom")
      allow(GameMetadata).to receive(:find).with("wikidata-Q513867").and_return(wikidata)

      expect(described_class.new(title).game).to eq(wikidata)

      allow(GameMetadata::Igdb).to receive(:available?).and_return(true)
      allow(GameMetadata::Igdb).to receive(:find_by_url).with("https://www.igdb.com/games/doom").and_return(doom)
      expect(described_class.new(title).game).to eq(doom)
    end

    it "searches by name and takes the one game with the same name and year" do
      title = build(:title, name: "DOOM", release_year: 1993)
      allow(GameMetadata).to receive(:search).with("DOOM").and_return([
        game("igdb-1", name: "Doom", release_year: 2016), game("igdb-673", name: "Doom", release_year: 1993), game("igdb-2", name: "Doom II", release_year: 1994)
      ])
      allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom)

      expect(described_class.new(title).game).to eq(doom)
    end

    it "leaves the choice to the admin when the match isn't certain" do
      title = build(:title, name: "Doom", release_year: nil)
      allow(GameMetadata).to receive(:search).and_return([ game("igdb-1", name: "Doom", release_year: 2016), game("igdb-673", name: "Doom", release_year: 1993) ])

      refresh = described_class.new(title)
      expect(refresh.game).to be_nil
      expect(refresh.candidates.size).to eq(2)
      expect(refresh.changes).to be_empty
    end

    it "uses the game the admin picked" do
      allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom)
      expect(described_class.new(build(:title), game_id: "igdb-673").game).to eq(doom)
    end
  end

  describe "changes" do
    let(:title) do
      create(:title, name: "Doom (big box)", publisher: "id Software", developer: "id Software", release_year: 1993,
        themes: nil, description: "", edition: "Shareware", box_contents: "Two floppies")
    end
    let(:refresh) { described_class.new(title, game_id: "igdb-673") }

    before { allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom) }

    it "lists only the metadata fields that differ, marking blanks it would fill in" do
      expect(refresh.changes.to_h { |change| [ change.attribute, [ change.from, change.to, change.fill? ] ] }).to eq(
        publisher: [ "id Software", "GT Interactive", false ],
        released_on: [ nil, Date.new(1993, 12, 10), true ],
        themes: [ nil, "Action, Horror", true ],
        description: [ "", "Demons on Mars.", true ],
        igdb_url: [ nil, "https://www.igdb.com/games/doom", true ]
      )
    end

    it "updates only the fields picked, never the name or the copy's details" do
      expect(refresh.apply(%w[ themes released_on name edition ])).to be(true)

      expect(title.reload).to have_attributes(themes: "Action, Horror", released_on: Date.new(1993, 12, 10),
        publisher: "id Software", name: "Doom (big box)", edition: "Shareware", box_contents: "Two floppies")
      expect(refresh.applied.map(&:attribute)).to eq(%i[ released_on themes ])
    end

    it "can fill in just the blanks" do
      refresh.fill_blanks
      expect(title.reload).to have_attributes(publisher: "id Software", themes: "Action, Horror", description: "Demons on Mars.")
    end
  end

  describe ".fill_blanks_for_all" do
    it "fills blanks on titles it can match, and reports the rest" do
      matched = create(:title, name: "Doom", release_year: 1993, igdb_url: "https://www.igdb.com/games/doom")
      unmatched = create(:title, name: "Mystery Box")
      allow(GameMetadata::Igdb).to receive(:available?).and_return(true)
      allow(GameMetadata::Igdb).to receive(:find_by_url).and_return(doom)
      allow(GameMetadata).to receive(:search).with("Mystery Box").and_return([])

      results = {}
      described_class.fill_blanks_for_all(Title.all) { |title, result| results[title] = result }

      expect(results).to eq(matched => :updated, unmatched => :unmatched)
      expect(matched.reload).to have_attributes(themes: "Action, Horror", publisher: "Origin Systems")
    end

    it "carries on past a game database that doesn't answer" do
      create(:title, name: "Doom")
      allow(GameMetadata).to receive(:search).and_raise(GameMetadata::Error, "timeout")

      results = []
      described_class.fill_blanks_for_all(Title.all) { |_title, result| results << result }
      expect(results).to eq([ :failed ])
    end
  end
end
