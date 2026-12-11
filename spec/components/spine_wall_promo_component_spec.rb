require "rails_helper"

RSpec.describe SpineWallPromoComponent, type: :component do
  def side_photo
    Rack::Test::UploadedFile.new(file_fixture("side.png"), "image/png")
  end

  it "links the whole banner to the spine wall, with a strip of real spines" do
    titles = create_list(:title, 2, left_image: side_photo)

    render_inline(described_class.new(titles: titles, count: 12))

    expect(page).to have_link(href: "/titles/spines", class: "spine-promo")
    expect(page).to have_css("h2", text: "The spine wall")
    expect(page).to have_text("12 spines side by side")
    expect(page).to have_css(".spine-promo__strip[aria-hidden='true'] img.spine-promo__spine[alt='']", count: 2)
  end

  it "renders nothing when there are no spines" do
    render_inline(described_class.new(titles: [], count: 0))
    expect(page).not_to have_css(".spine-promo")
  end
end
