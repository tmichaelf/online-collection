require "rails_helper"

RSpec.describe Admin::TodoListComponent, type: :component do
  def counts(**overrides)
    Title::NEEDS.index_with(0).merge(overrides.transform_keys(&:to_s))
  end

  it "links each task with work left to the titles that need it" do
    render_inline(described_class.new(need_counts: counts(photos: 3, front: 1, back: 3, measurements: 2, genre: 1, description: 4)))

    expect(page).to have_link("Photograph boxes", href: "/admin/titles?needs=photos")
    expect(page).to have_text("3 titles")
    expect(page).to have_link("Front", href: "/admin/titles?needs=front")
    expect(page).to have_link("Back", href: "/admin/titles?needs=back")
    expect(page).not_to have_link("Left side")
    expect(page).to have_link("Measure boxes", href: "/admin/titles?needs=measurements")
    expect(page).to have_text("Fill in details")
    expect(page).to have_text("5 gaps")
    expect(page).to have_link("Genre", href: "/admin/titles?needs=genre")
    expect(page).not_to have_text("Add reference links")
    expect(page).not_to have_text("Follow up on admin notes")
  end

  it "links to titles with admin notes" do
    render_inline(described_class.new(need_counts: counts(notes: 2)))
    expect(page).to have_link("Follow up on admin notes", href: "/admin/titles?needs=notes")
    expect(page).to have_text("2 titles")
  end

  it "says when there is nothing left to do" do
    render_inline(described_class.new(need_counts: counts))
    expect(page).to have_text("Nothing to do")
  end
end
