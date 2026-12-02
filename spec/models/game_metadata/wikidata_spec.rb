require "rails_helper"

RSpec.describe GameMetadata::Wikidata do
  it "lists games matching a search, skipping things that aren't games" do
    stub_wikidata({ action: "wbsearchentities", search: "Doom" }, search: [
      { id: "Q513867", label: "Doom", description: "1993 video game" },
      { id: "Q1", label: "Doom", description: "fate or destiny" },
      { id: "Q2", label: "Doom II", description: "sequel" }
    ])
    stub_wikidata({ action: "query", list: "search" }, query: { search: [] })
    stub_wikidata({ action: "wbgetentities", ids: "Q513867|Q1|Q2" }, entities: {
      "Q513867" => { "claims" => { "P31" => [ wikidata_claim("Q7889") ], "P577" => [ wikidata_date("+1994-01-01T00:00:00Z"), wikidata_date("+1993-12-10T00:00:00Z") ] } },
      "Q1" => { "claims" => { "P31" => [ wikidata_claim("Q5") ] } },
      "Q2" => { "claims" => { "P31" => [ wikidata_claim("Q209163") ] } }
    })

    matches = described_class.search("Doom")

    expect(matches.map(&:id)).to eq(%w[ wikidata-Q513867 wikidata-Q2 ])
    expect(matches.first).to have_attributes(name: "Doom", release_year: 1993, hint: "1993 video game", source: "Wikidata")
  end

  it "adds games whose name contains every word searched for, including compilations" do
    stub_wikidata({ action: "wbsearchentities", search: "Magic School Bus" }, search: [
      { id: "Q1189204", label: "The Magic School Bus", description: "animated children's television series" }
    ])
    full_text = stub_wikidata({ action: "query", list: "search", srsearch: "Magic School Bus haswbstatement:P31=Q7889|P31=Q209163|P31=Q21125433|P31=Q16070115" },
      query: { search: [ { title: "Q3475482" }, { title: "Q9" } ] })
    stub_wikidata({ action: "wbgetentities", ids: "Q1189204|Q3475482|Q9" }, entities: {
      "Q1189204" => { **wikidata_label("The Magic School Bus"), "claims" => { "P31" => [ wikidata_claim("Q5398426") ] } },
      "Q3475482" => { **wikidata_label("Scholastic's The Magic School Bus: Space Exploration Game"),
        "descriptions" => { "en" => { "value" => "1995 video game" } },
        "claims" => { "P31" => [ wikidata_claim("Q7889") ], "P577" => [ wikidata_date("+1995-01-01T00:00:00Z", precision: 9) ] } },
      "Q9" => { **wikidata_label("Magic School Bus Bonus Pack"), "claims" => { "P31" => [ wikidata_claim("Q16070115") ] } }
    })

    matches = described_class.search("Magic School Bus")

    expect(full_text).to have_been_requested
    expect(matches.map(&:name)).to eq([ "Scholastic's The Magic School Bus: Space Exploration Game", "Magic School Bus Bonus Pack" ])
    expect(matches.first).to have_attributes(id: "wikidata-Q3475482", release_year: 1995, hint: "1995 video game")
  end

  it "finds a game's details, naming the linked items and using the Wikipedia summary" do
    stub_wikidata({ action: "wbgetentities", ids: "Q513867" }, entities: {
      "Q513867" => {
        **wikidata_label("Doom"),
        "aliases" => { "en" => [ { "value" => "Doom 1" } ] },
        "descriptions" => { "en" => { "value" => "1993 video game" } },
        "sitelinks" => { "enwiki" => { "title" => "Doom (1993 video game)" } },
        "claims" => {
          "P577" => [ wikidata_date("+1993-12-10T00:00:00Z") ],
          "P123" => [ wikidata_claim("Q10"), wikidata_claim("Q11", rank: "preferred") ],
          "P178" => [ wikidata_claim("Q12") ],
          "P400" => [ wikidata_claim("Q13"), wikidata_claim("Q14") ],
          "P136" => [ wikidata_claim("Q15", rank: "deprecated"), wikidata_claim("Q16") ],
          "P179" => [ wikidata_claim("Q17") ],
          "P5794" => [ wikidata_string("doom--1") ],
          "P1733" => [ wikidata_string("2280") ],
          "P404" => [ wikidata_claim("Q18"), wikidata_claim("Q19") ],
          "P408" => [ wikidata_claim("Q20") ],
          "P287" => [ wikidata_claim("Q21"), wikidata_claim("Q22") ],
          "P86" => [ wikidata_claim("Q23") ]
        }
      }
    })
    stub_wikidata({ action: "wbgetentities", ids: "Q11|Q10|Q12|Q13|Q14|Q16|Q17|Q18|Q19|Q20|Q21|Q22|Q23", props: "labels" }, entities: {
      "Q10" => wikidata_label("GT Interactive"), "Q11" => wikidata_label("id Software"), "Q12" => wikidata_label("id Software"),
      "Q13" => wikidata_label("Microsoft Windows"), "Q14" => wikidata_label("MS-DOS"), "Q16" => wikidata_label("first-person shooter video game"),
      "Q17" => wikidata_label("Doom"), "Q18" => wikidata_label("single-player video game"), "Q19" => wikidata_label("multiplayer video game"),
      "Q20" => wikidata_label("Doom engine"), "Q21" => wikidata_label("John Romero"), "Q22" => wikidata_label("Sandy Petersen"),
      "Q23" => wikidata_label("Bobby Prince")
    })
    stub_request(:get, "#{described_class::WIKIPEDIA_SUMMARY_URL}/Doom_%281993_video_game%29")
      .to_return_json(body: { extract: "Doom is a 1993 first-person shooter." })

    game = described_class.find("Q513867")

    expect(game.title_attributes).to eq(
      name: "Doom", publisher: "id Software", developer: "id Software", release_year: 1993, released_on: "1993-12-10",
      series: "Doom", alternative_names: "Doom 1", game_modes: "Single-player, Multiplayer", engine: "Doom engine",
      designers: "John Romero, Sandy Petersen", composers: "Bobby Prince", genre: "First-person shooter", platform: "MS-DOS", description: "Doom is a 1993 first-person shooter.",
      wikidata_id: "Q513867", wikipedia_url: "https://en.wikipedia.org/wiki/Doom_%281993_video_game%29",
      igdb_url: "https://www.igdb.com/games/doom--1", steam_app_id: 2280
    )
    expect(game.url).to eq("https://en.wikipedia.org/wiki/Doom_%281993_video_game%29")
  end

  it "leaves the release date out when Wikidata only knows the year" do
    stub_wikidata({ action: "wbgetentities", ids: "Q8" }, entities: {
      "Q8" => { **wikidata_label("Loom"), "claims" => { "P577" => [ wikidata_date("+1990-00-00T00:00:00Z", precision: 9) ] } }
    })

    expect(described_class.find("Q8")).to have_attributes(release_year: 1990, released_on: nil, wikidata_id: "Q8", wikipedia_url: nil)
  end

  it "falls back to the Wikidata description when Wikipedia doesn't answer" do
    stub_wikidata({ action: "wbgetentities", ids: "Q7" }, entities: {
      "Q7" => { **wikidata_label("Myst"), "descriptions" => { "en" => { "value" => "1993 video game" } }, "sitelinks" => { "enwiki" => { "title" => "Myst" } }, "claims" => {} }
    })
    stub_request(:get, "#{described_class::WIKIPEDIA_SUMMARY_URL}/Myst").to_return(status: 503)

    expect(described_class.find("Q7").description).to eq("1993 video game")
  end

  it "rejects ids that aren't Wikidata items" do
    expect { described_class.find("P31") }.to raise_error(GameMetadata::NotFound)
  end
end
