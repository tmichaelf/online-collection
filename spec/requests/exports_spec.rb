require "rails_helper"

RSpec.describe "Collection exports", type: :request do
  let(:alice) { create(:user, username: "alice") }
  let(:bob) { create(:user, username: "bob") }

  before do
    create(:collection_item, user: alice, title: create(:title, name: "Darklands"))
    create(:collection_item, user: bob, title: create(:title, name: "Bob's Game"))
  end

  it "downloads the signed-in collector's own collection as a CSV file" do
    sign_in alice

    get export_path("titles", format: :csv)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.headers["Content-Disposition"]).to include("attachment", "alice-titles-")
    expect(response.body).to include("Darklands")
    expect(response.body).not_to include("Bob's Game")
  end

  it "serves each kind of thing a collector keeps" do
    sign_in alice

    %w[ titles computers magazines wantlist ].each do |kind|
      get export_path(kind, format: :csv)
      expect(response).to have_http_status(:ok)
    end
  end

  it "has no way to export another collector's collection" do
    sign_in alice

    get export_path("titles", format: :csv), params: { username: "bob", user_id: bob.id }

    expect(response.body).not_to include("Bob's Game")
  end

  it "asks visitors to sign in" do
    get export_path("titles", format: :csv)

    expect(response.body).not_to include("Darklands")
    expect(response).to have_http_status(:unauthorized).or redirect_to(new_user_session_path)
  end

  it "doesn't route unknown kinds" do
    sign_in alice

    get "/exports/users.csv"

    expect(response).to have_http_status(:not_found)
  end

  it "links each download from the account page" do
    sign_in alice

    get edit_user_registration_path

    %w[ titles computers magazines wantlist ].each do |kind|
      expect(response.body).to include(export_path(kind, format: :csv))
    end
  end

  it "offers the download on the collector's own collection page only" do
    sign_in alice

    get collector_path(alice)
    expect(response.body).to include(export_path("titles", format: :csv))

    get collector_path(bob)
    expect(response.body).not_to include(export_path("titles", format: :csv))
  end
end
