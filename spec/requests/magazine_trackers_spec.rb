require "rails_helper"

RSpec.describe "Magazine trackers", type: :request do
  let(:collector) { create(:user, username: "michael") }
  let(:publication) { create(:history_time_publication, name: "Ancient Warfare") }
  let!(:owned) { create(:history_time_issue, publication: publication, volume: 17, issue_number: 1) }
  let!(:missing) { create(:history_time_issue, publication: publication, volume: 17, issue_number: 2) }
  let!(:later) { create(:history_time_issue, publication: publication, volume: nil, issue_number: 109) }

  before { create(:history_time_copy, user: collector, issue: owned) }

  def tiles
    Nokogiri::HTML(response.body).css(".tracker-issue")
  end

  it "shows visitors every issue, oldest first, lit where the collector owns it" do
    get collector_magazines_path(collector)

    expect(response).to have_http_status(:ok)
    expect(tiles.map(&:text).map(&:strip)).to eq([ "XVII.1", "XVII.2", "109" ])
    expect(tiles.map { |tile| tile["class"].include?("tracker-issue--owned") }).to eq([ true, false, false ])
    expect(response.body).to include("michael owns 1 of 3 issues.", "Volume XVII", "Issue 109")
    expect(tiles.first.at_css("a")["href"]).to eq(history_time_publication_issue_path(publication, owned))
    expect(tiles.css("button, form")).to be_empty
  end

  it "makes every issue a toggle on the collector's own tracker" do
    sign_in collector
    get collector_magazines_path(collector)

    expect(response.body).to include("You own 1 of 3 issues.")
    expect(tiles.first.at_css("button[aria-pressed='true']")).to be_present
    expect(tiles.first.at_css("input[name='_method'][value='delete']")).to be_present
    expect(tiles[1].at_css("button[aria-pressed='false']")).to be_present
    expect(tiles[1].at_css("form")["action"]).to eq(history_time_publication_issue_copy_path(publication, missing))
  end

  it "filters to missing or owned issues" do
    get collector_magazines_path(collector, show: "missing")
    expect(response.body).to include("magazine-tracker--missing")

    get collector_magazines_path(collector, show: "nonsense")
    expect(response.body).to include("magazine-tracker--all")
  end

  it "adds a Magazines tab to the collector's pages" do
    get collector_path(collector)
    expect(response.body).to include("Magazines")
  end
end
