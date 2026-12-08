# One game found in a metadata source. Search matches carry a name, year and hint;
# GameMetadata.find fills in the rest. +url+ is the page the details came from. +cover_url+ is
# the source's box cover image (IGDB only), shown beside matches but never saved on the title.
class GameMetadata::Game < Data.define(:id, :source, :name, :release_year, :hint, :publisher, :developer, :genre, :platform,
  :description, :url, :released_on, :series, :wikidata_id, :igdb_url, :wikipedia_url, :storyline, :alternative_names,
  :themes, :game_modes, :player_perspectives, :engine, :designers, :composers, :critic_score, :critic_review_count, :steam_app_id, :cover_url)
  TITLE_ATTRIBUTES = %i[ name publisher developer release_year released_on series genre platform description
    storyline alternative_names themes game_modes player_perspectives engine designers composers critic_score critic_review_count
    wikidata_id igdb_url wikipedia_url steam_app_id ].freeze

  # Sources give these as lists; titles keep them as comma-separated text (alternative names one per line).
  LISTS = { themes: ", ", game_modes: ", ", player_perspectives: ", ", designers: ", ", composers: ", ", alternative_names: "\n" }.freeze

  def initialize(id:, source:, name:, release_year: nil, hint: nil, publisher: nil, developer: nil, genre: nil, platform: nil,
    description: nil, url: nil, released_on: nil, series: nil, wikidata_id: nil, igdb_url: nil, wikipedia_url: nil,
    storyline: nil, alternative_names: nil, themes: nil, game_modes: nil, player_perspectives: nil, engine: nil,
    designers: nil, composers: nil, critic_score: nil, critic_review_count: nil, steam_app_id: nil, cover_url: nil)
    super
  end

  # The details as Title attributes, leaving out any the source didn't know.
  def title_attributes
    to_h.slice(*TITLE_ATTRIBUTES).to_h do |attribute, value|
      value = value.compact_blank.uniq.join(LISTS.fetch(attribute)) if value.is_a?(Array)
      value = value.iso8601 if value.respond_to?(:iso8601)
      [ attribute, value ]
    end.compact_blank
  end
end
