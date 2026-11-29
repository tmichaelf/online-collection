require "rails_helper"

RSpec.describe GameMetadata do
  let(:doom) { GameMetadata::Game.new(id: "wikidata-Q513867", source: "Wikidata", name: "Doom") }

  it "searches Wikidata alone when IGDB has no keys" do
    expect(described_class.sources).to eq([ GameMetadata::Wikidata ])
    allow(GameMetadata::Wikidata).to receive(:search).with("Doom").and_return([ doom ])

    expect(described_class.search("  Doom ")).to eq([ doom ])
  end

  it "ignores searches too short to be useful" do
    expect(described_class.search("d")).to eq([])
  end

  context "with IGDB keys" do
    before { with_igdb_keys }

    it "lists IGDB's matches first, then games only Wikidata has" do
      igdb_doom = doom.with(id: "igdb-673", source: "IGDB", release_year: 1993)
      wikidata_doom = doom.with(release_year: 1993)
      heretic = GameMetadata::Game.new(id: "wikidata-Q1", source: "Wikidata", name: "Heretic", release_year: 1994)
      allow(GameMetadata::Igdb).to receive(:search).with("Doom").and_return([ igdb_doom ])
      allow(GameMetadata::Wikidata).to receive(:search).with("Doom").and_return([ wikidata_doom, heretic ])

      expect(described_class.search("Doom")).to eq([ igdb_doom, heretic ])
    end

    it "falls back to Wikidata when IGDB fails or finds nothing" do
      allow(GameMetadata::Wikidata).to receive(:search).and_return([ doom ])

      allow(GameMetadata::Igdb).to receive(:search).and_raise(GameMetadata::Error, "timeout")
      expect(described_class.search("Doom")).to eq([ doom ])

      allow(GameMetadata::Igdb).to receive(:search).and_return([])
      expect(described_class.search("Doom")).to eq([ doom ])
    end

    it "searches for the core name when the name on the box finds little" do
      box_name = "Scholastic's The Magic School Bus Bonus Pack, Series 2"
      explores = GameMetadata::Game.new(id: "igdb-1", source: "IGDB", name: "The Magic School Bus Explores Inside the Earth", release_year: 1996)
      allow(GameMetadata::Igdb).to receive(:search).with(box_name).and_return([])
      allow(GameMetadata::Igdb).to receive(:search).with("The Magic School Bus").and_return([ explores ])
      allow(GameMetadata::Wikidata).to receive(:search).and_return([])

      expect(described_class.search(box_name)).to eq([ explores ])
    end

    it "doesn't search for the core name when the name as typed finds plenty" do
      games = Array.new(5) { |index| doom.with(id: "igdb-#{index}", name: "Ultima #{index}") }
      allow(GameMetadata::Igdb).to receive(:search).with("Ultima Collection").and_return(games)
      allow(GameMetadata::Wikidata).to receive(:search).and_return([])

      expect(described_class.search("Ultima Collection")).to eq(games)
      expect(GameMetadata::Igdb).not_to have_received(:search).with("Ultima")
    end

    it "raises when every source fails" do
      allow(GameMetadata::Igdb).to receive(:search).and_raise(GameMetadata::Error)
      allow(GameMetadata::Wikidata).to receive(:search).and_raise(GameMetadata::Error)

      expect { described_class.search("Doom") }.to raise_error(GameMetadata::Error)
    end
  end

  it "finds a game by its source-prefixed id" do
    allow(GameMetadata::Wikidata).to receive(:find).with("Q513867").and_return(doom)
    expect(described_class.find("wikidata-Q513867")).to eq(doom)
  end

  it "doesn't find games from sources that aren't set up" do
    expect { described_class.find("igdb-673") }.to raise_error(GameMetadata::NotFound)
    expect { described_class.find("mobygames-1") }.to raise_error(GameMetadata::NotFound)
    expect { described_class.find("wikidata-") }.to raise_error(GameMetadata::NotFound)
  end
end
