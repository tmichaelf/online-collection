require "rails_helper"

RSpec.describe HistoryTime::CopyButtonComponent, type: :component do
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare", slug: "ancient-warfare") }
  let(:issue) { create(:history_time_issue, publication: publication, volume: 17, issue_number: 6) }

  it "offers to mark an issue as owned" do
    render_inline(described_class.new(issue: issue, owned: false))

    expect(page).to have_css("#copy_button_history_time_issue_#{issue.id} form[action='/history-time/ancient-warfare/xvii-6/copy'][method='post']")
    expect(page).not_to have_css("input[name='_method']", visible: false)
    expect(page).to have_css("button[aria-label='Add Ancient Warfare XVII.6 to my magazines']", text: "I own this issue")
  end

  it "offers to take an owned issue off again" do
    render_inline(described_class.new(issue: issue, owned: true))

    expect(page).to have_css("input[name='_method'][value='delete']", visible: false)
    expect(page).to have_css("button.copy-button__button--owned[aria-label='Remove Ancient Warfare XVII.6 from my magazines']", text: "In my magazines")
  end
end
