require "rails_helper"

RSpec.describe BoxFormatTabsComponent, type: :component do
  it "links each format's shelves with its count, keeping the filters and marking the current one" do
    render_inline(described_class.new(current: "small_box", counts: { "big_box" => 120, "small_box" => 4 }, filters: { "q" => "ultima", "box_format" => "small_box" }))

    expect(page).to have_link("Big boxes 120", href: "/titles?q=ultima")
    expect(page).to have_link("Small boxes 4", href: "/titles?box_format=small_box&q=ultima")
    expect(page).to have_css("a[aria-current='page']", text: "Small boxes")
  end
end
