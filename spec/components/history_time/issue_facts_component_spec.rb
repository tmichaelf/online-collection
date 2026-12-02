require "rails_helper"

RSpec.describe HistoryTime::IssueFactsComponent, type: :component do
  it "lists the publication, number, volume and listing date" do
    publication = create(:history_time_publication, name: "Ancient Warfare")
    issue = create(:history_time_issue, publication:, volume: 17, issue_number: 6, theme: "Single combat", listed_at: Time.zone.local(2024, 12, 18))
    render_inline(described_class.new(issue:))

    expect(page).to have_link("Ancient Warfare", href: "/history-time/ancient-warfare")
    expect(page).to have_css("dd", text: "XVII.6")
    expect(page).to have_css("dt", text: "Volume")
    expect(page).to have_css("time[datetime='2024-12-18']", text: "December 18, 2024")
    expect(page).not_to have_css("dt", text: "Status")
  end
end
