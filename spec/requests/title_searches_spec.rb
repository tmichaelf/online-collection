require "rails_helper"

RSpec.describe "Title index search suggestions", type: :request do
  let(:frame_headers) { { "Turbo-Frame" => "title_search_results" } }

  it "answers the frame with matching titles, each linking to its page" do
    ultima = create(:title, name: "Ultima VII", release_year: 1992, platform: "MS-DOS")
    create(:title, name: "Loom")

    get title_searches_path(q: "ultima"), headers: frame_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(%(<turbo-frame id="title_search_results"), "Ultima VII", "1992 · MS-DOS", polymorphic_path(ultima))
    expect(response.body).not_to include("Loom")
    expect(response.body).to include(titles_path(q: "ultima"))
  end

  it "matches publishers and genres too, like the shelves do" do
    create(:title, name: "SimCity 2000", publisher: "Maxis")

    get title_searches_path(q: "maxis"), headers: frame_headers

    expect(response.body).to include("SimCity 2000")
  end

  it "keeps to the filters already chosen and carries them to the shelves" do
    create(:title, name: "Ultima VII", platform: "MS-DOS")
    create(:title, name: "Ultima VI", platform: "Amiga")

    get title_searches_path(q: "ultima", platform: "Amiga", sort: "newest"), headers: frame_headers

    expect(response.body).to include("Ultima VI")
    expect(response.body).not_to include("Ultima VII")
    expect(response.body).to include(CGI.escapeHTML(titles_path(platform: "Amiga", q: "ultima", sort: "newest")))
  end

  it "shows the first few and offers the rest on the shelves" do
    create_list(:title, TitleSearchesController::LIMIT + 2)

    get title_searches_path(q: "big box"), headers: frame_headers

    expect(response.body.scan("title-search__result").size).to eq(TitleSearchesController::LIMIT)
    expect(response.body).to include("See all #{TitleSearchesController::LIMIT + 2} matches")
  end

  it "says so when nothing matches" do
    get title_searches_path(q: "zork", genre: "RPG"), headers: frame_headers
    expect(response.body).to include("No titles match “zork” with those filters.")
  end

  it "answers an empty frame for an empty search" do
    create(:title, name: "Ultima VII")
    get title_searches_path(q: " "), headers: frame_headers
    expect(response.body).not_to include("Ultima VII", "title-search__panel")
  end

  it "sends a search without the frame to the filtered title index" do
    get title_searches_path(q: "ultima", genre: "RPG")
    expect(response).to redirect_to(titles_path(q: "ultima", genre: "RPG"))
  end

  context "when the Settings page hides titles without box photos" do
    let!(:hidden) { create(:title, name: "Ultima VIII") }

    before { Setting.instance.update!(title_visibility: "photographed") }

    it "leaves them out for visitors and collectors" do
      get title_searches_path(q: "ultima"), headers: frame_headers
      expect(response.body).not_to include("Ultima VIII")

      sign_in create(:user)
      get title_searches_path(q: "ultima"), headers: frame_headers
      expect(response.body).not_to include("Ultima VIII")
    end

    it "still suggests them to superadmins" do
      sign_in create(:user, :superadmin)
      get title_searches_path(q: "ultima"), headers: frame_headers
      expect(response.body).to include("Ultima VIII")
    end
  end
end
