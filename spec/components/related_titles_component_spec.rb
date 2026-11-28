require "rails_helper"

RSpec.describe RelatedTitlesComponent, type: :component do
  it "shows related titles as cards with the reason each is there" do
    title = create(:title, series: "Ultima", developer: "Origin Systems")
    create(:title, name: "Ultima VI", series: "Ultima")

    render_inline(described_class.new(title: title))

    expect(page).to have_css("h2", text: "Related titles")
    expect(page).to have_css(".title-card", text: "Ultima VI")
    expect(page).to have_css(".related-titles__reason", text: "Same series")
  end

  it "renders nothing when there are none" do
    render_inline(described_class.new(title: create(:title, publisher: "Nobody Else", developer: nil)))
    expect(page).not_to have_css("section")
  end
end
