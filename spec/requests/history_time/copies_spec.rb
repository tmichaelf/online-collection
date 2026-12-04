require "rails_helper"

RSpec.describe "History Time copies", type: :request do
  let(:collector) { create(:user) }
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare") }
  let(:issue) { create(:history_time_issue, publication: publication, volume: 17, issue_number: 6) }
  let(:path) { history_time_publication_issue_copy_path(publication, issue) }

  before { sign_in collector }

  it "adds an issue to the collector's magazines and goes back to the issue" do
    expect { post path }.to change { collector.history_time_copies.count }.by(1)

    expect(response).to redirect_to(history_time_publication_issue_path(publication, issue))
    expect(flash[:notice]).to eq("Added Ancient Warfare XVII.6 to your magazines.")
  end

  it "doesn't mind an issue that's already owned" do
    create(:history_time_copy, user: collector, issue: issue)
    expect { post path }.not_to change(HistoryTime::Copy, :count)
  end

  it "takes an issue off the collector's magazines" do
    create(:history_time_copy, user: collector, issue: issue)

    expect { delete path }.to change { collector.history_time_copies.count }.by(-1)
    expect(flash[:notice]).to eq("Removed Ancient Warfare XVII.6 from your magazines.")
  end

  it "is not found for an issue the collector doesn't own" do
    delete path
    expect(response).to have_http_status(:not_found)
  end

  it "relights the issue and the publication's progress in place for Turbo" do
    create(:history_time_issue, publication: publication)

    post path, as: :turbo_stream

    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    stream = Nokogiri::HTML(response.body)
    expect(stream.css("turbo-stream[action='replace']").map { |s| s["target"] }).to contain_exactly(
      "copy_button_history_time_issue_#{issue.id}", "tracker_history_time_issue_#{issue.id}", "progress_history_time_publication_#{publication.id}"
    )
    expect(response.body).to include("In my magazines", "tracker-issue--owned", "You own 1 of 2 issues.")

    delete path, as: :turbo_stream
    expect(response.body).to include("I own this issue", "You own 0 of 2 issues.")
    expect(response.body).not_to include("tracker-issue--owned")
  end
end
