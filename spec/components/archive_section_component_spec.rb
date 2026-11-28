require "rails_helper"

RSpec.describe ArchiveSectionComponent, type: :component do
  it "lists text one entry per line" do
    render_inline(described_class.new(heading: "In the box", lines: "Manual\n\n  Cloth map \nReference card"))

    expect(page).to have_css("h2", text: "In the box")
    expect(page).to have_css("li", count: 3)
    expect(page).to have_css("li", text: "Cloth map")
  end

  it "wraps given content" do
    render_inline(described_class.new(heading: "About the game", modifier: "wide")) { "A space combat game." }
    expect(page).to have_css(".archive-section--wide", text: "A space combat game.")
  end

  it "renders nothing when there is nothing to show" do
    render_inline(described_class.new(heading: "System requirements", lines: " \n"))
    expect(page).not_to have_css("section")
  end
end
