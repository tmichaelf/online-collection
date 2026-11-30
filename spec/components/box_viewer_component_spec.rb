require "rails_helper"

RSpec.describe BoxViewerComponent, type: :component do
  def upload(name)
    Rack::Test::UploadedFile.new(file_fixture(name), "image/png")
  end

  it "passes the box photos and dimensions to the viewer" do
    title = create(:title, name: "Loom", front_image: upload("front.png"), left_image: upload("side.png"), box_width_mm: 230, box_height_mm: 290, box_depth_mm: 60)
    render_inline(described_class.new(title: title))

    viewer = page.find("[data-controller='box-viewer']")
    textures = JSON.parse(viewer["data-box-viewer-textures-value"])
    expect(textures.keys).to eq(%w[ front left ])
    expect(textures.values).to all(include("/rails/active_storage/representations/"))
    detail_textures = JSON.parse(viewer["data-box-viewer-detail-textures-value"])
    expect(detail_textures.keys).to eq(%w[ front left ])
    expect(detail_textures.values).not_to include(*textures.values)
    expect(JSON.parse(viewer["data-box-viewer-dimensions-value"])).to eq("width" => 230, "height" => 290, "depth" => 60)
  end

  it "shows the front photo until the 3D view loads" do
    title = create(:title, name: "Loom", front_image: upload("front.png"))
    render_inline(described_class.new(title: title))
    expect(page).to have_css("img.box-cover[alt='Front of the Loom box']")
    expect(page).to have_css(".box-viewer__toolbar[hidden]", visible: :all)
  end

  it "offers a button for each side" do
    title = create(:title, front_image: upload("front.png"))
    render_inline(described_class.new(title: title))
    %w[ Front Back Left\ side Right\ side Top Bottom Reset Strafe Spin Full\ screen ].each do |label|
      expect(page).to have_button(label, visible: :all)
    end
  end

  it "offers a strafe toggle that starts off" do
    title = create(:title, front_image: upload("front.png"))
    render_inline(described_class.new(title: title))
    expect(page).to have_css("button[data-action='box-viewer#toggleStrafe'][aria-pressed='false']", text: "Strafe", visible: :all)
  end

  it "opens the front cover when the inside has been photographed" do
    title = create(:title, front_image: upload("front.png"), inner_left_image: upload("front.png"), inner_right_image: upload("front.png"))
    render_inline(described_class.new(title: title))

    viewer = page.find("[data-controller='box-viewer']")
    expect(viewer["data-box-viewer-flip-cover-value"]).to eq("side")
    expect(JSON.parse(viewer["data-box-viewer-textures-value"]).keys).to eq(%w[ front inner_left inner_right ])
    expect(JSON.parse(viewer["data-box-viewer-detail-textures-value"]).keys).to eq(%w[ front inner_left inner_right ])
    expect(page).to have_css("button[data-action='box-viewer#toggleCover'][aria-pressed='false']", text: "Open cover", visible: :all)
    expect(page).to have_css(".box-viewer__stage button.box-viewer__cover-icon[aria-label='Open cover'][hidden]", visible: :all)
  end

  it "lifts the front cover once both photos of a flip-up cover are in" do
    title = create(:title, front_image: upload("front.png"), inner_left_image: upload("front.png"),
      inner_top_image: upload("front.png"), inner_bottom_image: upload("front.png"))
    render_inline(described_class.new(title: title))

    viewer = page.find("[data-controller='box-viewer']")
    expect(viewer["data-box-viewer-flip-cover-value"]).to eq("up")
    expect(JSON.parse(viewer["data-box-viewer-textures-value"]).keys).to eq(%w[ front inner_top inner_bottom ])
    expect(page).to have_css("button[data-action='box-viewer#toggleCover'][title='Lift the front cover to see inside (O)']", text: "Open cover", visible: :all)
    expect(page).to have_css(".box-viewer__cover-icon--up", visible: :all)
  end

  it "leaves the cover shut while a flip-up cover has only one photo" do
    title = create(:title, front_image: upload("front.png"), inner_top_image: upload("front.png"))
    render_inline(described_class.new(title: title))

    viewer = page.find("[data-controller='box-viewer']")
    expect(viewer["data-box-viewer-flip-cover-value"]).to eq("")
    expect(JSON.parse(viewer["data-box-viewer-textures-value"]).keys).to eq(%w[ front ])
    expect(page).not_to have_button("Open cover", visible: :all)
  end

  it "has no cover button for boxes that don't open" do
    title = create(:title, front_image: upload("front.png"))
    render_inline(described_class.new(title: title))

    expect(page.find("[data-controller='box-viewer']")["data-box-viewer-flip-cover-value"]).to eq("")
    expect(page).not_to have_button("Open cover", visible: :all)
    expect(page).not_to have_css(".box-viewer__cover-icon", visible: :all)
  end

  it "renders nothing without a front photo" do
    render_inline(described_class.new(title: build(:title)))
    expect(page).not_to have_css(".box-viewer")
  end
end
