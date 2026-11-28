require "rails_helper"

RSpec.describe GameDetailsComponent, type: :component do
  it "shows gameplay and credits" do
    title = build_stubbed(:title, themes: "Science fiction", game_modes: "Single player", player_perspectives: "Cockpit",
      engine: "RealSpace", designers: "Chris Roberts", composers: "George Sanger")

    render_inline(described_class.new(title: title))

    expect(page).to have_css("section", text: /Gameplay.*Science fiction.*Single player.*Cockpit.*RealSpace/m)
    expect(page).to have_css("section", text: /Credits.*Chris Roberts.*George Sanger/m)
  end

  it "leaves out a section with nothing in it" do
    render_inline(described_class.new(title: build_stubbed(:title, engine: "SCUMM")))
    expect(page).to have_css("h2", text: "Gameplay")
    expect(page).not_to have_css("h2", text: "Credits")
  end

  it "renders nothing without details" do
    render_inline(described_class.new(title: build_stubbed(:title)))
    expect(page).not_to have_css("section")
  end
end
