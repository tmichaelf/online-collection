require "rails_helper"

RSpec.describe Title::Expansions, type: :model do
  let(:ultima) { create(:title, name: "Ultima VII: The Black Gate", release_year: 1992) }

  it "lets a base game have many expansions, each linked back to it" do
    forge = create(:title, name: "The Forge of Virtue", base_title: ultima, release_year: 1993)
    serpent = create(:title, name: "Serpent Isle", base_title: ultima, release_year: 1992)

    expect(ultima.expansions).to eq([ serpent, forge ])
    expect(forge.base_title).to eq(ultima)
    expect(forge).to be_expansion
    expect(ultima).not_to be_expansion
    expect(Title.base_games).to eq([ ultima ])
  end

  it "keeps the expansions as titles of their own when the base game is deleted" do
    forge = create(:title, base_title: ultima)
    ultima.destroy!
    expect(forge.reload.base_title).to be_nil
  end

  it "can't be an expansion of itself" do
    ultima.base_title = ultima
    expect(ultima).not_to be_valid
    expect(ultima.errors[:base_title]).to include("can't be the title itself")
  end

  it "can't be an expansion of an expansion" do
    forge = create(:title, base_title: ultima)
    title = build(:title, base_title: forge)
    expect(title).not_to be_valid
    expect(title.errors[:base_title]).to include("is itself an expansion of Ultima VII: The Black Gate")
  end

  it "can't become an expansion while it has expansions of its own" do
    create(:title, base_title: ultima)
    ultima.base_title = create(:title)
    expect(ultima).not_to be_valid
    expect(ultima.errors[:base_title]).to include("can't be set, because this title has expansions of its own")
  end

  it "offers every other base game as a base game to pick" do
    forge = create(:title, name: "Forge", base_title: ultima)
    wing = create(:title, name: "Wing Commander")
    expect(forge.base_title_options).to eq([ ultima, wing ])
    expect(wing.base_title_options).to eq([ ultima ])
  end

  it "groups a base game with its expansions, leaving out the title itself" do
    forge = create(:title, name: "Forge", base_title: ultima, release_year: 1993)
    serpent = create(:title, name: "Serpent Isle", base_title: ultima, release_year: 1992)

    expect(ultima.expansion_family).to eq([ serpent, forge ])
    expect(forge.expansion_family).to eq([ ultima, serpent ])
    expect(create(:title).expansion_family).to be_empty
  end

  it "leaves the base game and expansions off the related titles, which show them on their own shelf" do
    ultima.update!(series: "Ultima")
    create(:title, name: "Forge", series: "Ultima", base_title: ultima)
    create(:title, name: "Ultima VIII", series: "Ultima")

    expect(ultima.related_titles.map(&:first).map(&:name)).to eq([ "Ultima VIII" ])
  end
end
