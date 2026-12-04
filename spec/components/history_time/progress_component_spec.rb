require "rails_helper"

RSpec.describe HistoryTime::ProgressComponent, type: :component do
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare") }

  it "says how much of the run the signed-in collector owns, with a gauge" do
    render_inline(described_class.new(publication: publication, progress: HistoryTime::Progress.new(owned: 34, total: 120)))

    expect(page).to have_css("#progress_history_time_publication_#{publication.id}", text: "You own 34 of 120 issues. 28%")
    expect(page).to have_css("[role='progressbar'][aria-valuenow='34'][aria-valuemax='120'] .issue-progress__fill[style='width: 28%']")
  end

  it "names the collector on someone else's tracker" do
    render_inline(described_class.new(publication: publication, progress: HistoryTime::Progress.new(owned: 3, total: 9), owner: "alice"))
    expect(page).to have_text("alice owns 3 of 9 issues.")
  end

  it "celebrates a full run" do
    render_inline(described_class.new(publication: publication, progress: HistoryTime::Progress.new(owned: 9, total: 9)))
    expect(page).to have_css(".issue-progress--complete", text: "You have all 9 issues. 100%")
  end
end
