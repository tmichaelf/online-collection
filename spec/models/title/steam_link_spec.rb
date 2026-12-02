require "rails_helper"

RSpec.describe Title::SteamLink do
  def app(app_id, name, publishers: [], developers: [])
    GameMetadata::Steam::App.new(app_id:, name:, publishers:, developers:)
  end

  def link_for(title, apps)
    allow(GameMetadata::Steam).to receive(:search).with(title.name).and_return(apps)
    described_class.new(title)
  end

  it "matches store names written with trademarks, numerals and edition suffixes" do
    expect(described_class.comparable("Caesar™ 3")).to eq(described_class.comparable("Caesar III"))
    expect(described_class.comparable("The Settlers® II (History Edition)")).to eq("the settlers 2")
    expect(described_class.comparable("Fallout: A Post Nuclear Role Playing Game - Classic")).to eq("fallout a post nuclear role playing game")
    expect(described_class.comparable("Grim Fandango")).not_to eq(described_class.comparable("Grim Fandango Remastered"))
  end

  it "links the one game with the title's name" do
    title = create(:title, name: "Caesar III")
    link = link_for(title, [ app(517790, "Caesar™ 3"), app(1, "Caesar IV") ])

    expect(link.app.app_id).to eq(517790)
    expect(link.save).to be(true)
    expect(title.reload.steam_app_id).to eq(517790)
  end

  it "picks the publisher's or developer's game when several share the name" do
    title = build(:title, name: "Doom", developer: "id Software")
    link = link_for(title, [ app(1, "DOOM", developers: [ "Somebody Else" ]), app(2280, "DOOM (1993)", developers: [ "id Software" ]), app(379720, "DOOM") ])

    expect(link.app).to be_nil

    link = link_for(title, [ app(379720, "DOOM", developers: [ "id Software" ]), app(1, "Doom", publishers: [ "Indie" ]) ])
    expect(link.app.app_id).to eq(379720)
  end

  it "leaves the title alone when nothing matches for certain" do
    title = create(:title, name: "The Magic School Bus Explores the Ocean")
    link = link_for(title, [ app(5, "Magic School Bus Adventures") ])

    expect(link.app).to be_nil
    expect(link.save).to be(false)
    expect(title.reload.steam_app_id).to be_nil
  end

  describe ".link_all" do
    before { described_class.pause_between_titles = 0 }

    it "skips titles already linked and reports each result" do
      create(:title, name: "Doom", steam_app_id: 2280)
      caesar = create(:title, name: "Caesar III")
      down = create(:title, name: "Loom")
      allow(GameMetadata::Steam).to receive(:search).with("Caesar III").and_return([ app(517790, "Caesar 3") ])
      allow(GameMetadata::Steam).to receive(:search).with("Loom").and_raise(GameMetadata::Error)

      results = []
      described_class.link_all(Title.alphabetical) { |title, result| results << [ title, result ] }

      expect(results).to eq([ [ caesar, :linked ], [ down, :failed ] ])
      expect(caesar.reload.steam_app_id).to eq(517790)
    end
  end
end
