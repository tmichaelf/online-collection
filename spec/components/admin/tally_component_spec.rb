require "rails_helper"

RSpec.describe Admin::TallyComponent, type: :component do
  it "draws each count as a share of the largest" do
    render_inline(described_class.new(heading: "Titles by decade", rows: [ [ "1980s", 2, "/titles?decade=1980" ], [ "1990s", 4 ] ]))

    expect(page).to have_css("h2", text: "Titles by decade")
    expect(page).to have_link("1980s", href: "/titles?decade=1980")
    expect(page).to have_css(".tally__row[style='--tally-share: 50%']", text: "2")
    expect(page).to have_css(".tally__row[style='--tally-share: 100%']", text: "1990s")
  end

  it "shows the empty message when there is nothing to count" do
    render_inline(described_class.new(heading: "Top platforms", rows: [], empty: "No platforms yet."))
    expect(page).to have_text("No platforms yet.")
  end
end
