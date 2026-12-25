require "rails_helper"

RSpec.describe CuratorLetterComponent, type: :component do
  it "shows Michael's letter word for word, signed by Fretts" do
    render_inline(described_class.new)

    expect(page).to have_css("h2", text: "A note from the curator")
    expect(page).to have_css("h2 + p", text: "I miss the days when you could get a surprising amount of enjoyment out of a PC game before you’d even installed it.")
    expect(page).to have_css(".curator-letter p", count: 6)
    expect(page).to have_text("This little corner of the internet is my love letter to the big box era of PC gaming")
    expect(page).to have_css(".curator-letter__closing", text: "Some things are worth keeping.")
    expect(page).to have_css(".curator-letter__signature", text: "— Fretts")
  end
end
