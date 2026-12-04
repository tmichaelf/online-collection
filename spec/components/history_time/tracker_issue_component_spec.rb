require "rails_helper"

RSpec.describe HistoryTime::TrackerIssueComponent, type: :component do
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare", slug: "ancient-warfare") }
  let(:issue) { create(:history_time_issue, publication: publication, volume: 17, issue_number: 6, theme: "Hannibal") }

  it "links a visitor to the issue, lit when owned" do
    render_inline(described_class.new(issue: issue, publication: publication, owned: true, editable: false))

    expect(page).to have_css("li.tracker-issue--owned#tracker_history_time_issue_#{issue.id} a[href='/history-time/ancient-warfare/xvii-6'][title='Hannibal']", text: "XVII.6")
    expect(page).to have_css("a[aria-label='Ancient Warfare XVII.6: owned']")
  end

  it "is a toggle on the collector's own tracker" do
    render_inline(described_class.new(issue: issue, publication: publication, owned: false, editable: true))

    expect(page).not_to have_css(".tracker-issue--owned")
    expect(page).to have_css("form[action='/history-time/ancient-warfare/xvii-6/copy'] button[aria-pressed='false'][aria-label='Ancient Warfare XVII.6: missing']", text: "XVII.6")

    render_inline(described_class.new(issue: issue, publication: publication, owned: true, editable: true))
    expect(page).to have_css("input[name='_method'][value='delete']", visible: false)
    expect(page).to have_css("button[aria-pressed='true']")
  end
end
