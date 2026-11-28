require "rails_helper"

RSpec.describe TitleInfoComponent, type: :component do
  it "shows the details first, with the box photos behind a second tab" do
    title = create(:title, engine: "RealSpace", front_image: Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png"))

    render_inline(described_class.new(title: title))

    expect(page).to have_css("[role=tab][aria-selected=true][href='#details']", text: "Details")
    expect(page).to have_css("[role=tab][aria-selected=false][href='#box-photos']", text: /Box photos\s+1/)
    expect(page).to have_css("#details[role=tabpanel] .title-facts")
    expect(page).to have_css("#details", text: "RealSpace")
    expect(page).to have_css("#box-photos[role=tabpanel] .box-faces")
  end

  it "has no tabs without box photos" do
    render_inline(described_class.new(title: build_stubbed(:title)))

    expect(page).not_to have_css("[role=tablist]")
    expect(page).not_to have_css("#box-photos")
    expect(page).to have_css("#details .title-facts")
  end
end
