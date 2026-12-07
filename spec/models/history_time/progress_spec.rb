require "rails_helper"

RSpec.describe HistoryTime::Progress do
  let(:collector) { create(:user) }
  let(:warfare) { create(:history_time_publication, name: "Ancient Warfare") }
  let(:world) { create(:history_time_publication, name: "Medieval World") }

  it "counts the collector's copies against each publication's issues" do
    warfare_issues = create_list(:history_time_issue, 4, publication: warfare)
    world_issue = create(:history_time_issue, publication: world)
    create(:history_time_copy, user: collector, issue: warfare_issues.first)
    create(:history_time_copy, user: collector, issue: world_issue)
    create(:history_time_copy, issue: warfare_issues.last)

    progress = described_class.by_publication(collector, [ warfare, world ])

    expect(progress[warfare.id]).to have_attributes(owned: 1, total: 4, percent: 25, missing: 3, complete?: false)
    expect(progress[world.id]).to have_attributes(owned: 1, total: 1, percent: 100, complete?: true)
  end

  it "rounds down so a run is only 100% once complete" do
    expect(described_class.new(owned: 199, total: 200).percent).to eq(99)
  end

  it "is empty, not complete, for a publication without issues or a visitor" do
    expect(described_class.for(collector, warfare)).to have_attributes(owned: 0, total: 0, percent: 0, complete?: false)
    create(:history_time_issue, publication: warfare)
    expect(described_class.for(nil, warfare)).to have_attributes(owned: 0, total: 1)
  end
end
