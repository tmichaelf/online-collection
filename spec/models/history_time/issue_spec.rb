require "rails_helper"

RSpec.describe HistoryTime::Issue do
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare") }
  let!(:first) { create(:history_time_issue, publication:, volume: 1, issue_number: 1) }
  let!(:second) { create(:history_time_issue, publication:, volume: 1, issue_number: 2) }
  let!(:later_volume) { create(:history_time_issue, publication:, volume: 2, issue_number: 1) }
  let!(:plain) { create(:history_time_issue, publication:, issue_number: 101) }
  let!(:newest) { create(:history_time_issue, publication:, issue_number: 102) }

  it "puts plainly numbered issues after the ones numbered by volume" do
    expect(publication.issues.oldest_first).to eq([ first, second, later_volume, plain, newest ])
    expect(publication.issues.newest_first).to eq([ newest, plain, later_volume, second, first ])
  end

  it "shelves issues by volume, then in runs of twelve" do
    shelves = described_class.shelve(publication.issues.newest_first)

    expect(shelves.map(&:first)).to eq([ "Issues 101–102", "Volume II", "Volume I" ])
    expect(shelves.last.last).to eq([ second, first ])
  end

  it "puts issue 0 first, on the shelf with issues 1 to 12" do
    ancient_history = create(:history_time_publication, name: "Ancient History")
    issues = [ 0, 1, 12, 13 ].map { |number| create(:history_time_issue, publication: ancient_history, issue_number: number) }

    expect(ancient_history.issues.oldest_first).to eq(issues)
    expect(described_class.shelve(ancient_history.issues.newest_first).map(&:first)).to eq([ "Issue 13", "Issues 0–12" ])
    expect(issues.second.previous_issue).to eq(issues.first)
  end

  it "knows the issues either side" do
    expect(later_volume.previous_issue).to eq(second)
    expect(later_volume.next_issue).to eq(plain)
    expect(first.previous_issue).to be_nil
    expect(newest.next_issue).to be_nil
  end

  it "uses the theme as its headline when there is one" do
    expect(first.headline).to eq("Ancient Warfare I.1")
    first.theme = "Agricola"
    expect(first.headline).to eq("Agricola")
  end

  it "is found by its number in links" do
    expect(later_volume.to_param).to eq("ii-1")
  end
end
