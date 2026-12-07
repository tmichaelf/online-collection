require "rails_helper"

RSpec.describe Admin::BulkFaceUploadComponent, type: :component do
  before { render_inline(described_class.new) }

  it "offers a folder picker and a multi-file picker that aren't submitted with the form" do
    expect(page).to have_css("[data-controller='bulk-face-upload']")
    expect(page).to have_css("label", text: "Choose folder")
    expect(page).to have_css("input[type=file][webkitdirectory][multiple]:not([name])", visible: :all)
    expect(page).to have_css("label", text: "Choose photos")
    expect(page).to have_css("input[type=file][multiple][accept*='image/tiff']:not([webkitdirectory]):not([name])", visible: :all)
  end

  it "explains the naming with every photo slot" do
    Title::SCANNED_FACES.each do |face|
      expect(page).to have_css(".bulk-face-upload__help code", text: /\A#{face}\z/)
    end
    expect(page).to have_css("[data-bulk-face-upload-faces-value='#{Title::SCANNED_FACES.join(",")}']")
  end

  it "has a Save button that submits the title form" do
    expect(page).to have_css("button[type=submit][data-bulk-face-upload-target='save']", text: "Save")
  end
end
