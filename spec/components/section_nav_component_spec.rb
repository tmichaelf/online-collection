require "rails_helper"

RSpec.describe SectionNavComponent, type: :component do
  it "lists jump links to the page's sections in order, skipping the ones left out" do
    render_inline(described_class.new(links: [ [ "overview", "Overview" ], nil, [ "section-scan-record", "Scan record" ] ]))

    expect(page).to have_css("nav.section-nav[aria-label='On this page'][data-controller='section-nav']")
    expect(page.all("a.section-nav__link").map { |link| [ link[:href], link.text ] })
      .to eq([ [ "#overview", "Overview" ], [ "#section-scan-record", "Scan record" ] ])
  end

  it "takes its own label" do
    render_inline(described_class.new(label: "Jump to", links: [ [ "a", "A" ], [ "b", "B" ] ]))
    expect(page).to have_css("nav[aria-label='Jump to']")
  end

  it "isn't shown for a page with only one section" do
    render_inline(described_class.new(links: [ [ "overview", "Overview" ], nil ]))
    expect(page).to have_no_css("nav")
  end
end
