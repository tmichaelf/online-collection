require "rails_helper"

RSpec.describe Admin::TodoListComponent, type: :component do
  def counts(**overrides)
    Title::NEEDS.index_with(0).merge(overrides.transform_keys(&:to_s))
  end

  it "links each task with work left to the titles that need it" do
    render_inline(described_class.new(need_counts: counts(photos: 3, front: 1, back: 3, measurements: 2, genre: 1, description: 4)))

    expect(page).to have_link("Photograph boxes", href: "/admin/titles?q%5Bneeding%5D=photos")
    expect(page).to have_text("3 titles")
    expect(page).to have_link("Front", href: "/admin/titles?q%5Bneeding%5D=front")
    expect(page).to have_link("Back", href: "/admin/titles?q%5Bneeding%5D=back")
    expect(page).not_to have_link("Left side")
    expect(page).to have_link("Measure boxes", href: "/admin/titles?q%5Bneeding%5D=measurements")
    expect(page).to have_text("Fill in details")
    expect(page).to have_text("5 gaps")
    expect(page).to have_link("Genre", href: "/admin/titles?q%5Bneeding%5D=genre")
    expect(page).not_to have_text("Add reference links")
    expect(page).not_to have_text("Follow up on admin notes")
  end

  it "links to titles with admin notes" do
    render_inline(described_class.new(need_counts: counts(notes: 2)))
    expect(page).to have_link("Follow up on admin notes", href: "/admin/titles?q%5Bneeding%5D=notes")
    expect(page).to have_text("2 titles")
  end

  it "links to flip-up covers that are missing a photo" do
    render_inline(described_class.new(need_counts: counts(flip_up_cover: 1)))
    expect(page).to have_link("Finish flip-up covers", href: "/admin/titles?q%5Bneeding%5D=flip_up_cover")
    expect(page).to have_text("1 title")
  end

  it "says when there is nothing left to do" do
    render_inline(described_class.new(need_counts: counts))
    expect(page).to have_text("Nothing to do")
  end

  it "asks for PriceCharting links only when prices can be fetched" do
    render_inline(described_class.new(need_counts: counts(pricecharting: 4)))
    expect(page).not_to have_text("Link games on PriceCharting")

    with_scrappa_key
    render_inline(described_class.new(need_counts: counts(pricecharting: 4)))
    expect(page).to have_link("Link games on PriceCharting", href: "/admin/titles?q%5Bneeding%5D=pricecharting")
  end
end
