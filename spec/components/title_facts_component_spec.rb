require "rails_helper"

RSpec.describe TitleFactsComponent, type: :component do
  it "lists the catalogue entry, linking publisher, genre and platform to the filtered archive" do
    title = build_stubbed(:title, publisher: "Origin Systems", developer: "Origin Systems", released_on: Date.new(1990, 9, 26),
      series: "Wing Commander", genre: "Space combat", platform: "MS-DOS", edition: "First edition",
      media: "3 x 5.25\" floppy disks", product_code: "WC-1001")

    render_inline(described_class.new(title: title))

    expect(page).to have_link("Origin Systems", href: "/titles?publisher=Origin+Systems")
    expect(page).to have_link("Space combat", href: "/titles?genre=Space+combat")
    expect(page).to have_link("MS-DOS", href: "/titles?platform=MS-DOS")
    expect(page).to have_css("dd time[datetime='1990-09-26']", text: "September 26, 1990")
    %w[ Series Edition Media ].each { |label| expect(page).to have_css("dt", text: label) }
    expect(page).to have_css("dd code", text: "WC-1001")
  end

  it "shows the critic score and how many reviews it comes from" do
    render_inline(described_class.new(title: build_stubbed(:title, critic_score: 86, critic_review_count: 12)))
    expect(page).to have_css("dd", text: "86 / 100 from 12 reviews")
  end

  it "links a year without a full date to its decade and skips what is unknown" do
    render_inline(described_class.new(title: build_stubbed(:title, release_year: 1993, developer: nil, genre: nil)))

    expect(page).to have_link("1993", href: "/titles?decade=1990")
    expect(page).not_to have_css("dt", text: "Developer")
    expect(page).not_to have_css("dt", text: "Edition")
  end
end
