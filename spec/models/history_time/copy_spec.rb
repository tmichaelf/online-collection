require "rails_helper"

RSpec.describe HistoryTime::Copy do
  it "holds each issue once per collector" do
    copy = create(:history_time_copy)
    duplicate = build(:history_time_copy, user: copy.user, issue: copy.issue)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:issue_id]).to include("is already in this collection")
    expect(build(:history_time_copy, issue: copy.issue)).to be_valid
  end

  it "goes when its issue goes" do
    copy = create(:history_time_copy)
    expect { copy.issue.destroy }.to change(described_class, :count).by(-1)
  end
end
