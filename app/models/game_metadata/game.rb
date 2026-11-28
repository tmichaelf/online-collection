# One game found in a metadata source. Search matches carry a name, year and hint;
# GameMetadata.find fills in the rest. +url+ is the page the details came from.
class GameMetadata::Game < Data.define(:id, :source, :name, :release_year, :hint, :publisher, :developer, :genre, :platform,
  :description, :url, :released_on, :series, :wikidata_id, :igdb_url, :wikipedia_url)
  TITLE_ATTRIBUTES = %i[ name publisher developer release_year released_on series genre platform description
    wikidata_id igdb_url wikipedia_url ].freeze

  def initialize(id:, source:, name:, release_year: nil, hint: nil, publisher: nil, developer: nil, genre: nil, platform: nil,
    description: nil, url: nil, released_on: nil, series: nil, wikidata_id: nil, igdb_url: nil, wikipedia_url: nil)
    super
  end

  # The details as Title attributes, leaving out any the source didn't know.
  def title_attributes
    to_h.slice(*TITLE_ATTRIBUTES).compact_blank.transform_values { |value| value.respond_to?(:iso8601) ? value.iso8601 : value }
  end
end
