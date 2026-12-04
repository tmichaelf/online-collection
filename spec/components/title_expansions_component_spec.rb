require "rails_helper"

RSpec.describe TitleExpansionsComponent, type: :component do
  let(:ultima) { create(:title, name: "Ultima VII") }

  it "shows a base game's expansions" do
    create(:title, name: "The Forge of Virtue", base_title: ultima)

    render_inline(described_class.new(title: ultima))

    expect(page).to have_css("h2", text: "Expansions")
    expect(page).to have_css(".title-card", text: "The Forge of Virtue")
    expect(page).to have_css(".title-card__expansion", text: "Expansion")
    expect(page).not_to have_css(".title-expansions__role")
  end

  it "shows an expansion's base game first, then its sibling expansions" do
    forge = create(:title, name: "The Forge of Virtue", base_title: ultima, release_year: 1993)
    create(:title, name: "Serpent Isle", base_title: ultima, release_year: 1992)

    render_inline(described_class.new(title: forge))

    expect(page).to have_css("h2", text: "Ultima VII and its expansions")
    expect(page.all(".title-card__name").map(&:text)).to eq([ "Ultima VII", "Serpent Isle" ])
    expect(page.all(".title-expansions__role").map(&:text)).to eq([ "Base game" ])
  end

  it "renders nothing for a game with no expansions" do
    render_inline(described_class.new(title: ultima))
    expect(page).not_to have_css("section")
  end
end
