require "rails_helper"

RSpec.describe TitleCardComponent, type: :component do
  let(:title) { build_stubbed(:title, name: "SimCity 2000", publisher: "Maxis", release_year: 1993) }

  it "shows the name, publisher and year" do
    render_inline(described_class.new(title: title))
    expect(page).to have_link("SimCity 2000")
    expect(page).to have_text("Maxis · 1993")
  end

  it "tags expansions, and only expansions" do
    render_inline(described_class.new(title: title))
    expect(page).not_to have_css(".title-card__tag")

    title.base_title_id = 1
    render_inline(described_class.new(title: title))
    expect(page).to have_css(".title-card__tag", text: "Expansion")
  end

  it "tags small boxes, unless told the shelf is all small boxes" do
    title.box_format = "small_box"
    render_inline(described_class.new(title: title))
    expect(page).to have_css(".title-card__tag", text: "Small box")

    render_inline(described_class.new(title: title, show_box_format: false))
    expect(page).not_to have_css(".title-card__tag")
  end

  it "stacks the tags of a small box expansion" do
    title.assign_attributes(box_format: "small_box", base_title_id: 1)
    render_inline(described_class.new(title: title))
    expect(page.all(".title-card__tags .title-card__tag").map(&:text)).to eq([ "Expansion", "Small box" ])
  end

  it "shows a zero-padded archive record number" do
    title.id = 42
    render_inline(described_class.new(title: title))
    expect(page).to have_css(".title-card__record", text: "No. 0042")
  end

  it "shows the condition badge when given one" do
    render_inline(described_class.new(title: title, condition: "sealed"))
    expect(page).to have_css(".badge--sealed", text: "Sealed")
  end

  describe "flip cover badge" do
    let(:photo) { -> { Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png") } }

    it "marks a box whose cover opens like a book, inside the title's link" do
      title = create(:title, front_image: photo.call, inner_left_image: photo.call)
      render_inline(described_class.new(title: title, show_flip_cover: true))

      expect(page).to have_css("a .title-card__cover .title-card__flip-cover--side svg[aria-hidden='true']")
      expect(page).to have_css(".title-card__flip-cover .visually-hidden", text: "Front cover opens in 3D")
      expect(page).not_to have_css(".title-card__flip-cover a, .title-card__flip-cover button")
    end

    it "marks a flip-up cover once both of its photos are in" do
      title = create(:title, inner_left_image: photo.call, inner_top_image: photo.call, inner_bottom_image: photo.call)
      render_inline(described_class.new(title: title, show_flip_cover: true))

      expect(page).to have_css(".title-card__flip-cover--up", text: "Flip-up cover opens in 3D")
      expect(page).to have_css(".title-card__flip-cover", count: 1)
    end

    it "leaves boxes that don't open, and cards not asked to, unmarked" do
      render_inline(described_class.new(title: create(:title), show_flip_cover: true))
      expect(page).not_to have_css(".title-card__flip-cover")

      render_inline(described_class.new(title: create(:title, inner_left_image: photo.call)))
      expect(page).not_to have_css(".title-card__flip-cover")
    end
  end
end
