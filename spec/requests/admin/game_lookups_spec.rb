require "rails_helper"

RSpec.describe "Admin game lookups", type: :request do
  let(:doom) do
    GameMetadata::Game.new(id: "wikidata-Q513867", source: "Wikidata", name: "Doom", release_year: 1993, hint: "1993 video game",
      publisher: "id Software", developer: "id Software", platform: "MS-DOS", url: "https://en.wikipedia.org/wiki/Doom")
  end

  it "is closed to collectors who aren't superadmins" do
    sign_in create(:user)
    get admin_game_lookups_path(q: "Doom")
    expect(response).to redirect_to(root_path)
  end

  context "as a superadmin" do
    before { sign_in create(:user, :superadmin) }

    it "lists matching games as options" do
      allow(GameMetadata).to receive(:search).with("Doom").and_return([ doom ])

      get admin_game_lookups_path(q: "Doom")

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("<html")
      expect(response.body).to include(%(role="option"), "Doom", "1993 video game", %(data-url="#{admin_game_lookup_path("wikidata-Q513867", format: :json)}"), "From Wikidata")
    end

    it "shows IGDB box covers beside the matches that have one" do
      tentacle = GameMetadata::Game.new(id: "igdb-1043", source: "IGDB", name: "Day of the Tentacle",
        cover_url: "https://images.igdb.com/igdb/image/upload/t_cover_small_2x/co1abc.jpg")
      allow(GameMetadata).to receive(:search).with("Day").and_return([ tentacle, doom ])

      get admin_game_lookups_path(q: "Day")

      page = Nokogiri::HTML(response.body)
      expect(page.css(".title-lookup__option--covers").size).to eq(2)
      expect(page.css(".title-lookup__cover img").map { |img| img["src"] }).to eq([ tentacle.cover_url ])
    end

    it "leaves the cover column out when no match has a cover" do
      allow(GameMetadata).to receive(:search).with("Doom").and_return([ doom ])
      get admin_game_lookups_path(q: "Doom")
      expect(response.body).not_to include("title-lookup__cover")
    end

    it "says when nothing matches" do
      allow(GameMetadata).to receive(:search).and_return([])
      get admin_game_lookups_path(q: "Zzyzx")
      expect(response.body).to include("No games found for “Zzyzx”.", "fill in the rest by hand")
    end

    it "says when the game databases can't be reached" do
      allow(GameMetadata).to receive(:search).and_raise(GameMetadata::Error)
      get admin_game_lookups_path(q: "Doom")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Couldn't reach the game databases")
    end

    it "returns a game's details as title attributes" do
      allow(GameMetadata).to receive(:find).with("wikidata-Q513867").and_return(doom)

      get admin_game_lookup_path("wikidata-Q513867"), as: :json

      expect(response.parsed_body).to eq(
        "source" => "Wikidata", "url" => "https://en.wikipedia.org/wiki/Doom",
        "attributes" => { "name" => "Doom", "publisher" => "id Software", "developer" => "id Software", "release_year" => 1993, "platform" => "MS-DOS" }
      )
    end

    it "explains when a game can't be loaded" do
      allow(GameMetadata).to receive(:find).and_raise(GameMetadata::NotFound)
      get admin_game_lookup_path("igdb-1"), as: :json
      expect(response).to have_http_status(:not_found)

      allow(GameMetadata).to receive(:find).and_raise(GameMetadata::Error)
      get admin_game_lookup_path("igdb-1"), as: :json
      expect(response).to have_http_status(:bad_gateway)
      expect(response.parsed_body["error"]).to include("fill in the details by hand")
    end

    it "puts the typeahead on the new title form only" do
      get new_admin_title_path
      expect(response.body).to include(%(data-controller="title-lookup"), %(role="combobox"), "Add IGDB keys")

      get edit_admin_title_path(create(:title))
      expect(response.body).not_to include("title-lookup")
    end
  end
end
