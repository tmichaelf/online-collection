require "rails_helper"

RSpec.describe "Admin metadata refreshes", type: :request do
  let(:title) { create(:title, name: "Doom", release_year: 1993, publisher: "id Software", edition: "Shareware") }
  let(:doom) do
    GameMetadata::Game.new(id: "igdb-673", source: "IGDB", name: "Doom", release_year: 1993, publisher: "GT Interactive",
      themes: [ "Action" ], url: "https://www.igdb.com/games/doom", igdb_url: "https://www.igdb.com/games/doom")
  end

  it "is closed to collectors who aren't admins" do
    sign_in_as create(:user)
    get new_admin_title_metadata_refresh_path(title)
    expect(response).to redirect_to(root_path)

    post admin_title_metadata_refresh_path(title), params: { game_id: "igdb-673", fields: %w[ themes ] }
    expect(title.reload.themes).to be_nil
  end

  context "as an admin" do
    before { sign_in_as create(:user, :admin) }

    it "links to the refresh from the title's edit page and the titles list" do
      get edit_admin_title_path(title)
      expect(response.body).to include("Refresh metadata", new_admin_title_metadata_refresh_path(title))

      get admin_titles_path
      expect(response.body).to include(new_admin_title_metadata_refresh_path(title))
    end

    it "shows what would change and saves the fields ticked" do
      allow(GameMetadata).to receive(:search).with("Doom").and_return([ doom ])
      allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom)

      get new_admin_title_metadata_refresh_path(title)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Matched <strong>Doom</strong> (1993)", "GT Interactive", "id Software", %(value="themes"), %(value="igdb-673"))

      post admin_title_metadata_refresh_path(title), params: { game_id: "igdb-673", fields: %w[ themes igdb_url ] }

      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(flash[:notice]).to eq("Updated themes and IGDB link from IGDB.")
      expect(title.reload).to have_attributes(themes: "Action", igdb_url: "https://www.igdb.com/games/doom", publisher: "id Software", edition: "Shareware")
    end

    it "asks which game it is when the search isn't certain" do
      remake = GameMetadata::Game.new(id: "igdb-7351", source: "IGDB", name: "Doom", release_year: 2016)
      allow(GameMetadata).to receive(:search).and_return([ remake, GameMetadata::Game.new(id: "igdb-9", source: "IGDB", name: "Doom 64", release_year: 1997) ])

      get new_admin_title_metadata_refresh_path(title)

      expect(response.body).to include("Which game is this?", new_admin_title_metadata_refresh_path(title, game_id: "igdb-7351"))
      expect(response.body).not_to include("Update ticked fields")
    end

    it "says when nothing was found or the databases are down" do
      allow(GameMetadata).to receive(:search).and_return([])
      get new_admin_title_metadata_refresh_path(title)
      expect(response.body).to include("No games were found for “Doom”")

      allow(GameMetadata).to receive(:search).and_raise(GameMetadata::Error)
      get new_admin_title_metadata_refresh_path(title)
      expect(response.body).to include("Couldn't reach the game databases")
    end

    it "says when everything already matches" do
      title.update!(publisher: "GT Interactive", themes: "Action", igdb_url: "https://www.igdb.com/games/doom")
      allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom)

      get new_admin_title_metadata_refresh_path(title, game_id: "igdb-673")
      expect(response.body).to include("Everything already matches IGDB")
    end
  end
end
