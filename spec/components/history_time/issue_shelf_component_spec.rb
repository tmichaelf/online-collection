require "rails_helper"

RSpec.describe HistoryTime::IssueShelfComponent, type: :component do
  let(:publication) { create(:history_time_publication, name: "Medieval World") }

  it "shows the issues under a plaque, each linking to its page" do
    issue = create(:history_time_issue, publication:, issue_number: 24, theme: "Unseen empires", upcoming: true)
    render_inline(described_class.new(label: "Issues 13–24", issues: [ issue ], publication:))

    expect(page).to have_css("h2.title-shelf__label .title-shelf__plaque", text: "Issues 13–24")
    expect(page).to have_link(href: "/history-time/medieval-world/24")
    expect(page).to have_css(".issue-card .title-card__record", text: "Issue 24")
    expect(page).to have_css(".issue-card .title-card__name", text: "Unseen empires")
    expect(page).to have_css(".issue-card__upcoming", text: "Coming soon")
  end

  it "shows a cover once one is imported, and the issue number until then" do
    with_cover = create(:history_time_issue, publication:, issue_number: 1)
    with_cover.cover.attach(io: file_fixture("front.png").open, filename: "cover.png", content_type: "image/png")
    render_inline(described_class.new(label: "Issues 1–2", issues: [ with_cover, create(:history_time_issue, publication:, issue_number: 2) ], publication:))

    expect(page).to have_css("img.issue-cover[alt='Cover of Medieval World 1']")
    expect(page).to have_css(".box-cover--placeholder.issue-cover", text: "2")
  end

  it "renders nothing without issues" do
    render_inline(described_class.new(label: "Volume I", issues: [], publication:))
    expect(page).not_to have_css("section")
  end
end
