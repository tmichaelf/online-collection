require "rails_helper"

RSpec.describe SpineWallComponent, type: :component do
  def side_photo
    Rack::Test::UploadedFile.new(file_fixture("side.png"), "image/png")
  end

  it "stands each title's left side photo on the wall, linking to its title" do
    title = create(:title, name: "Ultima VII", left_image: side_photo)

    render_inline(described_class.new(titles: [ title ]))

    expect(page).to have_css("ol.spine-wall li.spine-wall__spine", count: 1)
    expect(page).to have_link(href: "/titles/#{title.id}/ultima-vii")
    expect(page).to have_css("img.spine-wall__image[alt='Ultima VII'][loading='lazy']")
  end

  it "sizes each spine from its photo so the wall doesn't jump as photos load" do
    title = create(:title, left_image: side_photo)
    title.left_image.blob.update!(metadata: { "analyzed" => true, "width" => 600, "height" => 2900 })

    render_inline(described_class.new(titles: [ title ]))

    expect(page).to have_css("img.spine-wall__image[width='66'][height='320']")
  end

  it "stands measured boxes at their real height next to a typical big box" do
    tall = create(:title, box_height_mm: 348, box_width_mm: 230, box_depth_mm: 60, left_image: side_photo)
    typical = create(:title, left_image: side_photo)

    render_inline(described_class.new(titles: [ tall, typical ]))

    expect(page).to have_css("li[style='--spine-scale: 1.2']")
    expect(page).to have_css("li[style='--spine-scale: 1']")
  end

  it "dims titles hidden from visitors" do
    title = create(:title, left_image: side_photo)
    render_inline(described_class.new(titles: [ title ], hidden_title_ids: [ title.id ]))

    expect(page).to have_css(".spine-wall__spine--hidden")
  end

  it "says so when there are no spines" do
    render_inline(described_class.new(titles: []))
    expect(page).to have_css("p.empty", text: "No left side photos yet.")
  end
end
