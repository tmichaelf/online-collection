require "rails_helper"

RSpec.describe AdminNotesComponent, type: :component do
  let(:title) { create(:title, admin_notes: "<div>Rescan <em>bottom</em></div>") }

  it "shows the notes to a superadmin with a link to edit them" do
    render_inline(described_class.new(title: title, user: build(:user, :superadmin)))

    expect(page).to have_css(".admin-notes h2", text: "Admin notes")
    expect(page).to have_css(".admin-notes__body em", text: "bottom")
    expect(page).to have_link("Edit notes", href: "/admin/titles/#{title.id}/edit#admin-notes")
  end

  it "renders nothing for visitors and collectors" do
    expect(render_inline(described_class.new(title: title, user: nil)).to_html).to be_blank
    expect(render_inline(described_class.new(title: title, user: build(:user))).to_html).to be_blank
  end

  it "renders nothing when there are no notes" do
    expect(render_inline(described_class.new(title: create(:title), user: build(:user, :superadmin))).to_html).to be_blank
  end
end
