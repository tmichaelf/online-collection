require "rails_helper"

RSpec.describe Title::Change, versioning: true do
  let(:admin) { create(:user, :superadmin, username: "fretts") }

  it "keeps who changed which fields, and what from and to" do
    title = PaperTrail.request(whodunnit: admin.id.to_s) { create(:title, name: "Doom", publisher: "id Software") }
    PaperTrail.request(whodunnit: admin.id.to_s) { title.update!(publisher: "GT Interactive", box_format: "small_box") }

    edit, added = Title::Change.wrap(title.change_log)

    expect(edit).to have_attributes(event_label: "Edited", author_name: "fretts", title_name: "Doom")
    expect(edit.fields.map { |field| [ field.label, field.from, field.to ] }).to contain_exactly(
      [ "Publisher", "id Software", "GT Interactive" ], [ "Box format", "Big box", "Small box" ]
    )
    expect(added).to be_created
    expect(added.fields.map(&:attribute)).to include("name", "publisher")
  end

  it "doesn't keep a version when only updated_at moves" do
    title = create(:title)
    expect { title.touch }.not_to change { title.versions.count }
  end

  it "names the title and source of changes made with nobody signed in, after the title is gone" do
    title = create(:title, name: "Caesar III")
    title.destroy!

    deleted = Title::Change.wrap(Title.changes_log).first
    expect(deleted).to have_attributes(event_label: "Deleted", author_name: "Console or task", title_name: "Caesar III", fields: [])
  end

  it "shows a base game by name" do
    base = create(:title, name: "Ultima VII")
    expansion = create(:title, name: "Forge of Virtue")
    expansion.update!(base_title: base)

    field = Title::Change.wrap(expansion.change_log).first.fields.sole
    expect(field).to have_attributes(label: "Base title", from: nil, to: "Ultima VII")
  end
end
