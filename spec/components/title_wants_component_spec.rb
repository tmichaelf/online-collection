require "rails_helper"

RSpec.describe TitleWantsComponent, type: :component do
  it "lists collectors wanting the title, linked to their wantlists" do
    title = create(:title)
    create(:want, title: title, user: create(:user, username: "zoe"))
    create(:want, title: title, user: create(:user, username: "michael"))

    render_inline(described_class.new(title: title))

    expect(page).to have_css("li:first-child a[href='/collectors/michael/wantlist']", text: "michael")
    expect(page).to have_css("li:last-child a", text: "zoe")
  end

  it "renders nothing when nobody wants the title" do
    render_inline(described_class.new(title: create(:title)))
    expect(page).not_to have_css("ul")
  end
end
