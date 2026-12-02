require "rails_helper"

RSpec.describe TitleReferencesComponent, type: :component do
  it "links out to each reference in a new tab" do
    render_inline(described_class.new(title: build_stubbed(:title, wikidata_id: "Q1062178", igdb_url: "https://www.igdb.com/games/loom", steam_app_id: 32340)))

    expect(page).to have_link("IGDB", href: "https://www.igdb.com/games/loom")
    expect(page).to have_link("Wikidata", href: "https://www.wikidata.org/wiki/Q1062178")
    expect(page).to have_link("Steam", href: "https://store.steampowered.com/app/32340/")
    expect(page).to have_css("a[target='_blank'][rel~='noopener']", count: 3)
  end

  it "renders nothing without references" do
    render_inline(described_class.new(title: build_stubbed(:title)))
    expect(page).not_to have_css("nav")
  end
end
