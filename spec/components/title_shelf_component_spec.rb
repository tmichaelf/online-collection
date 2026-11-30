require "rails_helper"

RSpec.describe TitleShelfComponent, type: :component do
  it "shows a year's titles under the year" do
    render_inline(described_class.new(year: 1992, titles: [ create(:title, name: "Ultima VII", release_year: 1992) ]))

    expect(page).to have_css("section.title-shelf[aria-labelledby='shelf-1992']")
    expect(page).to have_css("h2.title-shelf__label", text: "1992")
    expect(page).to have_css(".title-shelf__titles .title-card", text: "Ultima VII")
  end

  it "labels the shelf for titles with no year as undated" do
    render_inline(described_class.new(year: nil, titles: [ create(:title, release_year: nil) ]))
    expect(page).to have_css("h2#shelf-undated", text: "Undated")
  end

  it "renders nothing without titles" do
    render_inline(described_class.new(year: 1992, titles: []))
    expect(page).not_to have_css("section")
  end

  it "marks titles whose cover opens" do
    title = create(:title, inner_right_image: Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png"))
    render_inline(described_class.new(year: 1992, titles: [ title, create(:title) ]))

    expect(page).to have_css(".title-card__flip-cover--side", count: 1)
  end
end
