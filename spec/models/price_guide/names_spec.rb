require "rails_helper"

RSpec.describe PriceGuide::Names do
  it "reduces a name to the words that name the game" do
    expect(described_class.words("The Elder Scrolls IV: Oblivion [Big Box]")).to eq(%w[ elder scrolls 4 oblivion ])
    expect(described_class.words("S.T.A.L.K.E.R.: Shadow of Chernobyl")).to eq(%w[ stalker shadow of chernobyl ])
    expect(described_class.words("Baldur's Gate (PC CD-ROM)")).to eq(%w[ baldurs gate ])
    expect(described_class.words("Command & Conquer™")).to eq(%w[ command and conquer ])
  end

  it "scores names that differ only in punctuation, articles and editions as the same" do
    expect(described_class.similarity("The Elder Scrolls IV: Oblivion", "Elder Scrolls IV: Oblivion")).to eq(1.0)
    expect(described_class.similarity("Diablo", "Diablo [Big Box]")).to eq(1.0)
    expect(described_class.similarity("Ultima VII: The Black Gate", "Ultima VII Black Gate Forge of Virtue")).to be < described_class::MATCH
    expect(described_class.similarity("Master of Orion II: Battle at Antares", "Master of Orion 2")).to be_between(0.5, 0.75)
  end

  it "checks whether a listing mentions every word of the game's name" do
    expect(described_class.mentions?("ULTIMA 7 the black gate PC big box CIB", "Ultima VII: The Black Gate")).to be(true)
    expect(described_class.mentions?("Ultima VII Serpent Isle", "Ultima VII: The Black Gate")).to be(false)
  end
end
