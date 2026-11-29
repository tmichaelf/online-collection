require "rails_helper"

RSpec.describe GameMetadata::SearchTerms do
  def terms(query) = described_class.for(query)

  it "adds the core name of a compilation box" do
    expect(terms("Scholastic's The Magic School Bus Bonus Pack, Series 2"))
      .to eq([ "Scholastic's The Magic School Bus Bonus Pack, Series 2", "The Magic School Bus" ])
  end

  it "strips packaging and edition words" do
    expect(terms("Ultima Collection").last).to eq("Ultima")
    expect(terms("Myst (CD-ROM)").last).to eq("Myst")
    expect(terms("Diablo II: Collector's Edition").last).to eq("Diablo II")
    expect(terms("Lucasarts Archives Vol. 2").last).to eq("Lucasarts Archives")
  end

  it "keeps possessives that are part of the game's name" do
    expect(terms("Baldur's Gate")).to eq([ "Baldur's Gate" ])
    expect(terms("Assassin's Creed II")).to eq([ "Assassin's Creed II" ])
    expect(terms("Sid Meier's Civilization II")).to eq([ "Sid Meier's Civilization II" ])
  end

  it "searches only the name as typed when there's nothing to strip" do
    expect(terms("  Day of the  Tentacle ")).to eq([ "Day of the Tentacle" ])
    expect(terms("Wolfpack")).to eq([ "Wolfpack" ])
  end

  it "doesn't reduce a name to nothing" do
    expect(terms("Collection")).to eq([ "Collection" ])
  end
end
