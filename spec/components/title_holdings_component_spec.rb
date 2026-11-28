require "rails_helper"

RSpec.describe TitleHoldingsComponent, type: :component do
  it "lists collectors holding the title with the condition of their copy, but not their notes" do
    title = create(:title)
    create(:collection_item, title: title, user: create(:user, username: "zoe"), condition: "sealed", notes: "Shrink torn")
    create(:collection_item, title: title, user: create(:user, username: "michael"), condition: "box_only")

    render_inline(described_class.new(title: title))

    expect(page).to have_css("li:first-child a[href='/collectors/michael']", text: "michael")
    expect(page).to have_css("li:last-child .badge--sealed")
    expect(page).not_to have_text("Shrink torn")
  end

  it "renders nothing when nobody holds the title" do
    render_inline(described_class.new(title: create(:title)))
    expect(page).not_to have_css("ul")
  end
end
