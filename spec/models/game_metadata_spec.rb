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

    it "prefers IGDB" do
      igdb_doom = doom.with(id: "igdb-673", source: "IGDB")
      allow(GameMetadata::Igdb).to receive(:search).and_return([ igdb_doom ])
      expect(GameMetadata::Wikidata).not_to receive(:search)

      expect(described_class.search("Doom")).to eq([ igdb_doom ])
    end

    it "falls back to Wikidata when IGDB fails or finds nothing" do
      allow(GameMetadata::Wikidata).to receive(:search).and_return([ doom ])

      allow(GameMetadata::Igdb).to receive(:search).and_raise(GameMetadata::Error, "timeout")
      expect(described_class.search("Doom")).to eq([ doom ])

      allow(GameMetadata::Igdb).to receive(:search).and_return([])
      expect(described_class.search("Doom")).to eq([ doom ])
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
