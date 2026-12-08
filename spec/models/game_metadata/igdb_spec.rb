require "rails_helper"

RSpec.describe GameMetadata::Igdb do
  it "is only available once its keys are set" do
    expect(described_class).not_to be_available

    with_igdb_keys
    expect(described_class).to be_available
  end

  context "with keys" do
    before do
      with_igdb_keys
      stub_igdb_token
    end

    it "searches computer releases and summarises each match with its cover and every credited company" do
      search = stub_igdb_games body_including: 'search "Day of the Tentacle";', games: [
        { id: 1043, name: "Day of the Tentacle", first_release_date: 740_966_400, cover: { id: 9, image_id: "co1abc" },
          platforms: [ { id: 6, name: "PC (Microsoft Windows)" }, { id: 13, name: "DOS" } ],
          involved_companies: [
            { company: { name: "LucasArts" }, publisher: true, developer: true }, { company: { name: "Activision" }, publisher: true },
            { company: { name: "Double Fine" }, publisher: false, developer: false }
          ] }
      ]

      matches = described_class.search(%(Day of the "Tentacle"))

      expect(search).to have_been_requested
      expect(WebMock).to have_requested(:post, "#{described_class::API_URL}/games").with { |request| request.body.include?("where platforms = (13,6,14,3,16,15,63) | platforms = null;") }
      expect(matches.sole).to have_attributes(id: "igdb-1043", source: "IGDB", name: "Day of the Tentacle", release_year: 1993, hint: "Published by LucasArts and Activision · Developed by LucasArts · MS-DOS",
        cover_url: "https://images.igdb.com/igdb/image/upload/t_cover_small_2x/co1abc.jpg")
    end

    it "finds a game by its igdb.com link" do
      stub_igdb_games body_including: 'where slug = "day-of-the-tentacle";', games: [
        { id: 1043, name: "Day of the Tentacle", url: "https://www.igdb.com/games/day-of-the-tentacle" }
      ]

      game = described_class.find_by_url("https://www.igdb.com/games/day-of-the-tentacle")

      expect(game).to have_attributes(id: "igdb-1043", name: "Day of the Tentacle", igdb_url: "https://www.igdb.com/games/day-of-the-tentacle")
      expect { described_class.find_by_url("https://example.com/doom") }.to raise_error(GameMetadata::NotFound)
    end

    it "finds a game's details as title attributes" do
      stub_igdb_games body_including: "where id = 1043;", games: [
        { id: 1043, name: "Day of the Tentacle", first_release_date: 740_966_400, url: "https://www.igdb.com/games/day-of-the-tentacle",
          summary: "Bernard and friends travel through time.", genres: [ { name: "Point-and-click" }, { name: "Adventure" } ],
          platforms: [ { name: "Mac" }, { name: "DOS" } ],
          storyline: "Purple Tentacle wants to take over the world.", alternative_names: [ { name: "DOTT" }, { name: "Maniac Mansion II" } ],
          themes: [ { name: "Comedy" } ], game_modes: [ { name: "Single player" } ], player_perspectives: [ { name: "Third person" } ],
          game_engines: [ { name: "SCUMM" } ], aggregated_rating: 91.4, aggregated_rating_count: 7,
          collections: [ { name: "Maniac Mansion" } ], franchises: [ { name: "LucasArts adventures" } ],
          websites: [ { url: "https://www.lucasarts.com" }, { url: "https://en.wikipedia.org/wiki/Day_of_the_Tentacle" },
            { url: "https://store.steampowered.com/app/388210/Day_of_the_Tentacle_Remastered/" } ],
          involved_companies: [
            { company: { name: "LucasArts" }, developer: true, publisher: false },
            { company: { name: "LucasArts Entertainment" }, developer: false, publisher: true },
            { company: { name: "Aspyr" }, developer: true, publisher: true }
          ] }
      ]

      game = described_class.find("1043")

      expect(game.title_attributes).to eq(
        name: "Day of the Tentacle", publisher: "LucasArts Entertainment, Aspyr", developer: "LucasArts, Aspyr",
        release_year: 1993, released_on: "1993-06-25", series: "Maniac Mansion",
        genre: "Point-and-click", platform: "MS-DOS", description: "Bernard and friends travel through time.",
        storyline: "Purple Tentacle wants to take over the world.", alternative_names: "DOTT\nManiac Mansion II",
        themes: "Comedy", game_modes: "Single player", player_perspectives: "Third person", engine: "SCUMM",
        critic_score: 91, critic_review_count: 7,
        igdb_url: "https://www.igdb.com/games/day-of-the-tentacle", wikipedia_url: "https://en.wikipedia.org/wiki/Day_of_the_Tentacle",
        steam_app_id: 388210
      )
      expect(game.url).to eq("https://www.igdb.com/games/day-of-the-tentacle")
    end

    it "tidies IGDB's genre abbreviations" do
      stub_igdb_games body_including: "where id = 7;", games: [ { id: 7, name: "Ultima VII", genres: [ { name: "Role-playing (RPG)" } ] } ]
      expect(described_class.find("7").genre).to eq("Role-playing")
    end

    it "fetches a new token once when the old one is refused" do
      stub_request(:post, "#{described_class::API_URL}/games").to_return({ status: 401 }, { status: 200, body: "[]" })

      expect(described_class.search("Doom")).to eq([])
      expect(WebMock).to have_requested(:post, described_class::TOKEN_URL).twice
    end

    it "rejects ids that aren't IGDB's" do
      expect { described_class.find("1; fields *") }.to raise_error(GameMetadata::NotFound)
    end

    it "raises when IGDB can't be reached" do
      stub_request(:post, "#{described_class::API_URL}/games").to_timeout
      expect { described_class.search("Doom") }.to raise_error(GameMetadata::Error)
    end
  end
end
