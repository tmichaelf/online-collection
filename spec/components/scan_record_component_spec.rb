require "rails_helper"

RSpec.describe ScanRecordComponent, type: :component do
  it "logs each scan and the measured box size, and names the sides still to scan" do
    title = create(:title, box_width_mm: 235, box_height_mm: 290, box_depth_mm: 70,
      front_image: Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png"))
    title.front_image.analyze

    render_inline(described_class.new(title: title))

    expect(page).to have_text("235 × 290 × 70 mm")
    expect(page).to have_css("tbody tr", count: 1)
    expect(page).to have_css("tbody th", text: "Front")
    expect(page).to have_css("td", text: "460 × 580")
    expect(page).to have_css("td", text: "51 ppi")
    expect(page).to have_css("td", text: /PNG, [\d.]+ (Bytes|KB)/)
    expect(page).to have_css("a.scan-record__download[download='front.png'][href*='disposition=attachment']", count: 1)
    expect(page).to have_css("a[aria-label^='Download front master file (PNG']")
    expect(page).to have_text("Not scanned yet: back, top, bottom, left side, and right side.")
  end

  it "renders nothing without scans" do
    render_inline(described_class.new(title: build(:title)))
    expect(page).not_to have_css(".scan-record")
  end
end
