require "rails_helper"

RSpec.describe Admin::TitlePhotosComponent, type: :component do
  def render_for(title)
    with_request_url "/admin/titles/new" do
      vc_test_controller.view_context.form_with(model: [ :admin, title ]) do |form|
        render_inline(described_class.new(form: form))
      end
    end
  end

  it "puts the bulk upload above a tab for the box sides and each kind of cover" do
    render_for(build(:title))

    expect(page).to have_css("fieldset#title-photos legend", text: "Photos")
    expect(page).to have_css("fieldset#title-photos .bulk-face-upload + [role=tablist]")
    expect(page.all("[role=tab]").map { |tab| tab.text.squish }).to eq([ "Box photos 0/6", "Opening cover 0/2", "Flip-up cover 0/2" ])
    expect(page).to have_css("#title-box-photos[role=tabpanel]:not([hidden])")
    expect(page).to have_css("#title-side-cover[role=tabpanel][hidden]", visible: :all)
    expect(page).to have_css("#title-flip-up-cover[role=tabpanel][hidden]", visible: :all)
  end

  it "keeps every photo slot in the form, hidden tabs included" do
    render_for(build(:title))

    Title::SCANNED_FACES.each do |face|
      expect(page).to have_css("[data-face='#{face}'] input[type=file]", visible: :all)
    end
  end

  it "counts the photos each tab already has" do
    png = -> { Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png") }
    render_for(create(:title, front_image: png.call, back_image: png.call, inner_left_image: png.call))

    expect(page.all("[role=tab]").map { |tab| tab.text.squish }).to eq([ "Box photos 2/6", "Opening cover 1/2", "Flip-up cover 0/2" ])
  end

  it "opens on the tab holding a photo that stopped the save" do
    title = build(:title)
    title.errors.add(:inner_top_image, "must be a JPEG, PNG, WebP or TIFF image")
    render_for(title)

    expect(page).to have_css("#title-photos[data-tabs-default-value='title-flip-up-cover']")
    expect(page).to have_css("#title-flip-up-cover-tab[aria-selected=true]")
    expect(page).to have_css("#title-box-photos[hidden]", visible: :all)
  end
end
