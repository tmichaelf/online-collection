require "rails_helper"

RSpec.describe CollectorNotesComponent, type: :component do
  let(:title) { create(:title) }

  it "shows each collector's notes as rich text, signed with their name and condition" do
    create(:collection_item, title: title, user: create(:user, username: "zoe"), condition: "sealed",
      notes: "<div>Never opened, <em>still</em> smells of 1994</div>")
    create(:collection_item, title: title, user: create(:user, username: "michael"),
      notes: "<div>You can really start to see some mechanics from the later games take shape in this one</div>")

    render_inline(described_class.new(title: title))

    expect(page).to have_css(".collector-notes__note", count: 2)
    expect(page).to have_css(".collector-notes__note:first-child .collector-notes__body", text: "mechanics from the later games")
    expect(page).to have_css(".collector-notes__note:first-child a.collector-notes__collector[href='/collectors/michael']", text: "michael")
    expect(page).to have_css(".collector-notes__note:last-child .collector-notes__body em", text: "still")
    expect(page).to have_css(".collector-notes__note:last-child .badge--sealed")
  end

  it "leaves out collectors who haven't written anything" do
    create(:collection_item, title: title, user: create(:user, username: "quiet"))
    create(:collection_item, title: title, user: create(:user, username: "chatty"), notes: "<div>Great manual</div>")

    render_inline(described_class.new(title: title))

    expect(page).to have_css(".collector-notes__note", count: 1)
    expect(page).not_to have_text("quiet")
  end

  it "renders nothing when there are no notes" do
    create(:collection_item, title: title)
    render_inline(described_class.new(title: title))
    expect(page).not_to have_css(".collector-notes")
  end
end
