require "rails_helper"

RSpec.describe BoxFacesComponent, type: :component do
  it "shows each attached face with its label" do
    title = create(:title, front_image: Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png"),
                           right_image: Rack::Test::UploadedFile.new(file_fixture("side.png"), "image/png"))
    render_inline(described_class.new(title: title))
    expect(page).to have_css("figcaption", text: "Front")
    expect(page).to have_css("figcaption", text: "Right side")
    expect(page).to have_css("figure", count: 2)
  end

  it "shows the inside of a flip-open cover after the sides" do
    photo = -> { Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png") }
    title = create(:title, front_image: photo.call, inner_left_image: photo.call, inner_right_image: photo.call)
    render_inline(described_class.new(title: title))
    expect(page.all("figcaption").map(&:text)).to eq([ "Front", "Inner left", "Inner right" ])
  end

  it "renders nothing without photos" do
    render_inline(described_class.new(title: build(:title)))
    expect(page).not_to have_css(".box-faces")
  end
end
