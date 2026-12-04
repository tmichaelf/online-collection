require "rails_helper"

RSpec.describe "History Time", type: :request do
  let!(:publication) { create(:history_time_publication, name: "Ancient Warfare", shop_url: "https://www.karwansaraypublishers.com/collections/ancient-warfare-paper-back-issues") }
  let!(:issue) do
    create(:history_time_issue, publication:, volume: 17, issue_number: 6, theme: "Single combat in antiquity",
      summary: "Single combat still won unmatched prestige.", theme_articles: [ "Ross Cowan, 'Honorable scars'." ],
      feature_articles: [ "Pavel Vaverka, 'The Lamian War'." ], listed_at: Time.zone.local(2024, 12, 18),
      shop_url: "https://www.karwansaraypublishers.com/products/ancient-warfare-xvii-6")
  end
  let!(:next_issue) { create(:history_time_issue, publication:, issue_number: 101, upcoming: true) }

  it "lists the publications and their latest issues without signing in" do
    get history_time_publications_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Ancient Warfare", "Single combat in antiquity", "All 2 issues", "Coming soon")
  end

  it "shelves a publication's issues by volume" do
    get history_time_publication_path(publication)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Volume XVII", "Issue 101", "Issue XVII.6")
    expect(response.body.index("Issue 101")).to be < response.body.index("Issue XVII.6")
  end

  it "shows an issue with its theme, articles and the issues either side" do
    get "/history-time/ancient-warfare/xvii-6"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Single combat in antiquity", "Ancient Warfare XVII.6", "Single combat still won unmatched prestige.",
                                     "Honorable scars", "The Lamian War", "December 18, 2024", "Issue 101 →",
                                     "https://www.karwansaraypublishers.com/products/ancient-warfare-xvii-6")
  end

  it "links to History Time from the site header" do
    get root_path
    expect(response.body).to include(%(href="/history-time"))
  end

  it "returns not found for unknown publications and issues" do
    get "/history-time/nonesuch"
    expect(response).to have_http_status(:not_found)

    get "/history-time/ancient-warfare/xviii-1"
    expect(response).to have_http_status(:not_found)
  end

  describe "for a signed-in collector" do
    let(:collector) { create(:user, username: "michael") }

    before do
      create(:history_time_copy, user: collector, issue: issue)
      sign_in collector
    end

    it "shows how much of each run they own and links their tracker" do
      get history_time_publications_path
      expect(response.body).to include("You own 1 of 2 issues.", "50%", "Track the issues you own", %(href="/collectors/michael/magazines"))

      get history_time_publication_path(publication)
      expect(response.body).to include("You own 1 of 2 issues.", "/collectors/michael/magazines#history_time_publication_#{publication.id}")
    end

    it "marks their own issues on the shelves" do
      get history_time_publication_path(publication)

      cards = Nokogiri::HTML(response.body).css(".issue-card")
      expect(cards.map { |card| card.at_css(".issue-card__owned").present? }).to eq([ false, true ])
    end

    it "offers the owned toggle on an issue's page" do
      get "/history-time/ancient-warfare/xvii-6"
      expect(response.body).to include("In my magazines")

      get "/history-time/ancient-warfare/101"
      expect(response.body).to include("I own this issue")
    end
  end

  it "shows visitors no progress or toggles" do
    get history_time_publication_path(publication)
    expect(response.body).not_to include("You own", "issue-card__owned")

    get "/history-time/ancient-warfare/xvii-6"
    expect(response.body).not_to include("I own this issue")
  end
end
