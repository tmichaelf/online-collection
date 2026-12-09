require "rails_helper"

RSpec.describe CuratorLetterComponent, type: :component do
  it "shows Michael's letter word for word, signed by Fretts" do
    render_inline(described_class.new)

    expect(page).to have_css("h2", text: "A note from the curator")
    expect(page).to have_css(".curator-letter__opening", text: "Remember when you bought a piece of software once, and it was yours? I do.")
    expect(page).to have_css(".curator-letter p", count: 6)
    expect(page).to have_text("This website exists primarily as a love letter to those days.")
    expect(page).to have_css(".curator-letter__closing", text: "Some things are worth keeping.")
    expect(page).to have_css(".curator-letter__signature", text: "-Fretts")
  end
end
